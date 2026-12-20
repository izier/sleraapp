const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const {describe, it} = require("node:test");
const {
  resolveTierFromProductId,
  verifyStorePurchase,
  claimStorePurchaseTransaction,
  verifyAppleReceipt,
  verifyAndroidSubscription,
  verifyRevenueCatAuthHeader,
  resolveTierFromRevenueCatEvent,
  resolveRevenueCatAppUserId,
  processRevenueCatEvent,
} = require("../src/billing");
const {AI_TIERS} = require("../src/config");

/**
 * Creates an in-memory Firestore mock supporting doc(), collection(), and transactions.
 * @param {Object=} initialDocs Map of document path to initial data.
 * @return {Object}
 */
function createMockFirestore(initialDocs = {}) {
  const store = new Map(Object.entries(initialDocs));

  /**
   * Builds a mock Firestore DocumentReference.
   * @param {string} path Document path.
   * @return {Object}
   */
  function makeRef(path) {
    return {
      path,
      id: path.split("/").pop(),
      collection(name) {
        return {
          doc(id) {
            return makeRef(`${path}/${name}/${id}`);
          },
        };
      },
    };
  }

  return {
    store,
    collection(name) {
      return {
        doc(id) {
          return makeRef(`${name}/${id}`);
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        async get(ref) {
          const exists = store.has(ref.path);
          const value = exists ? store.get(ref.path) : undefined;
          return {
            exists,
            data: () => (value ? {...value} : undefined),
          };
        },
        set(ref, data, opts = {}) {
          if (opts && opts.merge && store.has(ref.path)) {
            store.set(ref.path, {...store.get(ref.path), ...data});
          } else {
            store.set(ref.path, {...data});
          }
        },
      };
      return fn(tx);
    },
  };
}

describe("Billing Verification & Tier Resolution Tests", () => {
  describe("resolveTierFromProductId", () => {
    it("resolves default plus and pro SKUs accurately", () => {
      assert.equal(resolveTierFromProductId("slera_plus_monthly"), "plus");
      assert.equal(resolveTierFromProductId("slera_plus_annual"), "plus");
      assert.equal(resolveTierFromProductId("slera_pro_monthly"), "pro");
      assert.equal(resolveTierFromProductId("slera_pro_annual"), "pro");
      assert.equal(resolveTierFromProductId("unknown_sku"), null);
    });

    it("supports environment-configured custom SKUs", () => {
      const env = {IAP_SLERA_PRO_ANNUAL: "custom.pro.yearly"};
      assert.equal(resolveTierFromProductId("custom.pro.yearly", env), "pro");
    });
  });

  describe("verifyStorePurchase", () => {
    it("rejects unrecognized product IDs", async () => {
      const result = await verifyStorePurchase({
        platform: "android",
        productId: "bogus_sku",
        verificationData: "tok_123",
        env: {},
      });
      assert.equal(result.ok, false);
      assert.equal(result.status, 400);
      assert.equal(result.reason, "unknown_product");
    });

    it("fails closed in production when store credentials are not configured", async () => {
      const androidRes = await verifyStorePurchase({
        platform: "android",
        productId: "slera_plus_monthly",
        verificationData: "tok_123",
        env: {},
      });
      assert.equal(androidRes.ok, false);
      assert.equal(androidRes.status, 503);
      assert.equal(androidRes.reason, "store_verification_unconfigured");

      const iosRes = await verifyStorePurchase({
        platform: "ios",
        productId: "slera_pro_monthly",
        verificationData: "base64_receipt",
        env: {},
      });
      assert.equal(iosRes.ok, false);
      assert.equal(iosRes.status, 503);
    });

    it("verifies active Android subscription via Google Play API response", async () => {
      const {privateKey} = crypto.generateKeyPairSync("rsa", {modulusLength: 2048});
      const pem = privateKey.export({type: "pkcs8", format: "pem"});
      const mockHttp = {
        post: async () => ({data: {access_token: "oauth_access_123"}}),
        get: async () => ({
          data: {
            expiryTimeMillis: String(Date.now() + 86400000),
            paymentState: 1,
            orderId: "GPA.1234-5678",
          },
        }),
      };

      const res = await verifyAndroidSubscription({
        packageName: "com.slera.app",
        productId: "slera_pro_monthly",
        purchaseToken: "play_token_xyz",
        serviceAccountJson: {
          client_email: "play@slera.iam.gserviceaccount.com",
          private_key: pem,
        },
        httpClient: mockHttp,
      });

      assert.equal(res.ok, true);
      assert.equal(res.orderId, "GPA.1234-5678");
    });

    it("retries sandbox Apple receipt and validates matching active SKU", async () => {
      const urls = [];
      const mockHttp = {
        post: async (url) => {
          urls.push(url);
          if (url.includes("buy.itunes.apple.com")) {
            return {data: {status: 21007}};
          }
          return {
            data: {
              status: 0,
              latest_receipt_info: [
                {
                  product_id: "slera_plus_annual",
                  expires_date_ms: String(Date.now() + 86400000),
                  original_transaction_id: "1000000999",
                },
              ],
            },
          };
        },
      };

      const res = await verifyAppleReceipt({
        productId: "slera_plus_annual",
        receiptData: "base64_payload",
        sharedSecret: "secret_123",
        httpClient: mockHttp,
      });

      assert.equal(res.ok, true);
      assert.equal(res.orderId, "1000000999");
      assert.equal(urls.length, 2);
      assert.ok(urls[1].includes("sandbox.itunes.apple.com"));
    });

    it("rejects Apple receipts missing expires_date_ms and rejects mismatched Android packageName", async () => {
      const missingExp = await verifyAppleReceipt({
        productId: "slera_plus_annual",
        receiptData: "base64_payload",
        sharedSecret: "secret_123",
        httpClient: {
          post: async () => ({
            data: {
              status: 0,
              latest_receipt_info: [{product_id: "slera_plus_annual", transaction_id: "tx_no_exp"}],
            },
          }),
        },
      });
      assert.equal(missingExp.ok, false);
      assert.equal(missingExp.status, 403);
      assert.equal(missingExp.reason, "subscription_expired");

      const mismatch = await verifyStorePurchase({
        platform: "android",
        productId: "slera_pro_monthly",
        verificationData: "tok_123",
        packageName: "com.attacker.fake",
        env: {ANDROID_PACKAGE_NAME: "app.slera"},
      });
      assert.equal(mismatch.ok, false);
      assert.equal(mismatch.status, 400);
      assert.equal(mismatch.reason, "package_name_mismatch");
    });

    it("prevents cross-account subscription replay in claimStorePurchaseTransaction", async () => {
      const mockDb = createMockFirestore();
      const verified = {
        ok: true,
        tier: "pro",
        expiresAtMillis: Date.now() + 86400000,
        orderId: "GPA.REPLAY-1",
      };
      const first = await claimStorePurchaseTransaction({
        dbInstance: mockDb,
        uid: "owner_uid",
        platform: "android",
        productId: "slera_pro_monthly",
        verificationData: "tok_abc",
        result: verified,
        serverTimestamp: () => "TS",
      });
      assert.equal(first.ok, true);

      const secondSameUser = await claimStorePurchaseTransaction({
        dbInstance: mockDb,
        uid: "owner_uid",
        platform: "android",
        productId: "slera_pro_monthly",
        verificationData: "tok_abc",
        result: verified,
        serverTimestamp: () => "TS",
      });
      assert.equal(secondSameUser.ok, true);

      const replay = await claimStorePurchaseTransaction({
        dbInstance: mockDb,
        uid: "attacker_uid",
        platform: "android",
        productId: "slera_pro_monthly",
        verificationData: "tok_abc",
        result: verified,
        serverTimestamp: () => "TS",
      });
      assert.equal(replay.ok, false);
      assert.equal(replay.status, 409);
      assert.equal(replay.reason, "purchase_already_claimed");
    });
  });

  describe("RevenueCat Webhook & Lifecycle Sync", () => {
    it("verifies webhook authorization headers in constant time", () => {
      assert.equal(verifyRevenueCatAuthHeader("Bearer rc_secret_123", "rc_secret_123"), true);
      assert.equal(verifyRevenueCatAuthHeader("rc_secret_123", "Bearer rc_secret_123"), true);
      assert.equal(verifyRevenueCatAuthHeader("Bearer wrong_secret", "rc_secret_123"), false);
      assert.equal(verifyRevenueCatAuthHeader("", "rc_secret_123"), false);
      assert.equal(verifyRevenueCatAuthHeader("Bearer rc_secret_123", ""), false);
    });

    it("resolves tiers from entitlements first and falls back to SKUs", () => {
      assert.equal(
          resolveTierFromRevenueCatEvent({
            entitlement_ids: ["plus", "pro"],
            product_id: "slera_plus_monthly",
          }),
          "pro",
      );
      assert.equal(
          resolveTierFromRevenueCatEvent({
            entitlement_id: "plus",
            product_id: "unknown",
          }),
          "plus",
      );
      assert.equal(
          resolveTierFromRevenueCatEvent({
            product_id: "slera_pro_annual",
          }),
          "pro",
      );
    });

    it("ignores anonymous RevenueCat IDs when no Firebase UID alias is present", () => {
      assert.equal(
          resolveRevenueCatAppUserId({
            app_user_id: "$RCAnonymousID:abc123",
            original_app_user_id: "$RCAnonymousID:abc123",
          }),
          "",
      );
      assert.equal(
          resolveRevenueCatAppUserId({
            app_user_id: "$RCAnonymousID:abc123",
            aliases: ["$RCAnonymousID:abc123", "firebase_uid_42"],
          }),
          "firebase_uid_42",
      );
    });

    it("processes INITIAL_PURCHASE, CANCELLATION, BILLING_ISSUE, EXPIRATION idempotently", async () => {
      const mockDb = createMockFirestore({
        "users/uid_1": {username: "chef1", subscriptionTier: "free"},
        "users_public/uid_1": {username: "chef1", subscriptionTier: "free"},
      });
      const fakeTs = () => "SERVER_TS";
      const futureExp = Date.now() + 30 * 86400000;

      const initRes = await processRevenueCatEvent(
          {
            id: "evt_init_1",
            type: "INITIAL_PURCHASE",
            app_user_id: "uid_1",
            entitlement_ids: ["plus"],
            product_id: "slera_plus_annual",
            store: "PLAY_STORE",
            transaction_id: "GPA.111",
            expiration_at_ms: futureExp,
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs},
      );
      assert.equal(initRes.ok, true);
      assert.equal(initRes.subscriptionTier, "plus");
      assert.equal(mockDb.store.get("users/uid_1").subscriptionTier, "plus");
      assert.equal(mockDb.store.get("users/uid_1").subscriptionStatus, "active");
      assert.equal(mockDb.store.get("users/uid_1").subscriptionProvider, "revenuecat");
      assert.equal(mockDb.store.get("users_public/uid_1").subscriptionTier, "plus");

      // Duplicate event must be ignored idempotently
      const dupRes = await processRevenueCatEvent(
          {
            id: "evt_init_1",
            type: "INITIAL_PURCHASE",
            app_user_id: "uid_1",
            entitlement_ids: ["pro"],
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs},
      );
      assert.equal(dupRes.duplicate, true);
      assert.equal(mockDb.store.get("users/uid_1").subscriptionTier, "plus");

      // Cancellation keeps access until expiration_at_ms
      const cancelRes = await processRevenueCatEvent(
          {
            id: "evt_cancel_1",
            type: "CANCELLATION",
            app_user_id: "uid_1",
            entitlement_ids: ["plus"],
            expiration_at_ms: futureExp,
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs},
      );
      assert.equal(cancelRes.subscriptionStatus, "canceled");
      assert.equal(mockDb.store.get("users/uid_1").subscriptionTier, "plus");

      // Billing issue moves to grace_period
      const issueRes = await processRevenueCatEvent(
          {
            id: "evt_issue_1",
            type: "BILLING_ISSUE",
            app_user_id: "uid_1",
            expiration_at_ms: futureExp,
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs},
      );
      assert.equal(issueRes.subscriptionStatus, "grace_period");

      // Expiration downgrades user & public profile back to free
      const expRes = await processRevenueCatEvent(
          {
            id: "evt_exp_1",
            type: "EXPIRATION",
            app_user_id: "uid_1",
            expiration_at_ms: Date.now() - 1000,
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs},
      );
      assert.equal(expRes.subscriptionTier, "free");
      assert.equal(expRes.subscriptionStatus, "expired");
      assert.equal(mockDb.store.get("users/uid_1").subscriptionTier, "free");
      assert.equal(mockDb.store.get("users_public/uid_1").subscriptionTier, "free");
    });

    it("grants consumable NON_RENEWING_PURCHASE credit packs exactly once", async () => {
      const mockDb = createMockFirestore({
        "ai_credit_accounts/user_uid_2": {
          ownerType: "user",
          ownerId: "uid_2",
          tier: "free",
          bonusCredits: 5,
        },
      });
      const fakeTs = () => "SERVER_TS";
      const resolveCreditAccount = async (uid) => ({
        accountId: `user_${uid}`,
        ownerType: "user",
        ownerId: uid,
        tier: "free",
        entitlement: AI_TIERS.free,
      });

      const first = await processRevenueCatEvent(
          {
            id: "evt_pack_1",
            type: "NON_RENEWING_PURCHASE",
            app_user_id: "uid_2",
            product_id: "slera_credits_25",
            store: "APP_STORE",
            transaction_id: "tx_pack_1",
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs, resolveCreditAccount},
      );
      assert.equal(first.ok, true);
      assert.equal(first.creditsGranted, 25);
      assert.equal(first.bonusCredits, 30);
      assert.equal(mockDb.store.get("ai_credit_accounts/user_uid_2").bonusCredits, 30);
      assert.equal(
          mockDb.store.get("ai_credit_accounts/user_uid_2/grants/evt_pack_1").creditsGranted,
          25,
      );

      // Duplicate webhook retry must NOT grant another 25 credits
      const retry = await processRevenueCatEvent(
          {
            id: "evt_pack_1",
            type: "NON_RENEWING_PURCHASE",
            app_user_id: "uid_2",
            product_id: "slera_credits_25",
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs, resolveCreditAccount},
      );
      assert.equal(retry.duplicate, true);
      assert.equal(mockDb.store.get("ai_credit_accounts/user_uid_2").bonusCredits, 30);
    });

    it("upgrades an active Reverse Trial user to paid RevenueCat active subscription cleanly", async () => {
      const now = 1780000000000;
      const mockDb = createMockFirestore({
        "users/uid_trial": {
          username: "trial_cook",
          subscriptionTier: "plus",
          subscriptionStatus: "trialing",
          subscriptionProvider: "reverse_trial",
          subscriptionProductId: "slera_reverse_trial_14d",
          subscriptionExpiresAtMillis: now + 7 * 86400000,
        },
        "users_public/uid_trial": {username: "trial_cook", subscriptionTier: "plus"},
      });
      const fakeTs = () => "SERVER_TS";
      const paidExp = now + 365 * 86400000;

      const res = await processRevenueCatEvent(
          {
            id: "evt_upgrade_from_trial",
            type: "INITIAL_PURCHASE",
            app_user_id: "uid_trial",
            entitlement_ids: ["pro"],
            product_id: "slera_pro_annual",
            store: "APP_STORE",
            transaction_id: "AP.999",
            expiration_at_ms: paidExp,
          },
          {dbInstance: mockDb, serverTimestamp: fakeTs, nowMs: now},
      );
      assert.equal(res.ok, true);
      assert.equal(res.subscriptionTier, "pro");
      assert.equal(mockDb.store.get("users/uid_trial").subscriptionTier, "pro");
      assert.equal(mockDb.store.get("users/uid_trial").subscriptionStatus, "active");
      assert.equal(mockDb.store.get("users/uid_trial").subscriptionProvider, "revenuecat");
      assert.equal(mockDb.store.get("users/uid_trial").subscriptionExpiresAtMillis, paidExp);
      assert.equal(mockDb.store.get("users_public/uid_trial").subscriptionTier, "pro");
    });
  });
});
