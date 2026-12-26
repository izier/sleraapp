const {onRequest} = require("firebase-functions/v2/https");
const {
  db,
  FieldValue,
  AI_CREDIT_REGION,
  AI_ACTION_COSTS,
  safeString,
  aiCreditPeriodId,
  aiCreditDayId,
  verifyServerAuth,
  resolveAiCreditAccount,
  canAccessAiCreditAccount,
} = require("./config");
const {
  isAnonymousGuestToken,
  consumeGuestAiQuota,
  refundGuestAiQuota,
} = require("./guest");

const BONUS_DAILY_CAP_FLOOR = 50;
const REFUND_WINDOW_MS = 10 * 60 * 1000;
const DAILY_REFUND_CAP = 3;

/**
 * Extracts epoch millis from Firestore Timestamp, Date, or numeric value.
 * @param {*} value Timestamp-like value.
 * @return {number|null}
 */
function timestampToMillis(value) {
  if (!value) return null;
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (value instanceof Date) return value.getTime();
  if (typeof value.toMillis === "function") return value.toMillis();
  if (typeof value.seconds === "number") {
    return value.seconds * 1000;
  }
  return null;
}

/**
 * Pure credit spend transition computation for monthly allowance + rollover bonusCredits.
 * @param {Object} params Spend calculation inputs.
 * @return {Object} Outcome payload and next state mutations.
 */
function computeCreditSpend({
  account,
  accountData = {},
  periodData = {},
  periodExists = false,
  cost,
  dayId,
  periodId,
}) {
  let monthlyUsed = Math.max(0, Number(periodData.monthlyUsed || 0));
  let dailyUsed = Math.max(0, Number(periodData.dailyUsed || 0));
  const sameGrant =
    periodExists &&
    periodData.tier === account.tier &&
    Number(periodData.monthlyGranted || 0) === account.entitlement.monthlyCredits;

  if (!sameGrant) {
    if (!periodExists) {
      monthlyUsed = 0;
    }
    if (periodData.dailyDate !== dayId) {
      dailyUsed = 0;
    }
  } else if (periodData.dailyDate !== dayId) {
    dailyUsed = 0;
  }

  const remainingMonthly = Math.max(0, account.entitlement.monthlyCredits - monthlyUsed);
  const bonusCredits = Math.max(0, Number(accountData.bonusCredits || 0));
  const monthlyCost = Math.min(remainingMonthly, cost);
  const bonusCost = cost - monthlyCost;

  const effectiveDailyGuardrail =
    bonusCost > 0 ?
      Math.max(account.entitlement.dailyGuardrail, BONUS_DAILY_CAP_FLOOR) :
      account.entitlement.dailyGuardrail;
  const remainingDaily = Math.max(0, effectiveDailyGuardrail - dailyUsed);

  if (bonusCost > bonusCredits) {
    return {
      allowed: false,
      reason: "insufficient_credits",
      cost,
      monthlyCost: 0,
      bonusCost: 0,
      sameGrant,
      monthlyUsed,
      dailyUsed,
      remainingMonthly,
      remainingDaily,
      bonusCredits,
      accountId: account.accountId,
      periodId,
    };
  }

  if (remainingDaily < cost) {
    return {
      allowed: false,
      reason: "daily_guardrail",
      cost,
      monthlyCost: 0,
      bonusCost: 0,
      sameGrant,
      monthlyUsed,
      dailyUsed,
      remainingMonthly,
      remainingDaily,
      bonusCredits,
      accountId: account.accountId,
      periodId,
    };
  }

  const nextMonthlyUsed = monthlyUsed + monthlyCost;
  const nextDailyUsed = dailyUsed + cost;
  const nextBonusCredits = bonusCredits - bonusCost;

  return {
    allowed: true,
    cost,
    monthlyCost,
    bonusCost,
    sameGrant,
    monthlyUsed,
    dailyUsed,
    nextMonthlyUsed,
    nextDailyUsed,
    nextBonusCredits,
    remainingMonthly: Math.max(0, account.entitlement.monthlyCredits - nextMonthlyUsed),
    remainingDaily: Math.max(0, effectiveDailyGuardrail - nextDailyUsed),
    bonusCredits: nextBonusCredits,
    accountId: account.accountId,
    periodId,
  };
}

/**
 * Pure credit refund transition computation enforcing ownership, window, and daily cap.
 * @param {Object} params Refund calculation inputs.
 * @return {Object} Refund outcome and next state mutations.
 */
function computeCreditRefund({
  ledger = {},
  ledgerExists = false,
  accountData = {},
  periodData = {},
  callerUid,
  dayId,
  nowMs = Date.now(),
}) {
  if (!ledgerExists) {
    return {refunded: false, reason: "not_found"};
  }
  if (ledger.userId !== callerUid) {
    return {refunded: false, reason: "forbidden"};
  }
  if (ledger.status === "refunded") {
    return {refunded: true, alreadyRefunded: true};
  }

  const createdAtMs = timestampToMillis(ledger.createdAt);
  if (createdAtMs !== null && nowMs - createdAtMs > REFUND_WINDOW_MS) {
    return {refunded: false, reason: "refund_window_expired"};
  }

  const currentRefundCount =
    periodData.refundDayDate === dayId ?
      Math.max(0, Number(periodData.dailyRefundCount || 0)) :
      0;
  if (currentRefundCount >= DAILY_REFUND_CAP) {
    return {refunded: false, reason: "refund_limit_reached"};
  }

  const cost = Number(ledger.cost || 0);
  if (!Number.isFinite(cost) || cost <= 0) {
    return {refunded: false, reason: "invalid_cost"};
  }

  const monthlyCost =
    ledger.monthlyCost !== undefined ?
      Math.max(0, Number(ledger.monthlyCost || 0)) :
      cost;
  const bonusCost = Math.max(0, Number(ledger.bonusCost || 0));

  const nextMonthlyUsed = Math.max(
      0,
      Number(periodData.monthlyUsed || 0) - monthlyCost,
  );
  const sameDay = periodData.dailyDate === ledger.dayId;
  const nextDailyUsed = sameDay ?
    Math.max(0, Number(periodData.dailyUsed || 0) - cost) :
    Number(periodData.dailyUsed || 0);
  const currentBonus = Math.max(0, Number(accountData.bonusCredits || 0));
  const nextBonusCredits = currentBonus + bonusCost;

  return {
    refunded: true,
    monthlyCost,
    bonusCost,
    nextMonthlyUsed,
    nextDailyUsed,
    nextBonusCredits,
    nextRefundCount: currentRefundCount + 1,
    refundDayDate: dayId,
  };
}

const spendaicredit = onRequest(
    {
      cors: true,
      region: AI_CREDIT_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({
          allowed: false,
          reason: "unauthenticated",
        });
      }

      const action = safeString(req.body && req.body.action, 80);
      const cost = AI_ACTION_COSTS[action];
      if (!Number.isFinite(cost) || cost < 0) {
        return res.status(400).json({
          allowed: false,
          reason: "invalid_action",
        });
      }
      if (cost === 0) {
        return res.status(200).json({
          allowed: true,
          action,
          cost: 0,
          freeAction: true,
        });
      }

      if (isAnonymousGuestToken(decoded)) {
        const guestResult = await consumeGuestAiQuota({
          uid: decoded.uid,
          action,
          sourceId: safeString(req.body && req.body.sourceId, 240),
          deviceToken: req.get("x-device-token") || "",
          fingerprint: req.get("x-device-fingerprint") || "",
          ip: req.get("x-forwarded-for") || req.ip || "",
        });
        return res.status(guestResult.status || 200).json(guestResult);
      }

      const now = new Date();
      const periodId = aiCreditPeriodId(now);
      const dayId = aiCreditDayId(now);
      const account = await resolveAiCreditAccount(decoded.uid, now.getTime());
      const accountRef = db.collection("ai_credit_accounts").doc(account.accountId);
      const periodRef = accountRef.collection("periods").doc(periodId);
      const sourceId = safeString(req.body && req.body.sourceId, 240);

      const result = await db.runTransaction(async (transaction) => {
        const [accountSnapshot, periodSnapshot] = await transaction.getAll(
            accountRef,
            periodRef,
        );
        const accountData = accountSnapshot.exists ? accountSnapshot.data() || {} : {};
        const periodData = periodSnapshot.exists ? periodSnapshot.data() || {} : {};

        const outcome = computeCreditSpend({
          account,
          accountData,
          periodData,
          periodExists: periodSnapshot.exists,
          cost,
          dayId,
          periodId,
        });

        const accountPayload = {
          ownerType: account.ownerType,
          ownerId: account.ownerId,
          tier: account.tier,
          monthlyCredits: account.entitlement.monthlyCredits,
          dailyGuardrail: account.entitlement.dailyGuardrail,
          maxAccounts: account.entitlement.maxAccounts,
          maxKitchens: account.entitlement.maxKitchens,
          updatedAt: FieldValue.serverTimestamp(),
        };
        if (!accountSnapshot.exists && accountData.bonusCredits === undefined) {
          accountPayload.bonusCredits = 0;
        }

        const periodPayload = {
          tier: account.tier,
          monthlyGranted: account.entitlement.monthlyCredits,
          monthlyUsed: outcome.monthlyUsed,
          dailyGuardrail: account.entitlement.dailyGuardrail,
          dailyUsed: outcome.dailyUsed,
          dailyDate: dayId,
          updatedAt: FieldValue.serverTimestamp(),
        };

        if (!periodSnapshot.exists || !outcome.sameGrant) {
          periodPayload.createdAt = FieldValue.serverTimestamp();
        }

        transaction.set(accountRef, accountPayload, {merge: true});
        transaction.set(periodRef, periodPayload, {merge: true});

        if (!outcome.allowed) {
          return {
            allowed: false,
            reason: outcome.reason,
            cost: outcome.cost,
            remainingMonthly: outcome.remainingMonthly,
            remainingDaily: outcome.remainingDaily,
            bonusCredits: outcome.bonusCredits,
            accountId: outcome.accountId,
            periodId: outcome.periodId,
          };
        }

        const ledgerRef = periodRef.collection("ledger").doc();
        transaction.set(periodRef, {
          monthlyUsed: outcome.nextMonthlyUsed,
          dailyUsed: outcome.nextDailyUsed,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        if (outcome.bonusCost > 0) {
          transaction.set(accountRef, {
            bonusCredits: outcome.nextBonusCredits,
            updatedAt: FieldValue.serverTimestamp(),
          }, {merge: true});
        }
        transaction.set(ledgerRef, {
          userId: decoded.uid,
          action,
          cost,
          monthlyCost: outcome.monthlyCost,
          bonusCost: outcome.bonusCost,
          sourceId,
          dayId,
          status: "spent",
          createdAt: FieldValue.serverTimestamp(),
        });

        return {
          allowed: true,
          accountId: account.accountId,
          periodId,
          ledgerId: ledgerRef.id,
          action,
          cost,
          monthlyCost: outcome.monthlyCost,
          bonusCost: outcome.bonusCost,
          remainingMonthly: outcome.remainingMonthly,
          remainingDaily: outcome.remainingDaily,
          bonusCredits: outcome.bonusCredits,
        };
      });

      return res.status(200).json(result);
    },
);

const refundaicredit = onRequest(
    {
      cors: true,
      region: AI_CREDIT_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({refunded: false, reason: "unauthenticated"});
      }

      const accountId = safeString(req.body && req.body.accountId, 180);
      const periodId = safeString(req.body && req.body.periodId, 20);
      const ledgerId = safeString(req.body && req.body.ledgerId, 180);
      if (!accountId || !periodId || !ledgerId) {
        return res.status(400).json({refunded: false, reason: "invalid_request"});
      }

      if (periodId === "guest" && accountId === `guest_${decoded.uid}`) {
        const ledgerSnap = await db.collection("users").doc(decoded.uid)
            .collection("guest_ai_ledger").doc(ledgerId).get();
        if (!ledgerSnap.exists || (ledgerSnap.data() || {}).status === "refunded") {
          return res.status(200).json({refunded: true, alreadyRefunded: true});
        }
        await refundGuestAiQuota({
          uid: decoded.uid,
          ledgerId,
          deviceKeys: (ledgerSnap.data() || {}).deviceKeys || [],
        });
        return res.status(200).json({refunded: true});
      }

      const accountRef = db.collection("ai_credit_accounts").doc(accountId);
      const accountSnapshot = await accountRef.get();
      const account = accountSnapshot.data();
      if (!accountSnapshot.exists || !(await canAccessAiCreditAccount(decoded.uid, account))) {
        return res.status(403).json({refunded: false, reason: "forbidden"});
      }

      const now = new Date();
      const dayId = aiCreditDayId(now);
      const periodRef = accountRef.collection("periods").doc(periodId);
      const ledgerRef = periodRef.collection("ledger").doc(ledgerId);
      const result = await db.runTransaction(async (transaction) => {
        const [freshAccountSnapshot, periodSnapshot, ledgerSnapshot] =
          await transaction.getAll(accountRef, periodRef, ledgerRef);

        const outcome = computeCreditRefund({
          ledger: ledgerSnapshot.exists ? ledgerSnapshot.data() || {} : {},
          ledgerExists: ledgerSnapshot.exists,
          accountData: freshAccountSnapshot.exists ?
            freshAccountSnapshot.data() || {} :
            {},
          periodData: periodSnapshot.exists ? periodSnapshot.data() || {} : {},
          callerUid: decoded.uid,
          dayId,
          nowMs: now.getTime(),
        });

        if (!outcome.refunded || outcome.alreadyRefunded) {
          return {
            refunded: Boolean(outcome.refunded),
            reason: outcome.reason,
          };
        }

        transaction.set(periodRef, {
          monthlyUsed: outcome.nextMonthlyUsed,
          dailyUsed: outcome.nextDailyUsed,
          refundDayDate: outcome.refundDayDate,
          dailyRefundCount: outcome.nextRefundCount,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        if (outcome.bonusCost > 0) {
          transaction.set(accountRef, {
            bonusCredits: outcome.nextBonusCredits,
            updatedAt: FieldValue.serverTimestamp(),
          }, {merge: true});
        }
        transaction.update(ledgerRef, {
          status: "refunded",
          refundedAt: FieldValue.serverTimestamp(),
        });

        return {refunded: true};
      });

      return res.status(200).json(result);
    },
);

/**
 * Verifies and marks an existing client-spent AI credit ledger entry as consumed,
 * or spends a fresh credit server-side when no valid ledger reference is provided.
 * Ensures direct HTTPS callers cannot bypass AI credit enforcement and legitimate
 * app flows are never double-charged.
 *
 * @param {Object} params Credit verification/spend inputs.
 * @return {Promise<Object>} Result with allowed, status, reason, and spend metadata.
 */
async function consumeOrSpendAiCredit({
  dbInstance = db,
  uid,
  action = "recipe_web_import",
  sourceId = "",
  creditLedgerId = "",
  creditAccountId = "",
  creditPeriodId = "",
  isGuest = false,
  deviceToken = "",
  fingerprint = "",
  ip = "",
  now = new Date(),
  resolveAccount = resolveAiCreditAccount,
  canAccessAccount = canAccessAiCreditAccount,
  serverTimestamp = () => FieldValue.serverTimestamp(),
}) {
  const cost = AI_ACTION_COSTS[action];
  if (!Number.isFinite(cost) || cost <= 0) {
    return {allowed: false, status: 400, reason: "invalid_action", spentByServer: false};
  }

  const cleanLedgerId = safeString(creditLedgerId, 180);
  const cleanAccountId = safeString(creditAccountId, 180);
  const cleanPeriodId = safeString(creditPeriodId, 20);

  if (isGuest && !cleanLedgerId) {
    const guestResult = await consumeGuestAiQuota({
      dbInstance,
      uid,
      action,
      sourceId,
      deviceToken,
      fingerprint,
      ip,
      now,
    });
    return Object.assign({}, guestResult, {
      spentByServer: Boolean(guestResult.allowed && guestResult.spentByGuest),
    });
  }

  if (isGuest && cleanLedgerId && cleanPeriodId === "guest") {
    const targetRef = dbInstance.collection("users").doc(uid)
        .collection("guest_ai_ledger").doc(cleanLedgerId);
    const ok = await dbInstance.runTransaction(async (transaction) => {
      const snap = await transaction.get(targetRef);
      if (!snap.exists) return false;
      const data = snap.data() || {};
      if (data.uid !== uid || data.status !== "spent" || data.consumedByFunction) {
        return false;
      }
      transaction.update(targetRef, {
        consumedByFunction: "scrapevideometadata",
        consumedAt: serverTimestamp(),
      });
      return true;
    });
    return ok ?
      {
        allowed: true,
        status: 200,
        spentByServer: false,
        spentByGuest: true,
        accountId: `guest_${uid}`,
        periodId: "guest",
        ledgerId: cleanLedgerId,
      } :
      {
        allowed: false,
        status: 403,
        code: "GUEST_AI_LIMIT_REACHED",
        reason: "GUEST_AI_LIMIT_REACHED",
        spentByServer: false,
      };
  }

  const account = await resolveAccount(uid, now.getTime());

  // 1. If client supplied a pre-spent ledger reference, verify & mark it consumed atomically.
  if (cleanLedgerId) {
    const targetAccountId = cleanAccountId || account.accountId;
    const targetPeriodId = cleanPeriodId || aiCreditPeriodId(now);
    const targetAccountRef = dbInstance.collection("ai_credit_accounts").doc(targetAccountId);
    const targetAccountSnap = await targetAccountRef.get();
    const hasAccess =
      targetAccountSnap.exists &&
      (targetAccountId === account.accountId || await canAccessAccount(uid, targetAccountSnap.data()));

    if (hasAccess) {
      const ledgerRef = targetAccountRef
          .collection("periods")
          .doc(targetPeriodId)
          .collection("ledger")
          .doc(cleanLedgerId);

      const consumed = await dbInstance.runTransaction(async (transaction) => {
        const snap = await transaction.get(ledgerRef);
        if (!snap.exists) return {ok: false, reason: "ledger_not_found"};
        const data = snap.data() || {};
        if (data.userId !== uid) return {ok: false, reason: "forbidden"};
        if (data.status !== "spent") return {ok: false, reason: "ledger_not_spent"};
        if (data.consumedByFunction) return {ok: false, reason: "ledger_already_consumed"};
        transaction.update(ledgerRef, {
          consumedByFunction: "scrapevideometadata",
          consumedAt: serverTimestamp(),
        });
        return {ok: true};
      });

      if (consumed.ok) {
        return {
          allowed: true,
          status: 200,
          spentByServer: false,
          accountId: targetAccountId,
          periodId: targetPeriodId,
          ledgerId: cleanLedgerId,
        };
      }
      return {
        allowed: false,
        status: 402,
        reason: consumed.reason || "invalid_credit_ledger",
        spentByServer: false,
      };
    }
    return {
      allowed: false,
      status: 402,
      reason: "invalid_credit_ledger",
      spentByServer: false,
    };
  }

  // 2. Otherwise spend a credit server-side inside a transaction.
  const periodId = aiCreditPeriodId(now);
  const dayId = aiCreditDayId(now);
  const accountRef = dbInstance.collection("ai_credit_accounts").doc(account.accountId);
  const periodRef = accountRef.collection("periods").doc(periodId);

  const spendResult = await dbInstance.runTransaction(async (transaction) => {
    const [accountSnapshot, periodSnapshot] = await transaction.getAll(accountRef, periodRef);
    const accountData = accountSnapshot.exists ? accountSnapshot.data() || {} : {};
    const periodData = periodSnapshot.exists ? periodSnapshot.data() || {} : {};

    const outcome = computeCreditSpend({
      account,
      accountData,
      periodData,
      periodExists: periodSnapshot.exists,
      cost,
      dayId,
      periodId,
    });

    const accountPayload = {
      ownerType: account.ownerType,
      ownerId: account.ownerId,
      tier: account.tier,
      monthlyCredits: account.entitlement.monthlyCredits,
      dailyGuardrail: account.entitlement.dailyGuardrail,
      maxAccounts: account.entitlement.maxAccounts,
      maxKitchens: account.entitlement.maxKitchens,
      updatedAt: serverTimestamp(),
    };
    if (!accountSnapshot.exists && accountData.bonusCredits === undefined) {
      accountPayload.bonusCredits = 0;
    }

    const periodPayload = {
      tier: account.tier,
      monthlyGranted: account.entitlement.monthlyCredits,
      monthlyUsed: outcome.monthlyUsed,
      dailyGuardrail: account.entitlement.dailyGuardrail,
      dailyUsed: outcome.dailyUsed,
      dailyDate: dayId,
      updatedAt: serverTimestamp(),
    };
    if (!periodSnapshot.exists || !outcome.sameGrant) {
      periodPayload.createdAt = serverTimestamp();
    }

    transaction.set(accountRef, accountPayload, {merge: true});
    transaction.set(periodRef, periodPayload, {merge: true});

    if (!outcome.allowed) {
      return {
        allowed: false,
        status: outcome.reason === "daily_guardrail" ? 429 : 402,
        reason: outcome.reason,
        spentByServer: false,
      };
    }

    const ledgerRef = periodRef.collection("ledger").doc();
    transaction.set(periodRef, {
      monthlyUsed: outcome.nextMonthlyUsed,
      dailyUsed: outcome.nextDailyUsed,
      updatedAt: serverTimestamp(),
    }, {merge: true});
    if (outcome.bonusCost > 0) {
      transaction.set(accountRef, {
        bonusCredits: outcome.nextBonusCredits,
        updatedAt: serverTimestamp(),
      }, {merge: true});
    }
    transaction.set(ledgerRef, {
      userId: uid,
      action,
      cost,
      monthlyCost: outcome.monthlyCost,
      bonusCost: outcome.bonusCost,
      sourceId: safeString(sourceId, 240),
      dayId,
      status: "spent",
      consumedByFunction: "scrapevideometadata",
      createdAt: serverTimestamp(),
    });

    return {
      allowed: true,
      status: 200,
      spentByServer: true,
      accountId: account.accountId,
      periodId,
      ledgerId: ledgerRef.id,
    };
  });

  return spendResult;
}

/**
 * Refunds a credit that was spent directly by a server endpoint when no usable
 * result was produced.
 * @param {Object} params Refund parameters.
 * @return {Promise<boolean>} Whether the refund succeeded.
 */
async function refundServerSpentAiCredit({
  dbInstance = db,
  uid,
  creditResult,
  now = new Date(),
  serverTimestamp = () => FieldValue.serverTimestamp(),
}) {
  if (!creditResult || !creditResult.spentByServer || !creditResult.ledgerId) {
    return false;
  }
  if (creditResult.spentByGuest || creditResult.periodId === "guest") {
    return refundGuestAiQuota({
      dbInstance,
      uid,
      ledgerId: creditResult.ledgerId,
      deviceKeys: creditResult.deviceKeys || [],
      now,
    });
  }
  const dayId = aiCreditDayId(now);
  const accountRef = dbInstance.collection("ai_credit_accounts").doc(creditResult.accountId);
  const periodRef = accountRef.collection("periods").doc(creditResult.periodId);
  const ledgerRef = periodRef.collection("ledger").doc(creditResult.ledgerId);

  const outcome = await dbInstance.runTransaction(async (transaction) => {
    const [accountSnap, periodSnap, ledgerSnap] = await transaction.getAll(
        accountRef,
        periodRef,
        ledgerRef,
    );
    if (!ledgerSnap.exists) return false;
    const ledger = ledgerSnap.data() || {};
    if (ledger.userId !== uid || ledger.status !== "spent") return false;
    const periodData = periodSnap.exists ? periodSnap.data() || {} : {};
    const accountData = accountSnap.exists ? accountSnap.data() || {} : {};
    const cost = Number(ledger.cost || 0);
    const monthlyCost = ledger.monthlyCost !== undefined ? Math.max(0, Number(ledger.monthlyCost || 0)) : cost;
    const bonusCost = Math.max(0, Number(ledger.bonusCost || 0));
    const nextMonthlyUsed = Math.max(0, Number(periodData.monthlyUsed || 0) - monthlyCost);
    const sameDay = periodData.dailyDate === ledger.dayId;
    const nextDailyUsed = sameDay ?
      Math.max(0, Number(periodData.dailyUsed || 0) - cost) :
      Number(periodData.dailyUsed || 0);

    transaction.set(periodRef, {
      monthlyUsed: nextMonthlyUsed,
      dailyUsed: nextDailyUsed,
      refundDayDate: dayId,
      updatedAt: serverTimestamp(),
    }, {merge: true});
    if (bonusCost > 0) {
      transaction.set(accountRef, {
        bonusCredits: Math.max(0, Number(accountData.bonusCredits || 0)) + bonusCost,
        updatedAt: serverTimestamp(),
      }, {merge: true});
    }
    transaction.update(ledgerRef, {
      status: "refunded",
      refundedAt: serverTimestamp(),
    });
    return true;
  });

  return outcome;
}

module.exports = {
  spendaicredit,
  refundaicredit,
  consumeOrSpendAiCredit,
  refundServerSpentAiCredit,
  computeCreditSpend,
  computeCreditRefund,
  BONUS_DAILY_CAP_FLOOR,
  REFUND_WINDOW_MS,
  DAILY_REFUND_CAP,
};
