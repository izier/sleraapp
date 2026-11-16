const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const {describe, it} = require("node:test");
const {
  resolveTierFromProductId,
  verifyStorePurchase,
  verifyAppleReceipt,
  verifyAndroidSubscription,
} = require("../src/billing");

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
  });
});
