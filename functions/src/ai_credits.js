const {onRequest} = require("firebase-functions/v2/https");
const {
  db,
  FieldValue,
  AI_CREDIT_REGION,
  AI_ACTION_COSTS,
  safeString,
  aiCreditPeriodId,
  aiCreditDayId,
  verifyRequestUser,
  resolveAiCreditAccount,
  canAccessAiCreditAccount,
} = require("./config");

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

      const decoded = await verifyRequestUser(req);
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
      const account = await resolveAiCreditAccount(decoded.uid);
      const accountRef = db.collection("ai_credit_accounts").doc(account.accountId);
      const periodRef = accountRef.collection("periods").doc(periodId);
      const sourceId = safeString(req.body && req.body.sourceId, 240);

      const result = await db.runTransaction(async (transaction) => {
        const periodSnapshot = await transaction.get(periodRef);
        const period = periodSnapshot.exists ? periodSnapshot.data() : {};

        let monthlyUsed = Number(period.monthlyUsed || 0);
        let dailyUsed = Number(period.dailyUsed || 0);
        const sameGrant = periodSnapshot.exists &&
          period.tier === account.tier &&
          Number(period.monthlyGranted || 0) === account.entitlement.monthlyCredits;

        if (!sameGrant) {
          monthlyUsed = 0;
          dailyUsed = 0;
        } else if (period.dailyDate !== dayId) {
          dailyUsed = 0;
        }

        const remainingMonthly = account.entitlement.monthlyCredits - monthlyUsed;
        const remainingDaily = account.entitlement.dailyGuardrail - dailyUsed;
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
        const periodPayload = {
          tier: account.tier,
          monthlyGranted: account.entitlement.monthlyCredits,
          monthlyUsed,
          dailyGuardrail: account.entitlement.dailyGuardrail,
          dailyUsed,
          dailyDate: dayId,
          updatedAt: FieldValue.serverTimestamp(),
        };

        if (!periodSnapshot.exists || !sameGrant) {
          periodPayload.createdAt = FieldValue.serverTimestamp();
        }

        transaction.set(accountRef, accountPayload, {merge: true});
        transaction.set(periodRef, periodPayload, {merge: true});

        if (remainingMonthly < cost) {
          return {
            allowed: false,
            reason: "insufficient_credits",
            cost,
            remainingMonthly,
            remainingDaily,
            accountId: account.accountId,
            periodId,
          };
        }

        if (remainingDaily < cost) {
          return {
            allowed: false,
            reason: "daily_guardrail",
            cost,
            remainingMonthly,
            remainingDaily,
            accountId: account.accountId,
            periodId,
          };
        }

        const ledgerRef = periodRef.collection("ledger").doc();
        transaction.set(periodRef, {
          monthlyUsed: monthlyUsed + cost,
          dailyUsed: dailyUsed + cost,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        transaction.set(ledgerRef, {
          userId: decoded.uid,
          action,
          cost,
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
          remainingMonthly: remainingMonthly - cost,
          remainingDaily: remainingDaily - cost,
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

      const decoded = await verifyRequestUser(req);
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

      const periodRef = accountRef.collection("periods").doc(periodId);
      const ledgerRef = periodRef.collection("ledger").doc(ledgerId);
      const result = await db.runTransaction(async (transaction) => {
        const ledgerSnapshot = await transaction.get(ledgerRef);
        if (!ledgerSnapshot.exists) return {refunded: false, reason: "not_found"};

        const ledger = ledgerSnapshot.data() || {};
        if (ledger.userId !== decoded.uid || ledger.status === "refunded") {
          return {refunded: ledger.status === "refunded"};
        }

        const cost = Number(ledger.cost || 0);
        if (!Number.isFinite(cost) || cost <= 0) {
          return {refunded: false, reason: "invalid_cost"};
        }

        const periodSnapshot = await transaction.get(periodRef);
        const period = periodSnapshot.data() || {};
        const nextMonthlyUsed = Math.max(0, Number(period.monthlyUsed || 0) - cost);
        const sameDay = period.dailyDate === ledger.dayId;
        const nextDailyUsed = sameDay ? Math.max(0, Number(period.dailyUsed || 0) - cost) : period.dailyUsed || 0;

        transaction.set(periodRef, {
          monthlyUsed: nextMonthlyUsed,
          dailyUsed: nextDailyUsed,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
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
};
