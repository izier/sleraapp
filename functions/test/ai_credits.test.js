const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {
  AI_TIERS,
  AI_ACTION_COSTS,
  SUBSCRIPTION_GRACE_MS,
  effectiveSubscriptionTier,
  entitlementForUserData,
  resolveCreditPackGrant,
  buildAiCreditAccountDescriptor,
} = require("../src/config");
const {
  computeCreditSpend,
  computeCreditRefund,
  BONUS_DAILY_CAP_FLOOR,
  REFUND_WINDOW_MS,
  DAILY_REFUND_CAP,
} = require("../src/ai_credits");

describe("AI Credits Policy, Expiry & Ledger Tests", () => {
  describe("Tier entitlements & action costs", () => {
    it("enforces margin-safe 10 / 60 / 180 monthly credits", () => {
      assert.equal(AI_TIERS.free.monthlyCredits, 10);
      assert.equal(AI_TIERS.free.dailyGuardrail, 3);
      assert.equal(AI_TIERS.plus.monthlyCredits, 60);
      assert.equal(AI_TIERS.plus.dailyGuardrail, 15);
      assert.equal(AI_TIERS.pro.monthlyCredits, 180);
      assert.equal(AI_TIERS.pro.dailyGuardrail, 35);
    });

    it("meters voice help, taste rescue, and pantry chef while keeping translation free", () => {
      assert.equal(AI_ACTION_COSTS.recipe_translation, 0);
      assert.equal(AI_ACTION_COSTS.pantry_meal_suggestion, 1);
      assert.equal(AI_ACTION_COSTS.cooking_voice_help, 1);
      assert.equal(AI_ACTION_COSTS.taste_rescue_ai, 1);
      assert.equal(AI_ACTION_COSTS.recipe_video_import, 3);
    });

    it("resolves consumable credit pack grants with env override support", () => {
      assert.equal(resolveCreditPackGrant("slera_credits_25"), 25);
      assert.equal(resolveCreditPackGrant("slera_credits_75"), 75);
      assert.equal(
          resolveCreditPackGrant("custom_pack_75", {IAP_SLERA_CREDITS_75: "custom_pack_75"}),
          75,
      );
      assert.equal(resolveCreditPackGrant("unknown_pack"), 0);
    });
  });

  describe("Subscription expiry & solo subscriber resolution", () => {
    it("enforces subscriptionExpiresAtMillis and revoked/expired status", () => {
      const now = 1780000000000;
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "active",
            subscriptionExpiresAtMillis: now + 60000,
          }, now),
          "plus",
      );
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "pro",
            subscriptionStatus: "active",
            subscriptionExpiresAtMillis: now - 1000,
          }, now),
          "free",
      );
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "expired",
            subscriptionExpiresAtMillis: now + 60000,
          }, now),
          "free",
      );
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "revoked",
            subscriptionExpiresAtMillis: now + 60000,
          }, now),
          "free",
      );
      // Grace period retains entitlement within 3-day window, expires after
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "grace_period",
            subscriptionExpiresAtMillis: now - 1000,
          }, now),
          "plus",
      );
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "grace_period",
            subscriptionExpiresAtMillis: now - SUBSCRIPTION_GRACE_MS - 1,
          }, now),
          "free",
      );
      assert.equal(
          entitlementForUserData({
            subscriptionTier: "pro",
            subscriptionStatus: "expired",
          }, now).monthlyCredits,
          10,
      );
    });

    it("preserves paid tier for solo Plus/Pro users without a shared household", () => {
      const now = 1780000000000;
      const soloPlus = buildAiCreditAccountDescriptor(
          "uid_solo",
          {
            subscriptionTier: "plus",
            subscriptionStatus: "active",
            subscriptionExpiresAtMillis: now + 86400000,
          },
          null,
          now,
      );
      assert.equal(soloPlus.accountId, "user_uid_solo");
      assert.equal(soloPlus.ownerType, "user");
      assert.equal(soloPlus.tier, "plus");
      assert.equal(soloPlus.entitlement.monthlyCredits, 60);

      const pooledPro = buildAiCreditAccountDescriptor(
          "uid_owner",
          {
            subscriptionTier: "pro",
            subscriptionStatus: "active",
            currentHouseholdId: "hh_1",
          },
          {memberIds: ["uid_owner", "uid_partner"]},
          now,
      );
      assert.equal(pooledPro.accountId, "household_hh_1");
      assert.equal(pooledPro.ownerType, "household");
      assert.equal(pooledPro.tier, "pro");
      assert.equal(pooledPro.entitlement.monthlyCredits, 180);

      const invitedFreeMember = buildAiCreditAccountDescriptor(
          "uid_partner",
          {
            subscriptionTier: "free",
            currentHouseholdId: "hh_1",
          },
          {
            ownerId: "uid_owner",
            memberIds: ["uid_owner", "uid_partner"],
          },
          now,
          {
            subscriptionTier: "plus",
            subscriptionStatus: "active",
            subscriptionExpiresAtMillis: now + 86400000,
          },
      );
      assert.equal(invitedFreeMember.accountId, "household_hh_1");
      assert.equal(invitedFreeMember.ownerType, "household");
      assert.equal(invitedFreeMember.tier, "plus");
      assert.equal(invitedFreeMember.entitlement.monthlyCredits, 60);
    });
  });

  describe("computeCreditSpend & bonusCredits rollover", () => {
    const freeAccount = {
      accountId: "user_1",
      ownerType: "user",
      ownerId: "1",
      tier: "free",
      entitlement: AI_TIERS.free,
    };

    it("spends monthly allowance first, then spills over into rollover bonusCredits", () => {
      const outcome = computeCreditSpend({
        account: freeAccount,
        accountData: {bonusCredits: 25},
        periodData: {
          tier: "free",
          monthlyGranted: 10,
          monthlyUsed: 9,
          dailyUsed: 0,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 3,
        dayId: "2026-11-23",
        periodId: "2026-11",
      });

      assert.equal(outcome.allowed, true);
      assert.equal(outcome.monthlyCost, 1);
      assert.equal(outcome.bonusCost, 2);
      assert.equal(outcome.nextMonthlyUsed, 10);
      assert.equal(outcome.nextBonusCredits, 23);
      assert.equal(outcome.remainingMonthly, 0);
      assert.equal(outcome.bonusCredits, 23);
    });

    it("allows purchased bonusCredits to bypass Free 3/day guardrail up to floor", () => {
      const outcome = computeCreditSpend({
        account: freeAccount,
        accountData: {bonusCredits: 10},
        periodData: {
          tier: "free",
          monthlyGranted: 10,
          monthlyUsed: 10,
          dailyUsed: 3,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 1,
        dayId: "2026-11-23",
        periodId: "2026-11",
      });

      assert.equal(outcome.allowed, true);
      assert.equal(outcome.monthlyCost, 0);
      assert.equal(outcome.bonusCost, 1);
      assert.equal(outcome.nextBonusCredits, 9);
      assert.equal(outcome.remainingDaily, BONUS_DAILY_CAP_FLOOR - 4);
    });

    it("denies when both monthly and bonusCredits are exhausted", () => {
      const outcome = computeCreditSpend({
        account: freeAccount,
        accountData: {bonusCredits: 1},
        periodData: {
          tier: "free",
          monthlyGranted: 10,
          monthlyUsed: 10,
          dailyUsed: 0,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 3,
        dayId: "2026-11-23",
        periodId: "2026-11",
      });

      assert.equal(outcome.allowed, false);
      assert.equal(outcome.reason, "insufficient_credits");
    });

    it("preserves monthlyUsed across mid-month tier upgrades instead of resetting", () => {
      const plusAccount = {
        accountId: "user_1",
        ownerType: "user",
        ownerId: "1",
        tier: "plus",
        entitlement: AI_TIERS.plus,
      };
      const outcome = computeCreditSpend({
        account: plusAccount,
        accountData: {bonusCredits: 0},
        periodData: {
          tier: "free",
          monthlyGranted: 10,
          monthlyUsed: 10,
          dailyUsed: 2,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 1,
        dayId: "2026-11-23",
        periodId: "2026-11",
      });

      assert.equal(outcome.allowed, true);
      assert.equal(outcome.nextMonthlyUsed, 11);
      assert.equal(outcome.remainingMonthly, 49);
    });
  });

  describe("computeCreditRefund hardening", () => {
    it("restores exact monthly and bonus buckets within refund window", () => {
      const now = 1780000000000;
      const res = computeCreditRefund({
        ledger: {
          userId: "user_1",
          cost: 3,
          monthlyCost: 1,
          bonusCost: 2,
          dayId: "2026-11-23",
          status: "spent",
          createdAt: now - 60000,
        },
        ledgerExists: true,
        accountData: {bonusCredits: 23},
        periodData: {
          monthlyUsed: 10,
          dailyUsed: 3,
          dailyDate: "2026-11-23",
          refundDayDate: "2026-11-23",
          dailyRefundCount: 2,
        },
        callerUid: "user_1",
        dayId: "2026-11-23",
        nowMs: now,
      });

      assert.equal(res.refunded, true);
      assert.equal(res.nextMonthlyUsed, 9);
      assert.equal(res.nextDailyUsed, 0);
      assert.equal(res.nextBonusCredits, 25);
      assert.equal(res.nextRefundCount, 3);
    });

    it("rejects refunds after window expiry or daily cap", () => {
      const now = 1780000000000;
      const expired = computeCreditRefund({
        ledger: {
          userId: "user_1",
          cost: 1,
          dayId: "2026-11-23",
          status: "spent",
          createdAt: now - REFUND_WINDOW_MS - 1,
        },
        ledgerExists: true,
        callerUid: "user_1",
        dayId: "2026-11-23",
        nowMs: now,
      });
      assert.equal(expired.refunded, false);
      assert.equal(expired.reason, "refund_window_expired");

      const capped = computeCreditRefund({
        ledger: {
          userId: "user_1",
          cost: 1,
          dayId: "2026-11-23",
          status: "spent",
          createdAt: now - 1000,
        },
        ledgerExists: true,
        periodData: {
          refundDayDate: "2026-11-23",
          dailyRefundCount: DAILY_REFUND_CAP,
        },
        callerUid: "user_1",
        dayId: "2026-11-23",
        nowMs: now,
      });
      assert.equal(capped.refunded, false);
      assert.equal(capped.reason, "refund_limit_reached");
    });
  });
});
