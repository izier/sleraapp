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
    it("enforces margin-safe 15 / 120 / 300 monthly credits and 5 / 25 / 50 daily guardrails", () => {
      assert.equal(AI_TIERS.free.monthlyCredits, 15);
      assert.equal(AI_TIERS.free.dailyGuardrail, 5);
      assert.equal(AI_TIERS.plus.monthlyCredits, 120);
      assert.equal(AI_TIERS.plus.dailyGuardrail, 25);
      assert.equal(AI_TIERS.pro.monthlyCredits, 300);
      assert.equal(AI_TIERS.pro.dailyGuardrail, 50);
    });

    it("meters voice help, taste rescue, pantry chef, web/text (1) and video (2) while keeping translation free (0)", () => {
      assert.equal(AI_ACTION_COSTS.recipe_translation, 0);
      assert.equal(AI_ACTION_COSTS.recipe_web_import, 1);
      assert.equal(AI_ACTION_COSTS.recipe_text_import, 1);
      assert.equal(AI_ACTION_COSTS.recipe_video_import, 2);
      assert.equal(AI_ACTION_COSTS.receipt_ocr, 1);
      assert.equal(AI_ACTION_COSTS.recipe_adaptation, 1);
      assert.equal(AI_ACTION_COSTS.recipe_price_estimate, 1);
      assert.equal(AI_ACTION_COSTS.pantry_meal_suggestion, 1);
      assert.equal(AI_ACTION_COSTS.cooking_voice_help, 1);
      assert.equal(AI_ACTION_COSTS.taste_rescue_ai, 1);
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
          15,
      );
      // Reverse Trial ("trialing") grants Plus before expiry and reverts at exact expiry with zero grace buffer
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "trialing",
            subscriptionProvider: "reverse_trial",
            subscriptionExpiresAtMillis: now + 1,
          }, now),
          "plus",
      );
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "trialing",
            subscriptionProvider: "reverse_trial",
            subscriptionExpiresAtMillis: now,
          }, now),
          "free",
      );
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "trialing",
            subscriptionProvider: "reverse_trial",
            subscriptionExpiresAtMillis: now - 1,
          }, now),
          "free",
      );
      assert.equal(
          effectiveSubscriptionTier({
            subscriptionTier: "plus",
            subscriptionStatus: "trialing",
          }, now),
          "free",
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
      assert.equal(soloPlus.entitlement.monthlyCredits, 120);
      assert.equal(soloPlus.entitlement.dailyGuardrail, 25);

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
      assert.equal(pooledPro.entitlement.monthlyCredits, 300);
      assert.equal(pooledPro.entitlement.dailyGuardrail, 50);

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
      assert.equal(invitedFreeMember.entitlement.monthlyCredits, 120);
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
          monthlyGranted: 15,
          monthlyUsed: 14,
          dailyUsed: 0,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 2,
        dayId: "2026-11-23",
        periodId: "2026-11",
      });

      assert.equal(outcome.allowed, true);
      assert.equal(outcome.monthlyCost, 1);
      assert.equal(outcome.bonusCost, 1);
      assert.equal(outcome.nextMonthlyUsed, 15);
      assert.equal(outcome.nextBonusCredits, 24);
      assert.equal(outcome.remainingMonthly, 0);
      assert.equal(outcome.bonusCredits, 24);
    });

    it("enforces Free 5/day guardrail on monthly credits and allows bonusCredits up to floor", () => {
      const deniedMonthly = computeCreditSpend({
        account: freeAccount,
        accountData: {bonusCredits: 0},
        periodData: {
          tier: "free",
          monthlyGranted: 15,
          monthlyUsed: 5,
          dailyUsed: 5,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 1,
        dayId: "2026-11-23",
        periodId: "2026-11",
      });
      assert.equal(deniedMonthly.allowed, false);
      assert.equal(deniedMonthly.reason, "daily_guardrail");

      const outcome = computeCreditSpend({
        account: freeAccount,
        accountData: {bonusCredits: 10},
        periodData: {
          tier: "free",
          monthlyGranted: 15,
          monthlyUsed: 15,
          dailyUsed: 5,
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
      assert.equal(outcome.remainingDaily, BONUS_DAILY_CAP_FLOOR - 6);
    });

    it("denies when both monthly and bonusCredits are exhausted", () => {
      const outcome = computeCreditSpend({
        account: freeAccount,
        accountData: {bonusCredits: 1},
        periodData: {
          tier: "free",
          monthlyGranted: 15,
          monthlyUsed: 15,
          dailyUsed: 0,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 2,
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
          monthlyGranted: 15,
          monthlyUsed: 15,
          dailyUsed: 2,
          dailyDate: "2026-11-23",
        },
        periodExists: true,
        cost: 1,
        dayId: "2026-11-23",
        periodId: "2026-11",
      });

      assert.equal(outcome.allowed, true);
      assert.equal(outcome.nextMonthlyUsed, 16);
      assert.equal(outcome.remainingMonthly, 104);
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

  describe("buildAiCreditAccountDescriptor", () => {
    const {buildAiCreditAccountDescriptor} = require("../src/config");

    it("resolves private_<uid> households to user_<uid> instead of pooled household", () => {
      const ctx = buildAiCreditAccountDescriptor(
          "u_solo",
          {
            subscriptionTier: "plus",
            currentHouseholdId: "private_u_solo",
          },
          {
            ownerId: "u_solo",
            memberIds: ["u_solo"],
          },
          Date.now(),
          {subscriptionTier: "plus"},
      );

      assert.equal(ctx.accountId, "user_u_solo");
      assert.equal(ctx.ownerType, "user");
      assert.equal(ctx.ownerId, "u_solo");
    });

    it("resolves shared non-private households to pooled household_<id>", () => {
      const ctx = buildAiCreditAccountDescriptor(
          "u_member",
          {
            subscriptionTier: "free",
            currentHouseholdId: "fam_123",
          },
          {
            ownerId: "u_owner",
            memberIds: ["u_owner", "u_member"],
          },
          Date.now(),
          {subscriptionTier: "plus"},
      );

      assert.equal(ctx.accountId, "household_fam_123");
      assert.equal(ctx.ownerType, "household");
      assert.equal(ctx.ownerId, "fam_123");
    });
  });
});
