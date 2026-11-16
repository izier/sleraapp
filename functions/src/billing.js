const {onRequest} = require("firebase-functions/v2/https");
const crypto = require("crypto");
const axios = require("axios");
const {
  db,
  FieldValue,
  logger,
  safeString,
  verifyServerAuth,
} = require("./config");

/**
 * Resolves SubscriptionTier ID ("plus" | "pro") from a store product SKU.
 * @param {*} productId Store product identifier.
 * @param {Object=} env Environment map override for SKU lookup.
 * @return {string|null} Resolved tier id or null when unrecognized.
 */
function resolveTierFromProductId(productId, env = process.env) {
  const id = safeString(productId, 160);
  if (!id) return null;

  const plusSkus = new Set([
    safeString(env.IAP_SLERA_PLUS_MONTHLY, 160) || "slera_plus_monthly",
    safeString(env.IAP_SLERA_PLUS_ANNUAL, 160) || "slera_plus_annual",
  ]);
  const proSkus = new Set([
    safeString(env.IAP_SLERA_PRO_MONTHLY, 160) || "slera_pro_monthly",
    safeString(env.IAP_SLERA_PRO_ANNUAL, 160) || "slera_pro_annual",
  ]);

  if (plusSkus.has(id)) return "plus";
  if (proSkus.has(id)) return "pro";
  return null;
}

/**
 * Encodes a JSON object or string as base64url.
 * @param {string|Object} input Payload to encode.
 * @return {string}
 */
function toBase64Url(input) {
  const raw = typeof input === "string" ? input : JSON.stringify(input);
  return Buffer.from(raw, "utf8")
      .toString("base64")
      .replace(/=/g, "")
      .replace(/\+/g, "-")
      .replace(/\//g, "_");
}

/**
 * Obtains a Google OAuth access token from service account JSON for Play API.
 * @param {Object} serviceAccount Parsed service account key object.
 * @param {Function} httpPost HTTP POST client.
 * @return {Promise<string>}
 */
async function fetchGooglePlayAccessToken(serviceAccount, httpPost) {
  const now = Math.floor(Date.now() / 1000);
  const header = toBase64Url({alg: "RS256", typ: "JWT"});
  const claim = toBase64Url({
    iss: serviceAccount.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  });

  const unsigned = `${header}.${claim}`;
  const signer = crypto.createSign("RSA-SHA256");
  signer.update(unsigned);
  const signature = signer
      .sign(serviceAccount.private_key, "base64")
      .replace(/=/g, "")
      .replace(/\+/g, "-")
      .replace(/\//g, "_");

  const assertion = `${unsigned}.${signature}`;
  const body = new URLSearchParams({
    grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
    assertion,
  }).toString();

  const tokenResp = await httpPost(
      "https://oauth2.googleapis.com/token",
      body,
      {headers: {"Content-Type": "application/x-www-form-urlencoded"}},
  );
  const accessToken =
    tokenResp && tokenResp.data && tokenResp.data.access_token;
  if (!accessToken) {
    throw new Error("google_oauth_token_missing");
  }
  return accessToken;
}

/**
 * Verifies a Google Play subscription purchase token via Android Publisher API.
 * @param {Object} params Verification inputs.
 * @return {Promise<Object>}
 */
async function verifyAndroidSubscription({
  packageName,
  productId,
  purchaseToken,
  serviceAccountJson,
  httpClient = axios,
}) {
  if (!serviceAccountJson) {
    return {
      ok: false,
      status: 503,
      reason: "store_verification_unconfigured",
    };
  }

  let parsedSa;
  try {
    parsedSa = typeof serviceAccountJson === "string" ?
      JSON.parse(serviceAccountJson) :
      serviceAccountJson;
  } catch (_) {
    return {
      ok: false,
      status: 503,
      reason: "store_verification_unconfigured",
    };
  }

  if (!parsedSa || !parsedSa.client_email || !parsedSa.private_key || !packageName) {
    return {
      ok: false,
      status: 503,
      reason: "store_verification_unconfigured",
    };
  }

  const accessToken = await fetchGooglePlayAccessToken(parsedSa, httpClient.post);
  const url =
    `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/` +
    `${encodeURIComponent(packageName)}/purchases/subscriptions/` +
    `${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}`;

  const resp = await httpClient.get(url, {
    headers: {Authorization: `Bearer ${accessToken}`},
    timeout: 8000,
  });

  const data = (resp && resp.data) || {};
  const expiryTimeMillis = Number(data.expiryTimeMillis || 0);
  const paymentState = Number(data.paymentState);
  const active =
    expiryTimeMillis > Date.now() &&
    (paymentState === 1 || paymentState === 2 || data.autoRenewing === true);

  if (!active) {
    return {ok: false, status: 403, reason: "subscription_inactive"};
  }

  return {
    ok: true,
    status: 200,
    expiresAtMillis: expiryTimeMillis,
    orderId: safeString(data.orderId, 160) || null,
  };
}

/**
 * Verifies an Apple App Store base64 receipt using App Store verifyReceipt.
 * @param {Object} params Verification inputs.
 * @return {Promise<Object>}
 */
async function verifyAppleReceipt({
  productId,
  receiptData,
  sharedSecret,
  httpClient = axios,
}) {
  if (!sharedSecret) {
    return {
      ok: false,
      status: 503,
      reason: "store_verification_unconfigured",
    };
  }

  const payload = {
    "receipt-data": receiptData,
    "password": sharedSecret,
    "exclude-old-transactions": true,
  };

  let resp = await httpClient.post(
      "https://buy.itunes.apple.com/verifyReceipt",
      payload,
      {timeout: 8000},
  );
  let data = (resp && resp.data) || {};

  // Status 21007 indicates a sandbox receipt sent to production URL.
  if (data.status === 21007) {
    resp = await httpClient.post(
        "https://sandbox.itunes.apple.com/verifyReceipt",
        payload,
        {timeout: 8000},
    );
    data = (resp && resp.data) || {};
  }

  if (data.status !== 0) {
    return {ok: false, status: 403, reason: "invalid_apple_receipt"};
  }

  const receipts = Array.isArray(data.latest_receipt_info) ?
    data.latest_receipt_info :
    ((data.receipt && Array.isArray(data.receipt.in_app)) ? data.receipt.in_app : []);
  const matching = receipts.filter((entry) => entry && entry.product_id === productId);
  if (matching.length === 0) {
    return {ok: false, status: 403, reason: "product_mismatch"};
  }

  const latest = matching.reduce((best, item) => {
    const exp = Number(item.expires_date_ms || 0);
    return exp > Number(best.expires_date_ms || 0) ? item : best;
  }, matching[0]);

  const expiresMs = Number(latest.expires_date_ms || 0);
  if (expiresMs > 0 && expiresMs <= Date.now()) {
    return {ok: false, status: 403, reason: "subscription_expired"};
  }

  return {
    ok: true,
    status: 200,
    expiresAtMillis: expiresMs || null,
    orderId: safeString(latest.original_transaction_id || latest.transaction_id, 160) || null,
  };
}

/**
 * Validates purchase payload and executes store verification.
 * @param {Object} params Verification inputs & dependencies.
 * @return {Promise<Object>}
 */
async function verifyStorePurchase({
  platform,
  productId,
  verificationData,
  packageName,
  env = process.env,
  httpClient = axios,
}) {
  const tier = resolveTierFromProductId(productId, env);
  if (!tier) {
    return {ok: false, status: 400, reason: "unknown_product"};
  }

  const normalizedPlatform = safeString(platform, 20).toLowerCase();
  const cleanToken = safeString(verificationData, 16384);
  if (!cleanToken || (normalizedPlatform !== "android" && normalizedPlatform !== "ios")) {
    return {ok: false, status: 400, reason: "invalid_purchase_payload"};
  }

  if (env.FUNCTIONS_EMULATOR === "true") {
    return {
      ok: true,
      status: 200,
      tier,
      expiresAtMillis: Date.now() + 30 * 24 * 60 * 60 * 1000,
      orderId: `emulator_${Date.now()}`,
    };
  }

  const verificationResult = normalizedPlatform === "android" ?
    await verifyAndroidSubscription({
      packageName: safeString(packageName, 160) || safeString(env.ANDROID_PACKAGE_NAME, 160) || "com.slera.app",
      productId,
      purchaseToken: cleanToken,
      serviceAccountJson: env.GOOGLE_PLAY_SERVICE_ACCOUNT_JSON || "",
      httpClient,
    }) :
    await verifyAppleReceipt({
      productId,
      receiptData: cleanToken,
      sharedSecret: env.APPLE_SHARED_SECRET || "",
      httpClient,
    });

  if (!verificationResult.ok) {
    return verificationResult;
  }

  return {
    ok: true,
    status: 200,
    tier,
    expiresAtMillis: verificationResult.expiresAtMillis || null,
    orderId: verificationResult.orderId || null,
  };
}

const verifysubscriptionpurchase = onRequest(
    {
      cors: true,
      region: "us-central1",
      concurrency: 40,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({reason: "method_not_allowed"});
      }

      const user = await verifyServerAuth(req, true);
      if (!user) {
        return res.status(401).json({reason: "unauthenticated"});
      }

      try {
        const body = req.body || {};
        const platform = safeString(body.platform, 20);
        const productId = safeString(body.productId, 160);
        const verificationData = safeString(body.verificationData, 16384);
        const purchaseId = safeString(body.purchaseId, 200) || null;
        const packageName = safeString(body.packageName, 160);

        const result = await verifyStorePurchase({
          platform,
          productId,
          verificationData,
          packageName,
        });

        if (!result.ok) {
          return res.status(result.status).json({reason: result.reason});
        }

        const userRef = db.collection("users").doc(user.uid);
        const publicRef = db.collection("users_public").doc(user.uid);
        const batch = db.batch();

        batch.set(
            userRef,
            {
              subscriptionTier: result.tier,
              subscriptionProductId: productId,
              subscriptionPlatform: platform.toLowerCase(),
              subscriptionOrderId: result.orderId || purchaseId,
              subscriptionExpiresAtMillis: result.expiresAtMillis,
              subscriptionVerifiedAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            },
            {merge: true},
        );

        batch.set(
            publicRef,
            {
              subscriptionTier: result.tier,
              updatedAt: FieldValue.serverTimestamp(),
            },
            {merge: true},
        );

        await batch.commit();

        return res.status(200).json({
          verified: true,
          subscriptionTier: result.tier,
          productId,
          expiresAtMillis: result.expiresAtMillis,
        });
      } catch (error) {
        logger.error("Subscription purchase verification failed", {
          message: error.message,
        });
        return res.status(500).json({reason: "internal"});
      }
    },
);

module.exports = {
  verifysubscriptionpurchase,
  resolveTierFromProductId,
  verifyStorePurchase,
  verifyAndroidSubscription,
  verifyAppleReceipt,
};
