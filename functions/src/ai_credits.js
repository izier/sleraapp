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

module.exports = {
  spendaicredit,
  refundaicredit,
  computeCreditSpend,
  computeCreditRefund,
  BONUS_DAILY_CAP_FLOOR,
  REFUND_WINDOW_MS,
  DAILY_REFUND_CAP,
};
