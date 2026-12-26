const {onRequest} = require("firebase-functions/v2/https");
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {getRemoteConfig} = require("firebase-admin/remote-config");
const crypto = require("crypto");
const axios = require("axios");
const {
  db,
  auth,
  FieldValue,
  logger,
  DAY_MS,
  REVERSE_TRIAL_PRODUCT_ID,
  REVERSE_TRIAL_PROVIDER,
  safeString,
  verifyServerAuth,
  resolveCreditPackGrant,
  resolveAiCreditAccount,
  effectiveSubscriptionTier,
  resolveReverseTrialConfig,
} = require("./config");

const REVERSE_TRIAL_RC_CACHE_TTL_MS = 5 * 60 * 1000;
let cachedReverseTrialRcValues = null;
let cachedReverseTrialRcAtMs = 0;

/**
 * Fetches Reverse Trial Remote Config values with a 5-minute TTL cache and
 * silent fallback to config.js / env defaults when unavailable.
 * @return {Promise<Object>}
 */
async function getReverseTrialRemoteConfig() {
  const now = Date.now();
  if (
    cachedReverseTrialRcValues &&
    now - cachedReverseTrialRcAtMs < REVERSE_TRIAL_RC_CACHE_TTL_MS
  ) {
    return cachedReverseTrialRcValues;
  }

  try {
    const rc = getRemoteConfig();
    const serverTemplate = await rc.getServerTemplate({
      defaultConfig: {
        feature_reverse_trial_enabled: "true",
        reverse_trial_days: "14",
      },
    });
    const evaluated = serverTemplate.evaluate();
    const values = {
      feature_reverse_trial_enabled: evaluated.getBoolean(
          "feature_reverse_trial_enabled",
      ),
      reverse_trial_days: evaluated.getNumber("reverse_trial_days"),
    };
    cachedReverseTrialRcValues = values;
    cachedReverseTrialRcAtMs = now;
    return values;
  } catch (_) {
    return {};
  }
}

/**
 * Normalizes an email address prior to SHA-256 anti-abuse hashing.
 * @param {*} email Raw email string.
 * @return {string}
 */
function normalizeEmailForTrialHash(email) {
  if (typeof email !== "string") return "";
  return email.trim().toLowerCase().substring(0, 320);
}

/**
 * Computes hex SHA-256 digest for an already-normalized email.
 * @param {string} normalizedEmail Trimmed lowercase email.
 * @return {string}
 */
function hashReverseTrialEmail(normalizedEmail) {
  return crypto
      .createHash("sha256")
      .update(String(normalizedEmail || ""), "utf8")
      .digest("hex");
}

/**
 * Builds deterministic billing_events/ marker document IDs for Reverse Trial.
 * Skips email marker generation for empty or anonymous accounts to avoid
 * sha256("") collisions.
 * @param {string} uid Firebase user ID.
 * @param {string=} email Raw email address.
 * @param {boolean=} isAnonymous Whether account is anonymous.
 * @return {Object} Marker IDs and normalized email.
 */
function reverseTrialMarkerIds(uid, email = "", isAnonymous = false) {
  const cleanUid = safeString(uid, 128);
  const normalizedEmail = isAnonymous ? "" : normalizeEmailForTrialHash(email);
  const hasValidEmail = Boolean(
      normalizedEmail &&
      normalizedEmail !== "anonymous" &&
      normalizedEmail.includes("@"),
  );
  return {
    uidMarkerId: cleanUid ? `reverse_trial_uid_${cleanUid}` : "",
    emailMarkerId: hasValidEmail ?
      `reverse_trial_email_${hashReverseTrialEmail(normalizedEmail)}` :
      null,
    normalizedEmail: hasValidEmail ? normalizedEmail : "",
  };
}

/**
 * Returns true if the user already holds an active paid subscription
 * (e.g. RevenueCat or direct store) that must never be overwritten by a trial.
 * @param {Object=} userData Private user document data.
 * @param {number=} nowMs Current epoch timestamp in milliseconds.
 * @return {boolean}
 */
function hasActivePaidSubscription(userData = {}, nowMs = Date.now()) {
  if (!userData || typeof userData !== "object") return false;
  const provider = safeString(userData.subscriptionProvider, 40).toLowerCase();
  const effectiveTier = effectiveSubscriptionTier(userData, nowMs);
  if (effectiveTier === "free") return false;
  if (provider === REVERSE_TRIAL_PROVIDER) return false;
  return true;
}

/**
 * Atomically and idempotently grants a server-side 14-day Plus Reverse Trial
 * on eligible user accounts using only client-immutable whitelisted fields.
 * @param {Object} params User identity inputs.
 * @param {Object=} deps Optional dependencies for testing.
 * @return {Promise<Object>}
 */
async function grantReverseTrialForUser(
    {uid, email = "", isAnonymous = false},
    deps = {},
) {
  const dbInstance = deps.dbInstance || db;
  const env = deps.env || process.env;
  const nowMs = Number.isFinite(deps.nowMs) ? deps.nowMs : Date.now();
  const timestampNow = deps.serverTimestamp ?
    deps.serverTimestamp() :
    FieldValue.serverTimestamp();
  const requireUserDoc = deps.requireUserDoc !== false;

  const rcOverrides = deps.reverseTrialConfig ||
    (deps.skipRemoteConfig || deps.dbInstance ?
      {} :
      await getReverseTrialRemoteConfig());
  const trialConfig = resolveReverseTrialConfig(env, rcOverrides);

  if (!trialConfig.feature_reverse_trial_enabled) {
    return {
      ok: true,
      status: 200,
      granted: false,
      reason: "reverse_trial_disabled",
    };
  }

  const cleanUid = safeString(uid, 128);
  if (!cleanUid) {
    return {
      ok: false,
      status: 400,
      granted: false,
      reason: "invalid_uid",
    };
  }

  const userRef = dbInstance.collection("users").doc(cleanUid);
  const publicRef = dbInstance.collection("users_public").doc(cleanUid);

  return dbInstance.runTransaction(async (transaction) => {
    const userSnap = await transaction.get(userRef);
    if (requireUserDoc && !userSnap.exists) {
      return {
        ok: false,
        status: 404,
        granted: false,
        reason: "user_not_found",
      };
    }

    const userData = userSnap.exists ? userSnap.data() || {} : {};

    if (hasActivePaidSubscription(userData, nowMs)) {
      return {
        ok: true,
        status: 200,
        granted: false,
        reason: "active_subscription_exists",
        subscriptionTier: effectiveSubscriptionTier(userData, nowMs),
        subscriptionStatus: safeString(userData.subscriptionStatus, 40) || "active",
        subscriptionExpiresAtMillis: userData.subscriptionExpiresAtMillis || null,
      };
    }

    const resolvedEmail = isAnonymous ? "" : (email || userData.email || "");
    const {
      uidMarkerId,
      emailMarkerId,
      normalizedEmail,
    } = reverseTrialMarkerIds(cleanUid, resolvedEmail, isAnonymous);

    const uidMarkerRef = dbInstance.collection("billing_events").doc(uidMarkerId);
    const uidMarkerSnap = await transaction.get(uidMarkerRef);
    const provider = safeString(userData.subscriptionProvider, 40).toLowerCase();

    if (uidMarkerSnap.exists || provider === REVERSE_TRIAL_PROVIDER) {
      return {
        ok: true,
        status: 200,
        granted: false,
        alreadyClaimed: true,
        reason: "already_claimed_uid",
        subscriptionTier: effectiveSubscriptionTier(userData, nowMs),
        subscriptionStatus: safeString(userData.subscriptionStatus, 40) || "none",
        subscriptionExpiresAtMillis: userData.subscriptionExpiresAtMillis || null,
      };
    }

    let emailMarkerRef = null;
    if (emailMarkerId) {
      emailMarkerRef = dbInstance.collection("billing_events").doc(emailMarkerId);
      const emailMarkerSnap = await transaction.get(emailMarkerRef);
      if (emailMarkerSnap.exists) {
        return {
          ok: true,
          status: 200,
          granted: false,
          alreadyClaimed: true,
          reason: "already_claimed_email",
          subscriptionTier: effectiveSubscriptionTier(userData, nowMs),
          subscriptionStatus: safeString(userData.subscriptionStatus, 40) || "none",
          subscriptionExpiresAtMillis: userData.subscriptionExpiresAtMillis || null,
        };
      }
    }

    const expiresAtMillis = nowMs + trialConfig.reverse_trial_days * DAY_MS;

    transaction.set(
        userRef,
        {
          subscriptionTier: "plus",
          subscriptionStatus: "trialing",
          subscriptionProvider: REVERSE_TRIAL_PROVIDER,
          subscriptionProductId: REVERSE_TRIAL_PRODUCT_ID,
          subscriptionExpiresAtMillis: expiresAtMillis,
          subscriptionVerifiedAt: timestampNow,
          updatedAt: timestampNow,
        },
        {merge: true},
    );

    transaction.set(
        publicRef,
        {
          subscriptionTier: "plus",
          updatedAt: timestampNow,
        },
        {merge: true},
    );

    transaction.set(uidMarkerRef, {
      eventId: uidMarkerId,
      eventType: "REVERSE_TRIAL_GRANTED",
      markerType: "uid",
      userId: cleanUid,
      productId: REVERSE_TRIAL_PRODUCT_ID,
      trialDays: trialConfig.reverse_trial_days,
      expiresAtMillis,
      createdAt: timestampNow,
    });

    if (emailMarkerRef && emailMarkerId) {
      transaction.set(emailMarkerRef, {
        eventId: emailMarkerId,
        eventType: "REVERSE_TRIAL_GRANTED",
        markerType: "email",
        userId: cleanUid,
        emailHash: hashReverseTrialEmail(normalizedEmail),
        productId: REVERSE_TRIAL_PRODUCT_ID,
        trialDays: trialConfig.reverse_trial_days,
        expiresAtMillis,
        createdAt: timestampNow,
      });
    }

    return {
      ok: true,
      status: 200,
      granted: true,
      alreadyClaimed: false,
      subscriptionTier: "plus",
      subscriptionStatus: "trialing",
      subscriptionProvider: REVERSE_TRIAL_PROVIDER,
      subscriptionProductId: REVERSE_TRIAL_PRODUCT_ID,
      subscriptionExpiresAtMillis: expiresAtMillis,
      trialDays: trialConfig.reverse_trial_days,
    };
  });
}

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
  if (!Number.isFinite(expiresMs) || expiresMs <= Date.now()) {
    return {ok: false, status: 403, reason: "subscription_expired"};
  }

  return {
    ok: true,
    status: 200,
    expiresAtMillis: expiresMs,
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

  const expectedPackageName = safeString(env.ANDROID_PACKAGE_NAME, 160) || "app.slera";
  const providedPackageName = safeString(packageName, 160);
  if (normalizedPlatform === "android" && providedPackageName && providedPackageName !== expectedPackageName) {
    return {ok: false, status: 400, reason: "package_name_mismatch"};
  }

  const verificationResult = normalizedPlatform === "android" ?
    await verifyAndroidSubscription({
      packageName: expectedPackageName,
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

/**
 * Atomically binds a verified store purchase token/order ID to a single Firebase UID
 * to prevent cross-account subscription replay, and upgrades the user's tier.
 * @param {Object} params Claim inputs & dependencies.
 * @return {Promise<Object>} Claim outcome.
 */
async function claimStorePurchaseTransaction({
  dbInstance = db,
  uid,
  platform,
  productId,
  verificationData,
  purchaseId = null,
  result,
  serverTimestamp = () => FieldValue.serverTimestamp(),
}) {
  const normalizedPlatform = safeString(platform, 20).toLowerCase();
  const claimKeySource = `${normalizedPlatform}:${result.orderId || verificationData}`;
  const claimHash = crypto.createHash("sha256").update(claimKeySource).digest("hex");
  const claimRef = dbInstance.collection("billing_events").doc(`store_${claimHash}`);
  const userRef = dbInstance.collection("users").doc(uid);
  const publicRef = dbInstance.collection("users_public").doc(uid);

  return dbInstance.runTransaction(async (transaction) => {
    const existingClaim = await transaction.get(claimRef);
    if (existingClaim.exists) {
      const claimData = existingClaim.data() || {};
      if (claimData.userId && claimData.userId !== uid) {
        return {ok: false, status: 409, reason: "purchase_already_claimed"};
      }
    }

    transaction.set(
        claimRef,
        {
          userId: uid,
          platform: normalizedPlatform,
          productId,
          orderId: result.orderId || purchaseId,
          tier: result.tier,
          expiresAtMillis: result.expiresAtMillis,
          claimedAt: existingClaim.exists ?
            (existingClaim.data().claimedAt || serverTimestamp()) :
            serverTimestamp(),
          updatedAt: serverTimestamp(),
        },
        {merge: true},
    );

    transaction.set(
        userRef,
        {
          subscriptionTier: result.tier,
          subscriptionStatus: "active",
          subscriptionProductId: productId,
          subscriptionPlatform: normalizedPlatform,
          subscriptionProvider: "direct_store",
          subscriptionOrderId: result.orderId || purchaseId,
          subscriptionExpiresAtMillis: result.expiresAtMillis,
          subscriptionVerifiedAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
        },
        {merge: true},
    );

    transaction.set(
        publicRef,
        {
          subscriptionTier: result.tier,
          updatedAt: serverTimestamp(),
        },
        {merge: true},
    );

    return {
      ok: true,
      status: 200,
      tier: result.tier,
      expiresAtMillis: result.expiresAtMillis,
    };
  });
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

        const claimOutcome = await claimStorePurchaseTransaction({
          uid: user.uid,
          platform,
          productId,
          verificationData,
          purchaseId,
          result,
        });
        if (!claimOutcome.ok) {
          return res.status(claimOutcome.status).json({reason: claimOutcome.reason});
        }

        return res.status(200).json({
          verified: true,
          subscriptionTier: claimOutcome.tier,
          productId,
          expiresAtMillis: claimOutcome.expiresAtMillis,
        });
      } catch (error) {
        logger.error("Subscription purchase verification failed", {
          message: error.message,
        });
        return res.status(500).json({reason: "internal"});
      }
    },
);

/**
 * Constant-time bearer/raw secret comparison for RevenueCat webhooks.
 * @param {string=} authHeader Incoming Authorization header value.
 * @param {string=} expectedSecret Configured shared webhook secret.
 * @return {boolean}
 */
function verifyRevenueCatAuthHeader(
    authHeader,
    expectedSecret = process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || "",
) {
  const expected = safeString(expectedSecret, 512);
  const actual = safeString(authHeader, 512);
  if (!expected || !actual) return false;

  const normalizedExpected = expected.replace(/^Bearer\s+/i, "").trim();
  const normalizedActual = actual.replace(/^Bearer\s+/i, "").trim();
  if (!normalizedExpected || !normalizedActual) return false;

  const expectedBuf = Buffer.from(normalizedExpected, "utf8");
  const actualBuf = Buffer.from(normalizedActual, "utf8");
  if (expectedBuf.length !== actualBuf.length) return false;
  return crypto.timingSafeEqual(expectedBuf, actualBuf);
}

/**
 * Resolves subscription tier from RevenueCat entitlements or product SKU.
 * @param {Object} event RevenueCat webhook event object.
 * @param {Object=} env Environment map override.
 * @return {string|null} "pro" | "plus" | null
 */
function resolveTierFromRevenueCatEvent(event, env = process.env) {
  if (!event || typeof event !== "object") return null;
  const entitlements = [];
  if (Array.isArray(event.entitlement_ids)) {
    for (const id of event.entitlement_ids) {
      const clean = safeString(id, 80).toLowerCase();
      if (clean) entitlements.push(clean);
    }
  }
  const singleEntitlement = safeString(event.entitlement_id, 80).toLowerCase();
  if (singleEntitlement) entitlements.push(singleEntitlement);

  if (entitlements.includes("pro") || entitlements.includes("slera_pro")) {
    return "pro";
  }
  if (entitlements.includes("plus") || entitlements.includes("slera_plus")) {
    return "plus";
  }

  return resolveTierFromProductId(event.product_id, env);
}

/**
 * Maps RevenueCat store identifier to normalized platform label.
 * @param {*} store Store identifier from RevenueCat event.
 * @return {string}
 */
function mapRevenueCatPlatform(store) {
  const normalized = safeString(store, 40).toUpperCase();
  if (normalized === "PLAY_STORE" || normalized === "AMAZON") return "android";
  if (normalized === "APP_STORE" || normalized === "MAC_APP_STORE") return "ios";
  if (normalized === "STRIPE") return "web";
  return normalized ? normalized.toLowerCase() : "unknown";
}

/**
 * Resolves Firebase UID from RevenueCat event identifiers, ignoring anonymous IDs.
 * @param {Object} event RevenueCat event payload.
 * @return {string}
 */
function resolveRevenueCatAppUserId(event) {
  if (!event || typeof event !== "object") return "";
  const candidates = [
    event.app_user_id,
    event.original_app_user_id,
    ...(Array.isArray(event.aliases) ? event.aliases : []),
  ];
  for (const raw of candidates) {
    const candidate = safeString(raw, 128);
    if (!candidate) continue;
    if (candidate.startsWith("$RCAnonymousID:")) continue;
    return candidate;
  }
  return "";
}

/**
 * Processes an authenticated RevenueCat webhook event idempotently in Firestore.
 * @param {Object} event RevenueCat event object.
 * @param {Object=} deps Injected dependencies for testing.
 * @return {Promise<Object>}
 */
async function processRevenueCatEvent(event, deps = {}) {
  const dbInstance = deps.dbInstance || db;
  const env = deps.env || process.env;
  const nowMs = Number.isFinite(deps.nowMs) ? deps.nowMs : Date.now();
  const resolveCreditAccount = deps.resolveCreditAccount || resolveAiCreditAccount;
  const timestampNow = deps.serverTimestamp ?
    deps.serverTimestamp() :
    FieldValue.serverTimestamp();

  if (!event || typeof event !== "object") {
    return {ok: false, status: 400, reason: "invalid_event"};
  }

  const eventId = safeString(event.id, 180);
  const eventType = safeString(event.type, 80).toUpperCase();
  if (!eventId || !eventType) {
    return {ok: false, status: 400, reason: "invalid_event"};
  }

  if (eventType === "TEST") {
    return {ok: true, status: 200, ignored: true, reason: "test_event"};
  }

  const uid = resolveRevenueCatAppUserId(event);
  if (!uid) {
    return {ok: true, status: 200, ignored: true, reason: "anonymous_user"};
  }

  const productId = safeString(event.product_id, 160) || null;
  const platform = mapRevenueCatPlatform(event.store);
  const orderId = safeString(
      event.transaction_id || event.original_transaction_id,
      160,
  ) || null;
  const rawExpiresMs = Number(event.expiration_at_ms || 0);
  const expiresAtMillis =
    Number.isFinite(rawExpiresMs) && rawExpiresMs > 0 ? rawExpiresMs : null;

  let resolvedCreditAccount = null;
  const creditGrant =
    eventType === "NON_RENEWING_PURCHASE" ?
      resolveCreditPackGrant(productId, env) :
      0;
  if (eventType === "NON_RENEWING_PURCHASE" && creditGrant > 0) {
    resolvedCreditAccount = await resolveCreditAccount(uid, nowMs);
  }

  const eventRef = dbInstance.collection("billing_events").doc(eventId);
  const userRef = dbInstance.collection("users").doc(uid);
  const publicRef = dbInstance.collection("users_public").doc(uid);

  const txResult = await dbInstance.runTransaction(async (transaction) => {
    const existingEvent = await transaction.get(eventRef);
    if (existingEvent.exists) {
      return {ok: true, status: 200, duplicate: true};
    }

    const baseAudit = {
      eventId,
      eventType,
      userId: uid,
      productId,
      environment: safeString(event.environment, 40) || "PRODUCTION",
      processedAt: timestampNow,
    };

    if (
      eventType === "INITIAL_PURCHASE" ||
      eventType === "RENEWAL" ||
      eventType === "UNCANCELLATION" ||
      eventType === "PRODUCT_CHANGE"
    ) {
      const tier = resolveTierFromRevenueCatEvent(event, env);
      if (!tier) {
        transaction.set(eventRef, {...baseAudit, ignoredReason: "unknown_entitlement"});
        return {ok: true, status: 200, ignored: true, reason: "unknown_entitlement"};
      }

      transaction.set(
          userRef,
          {
            subscriptionTier: tier,
            subscriptionStatus: "active",
            subscriptionProductId: productId,
            subscriptionPlatform: platform,
            subscriptionProvider: "revenuecat",
            subscriptionOrderId: orderId,
            subscriptionExpiresAtMillis: expiresAtMillis,
            revenueCatAppUserId: safeString(event.app_user_id, 128) || uid,
            subscriptionVerifiedAt: timestampNow,
            updatedAt: timestampNow,
          },
          {merge: true},
      );
      transaction.set(
          publicRef,
          {
            subscriptionTier: tier,
            updatedAt: timestampNow,
          },
          {merge: true},
      );
      transaction.set(eventRef, {...baseAudit, subscriptionTier: tier, status: "active"});
      return {ok: true, status: 200, subscriptionTier: tier, subscriptionStatus: "active"};
    }

    if (eventType === "CANCELLATION") {
      const cancelReason = safeString(event.cancel_reason, 80).toUpperCase();
      if (cancelReason === "CUSTOMER_SUPPORT") {
        transaction.set(
            userRef,
            {
              subscriptionTier: "free",
              subscriptionStatus: "revoked",
              subscriptionExpiresAtMillis: expiresAtMillis || nowMs,
              subscriptionProvider: "revenuecat",
              updatedAt: timestampNow,
            },
            {merge: true},
        );
        transaction.set(
            publicRef,
            {
              subscriptionTier: "free",
              updatedAt: timestampNow,
            },
            {merge: true},
        );
        transaction.set(eventRef, {...baseAudit, subscriptionTier: "free", status: "revoked"});
        return {ok: true, status: 200, subscriptionTier: "free", subscriptionStatus: "revoked"};
      }

      const tier = resolveTierFromRevenueCatEvent(event, env);
      const userUpdate = {
        subscriptionStatus: "canceled",
        subscriptionProvider: "revenuecat",
        subscriptionExpiresAtMillis: expiresAtMillis,
        updatedAt: timestampNow,
      };
      if (tier) {
        userUpdate.subscriptionTier = tier;
      }
      transaction.set(userRef, userUpdate, {merge: true});
      transaction.set(eventRef, {...baseAudit, status: "canceled"});
      return {ok: true, status: 200, subscriptionStatus: "canceled"};
    }

    if (eventType === "BILLING_ISSUE") {
      transaction.set(
          userRef,
          {
            subscriptionStatus: "grace_period",
            subscriptionExpiresAtMillis: expiresAtMillis,
            subscriptionProvider: "revenuecat",
            updatedAt: timestampNow,
          },
          {merge: true},
      );
      transaction.set(eventRef, {...baseAudit, status: "grace_period"});
      return {ok: true, status: 200, subscriptionStatus: "grace_period"};
    }

    if (eventType === "EXPIRATION" || eventType === "REFUND") {
      const nextStatus = eventType === "REFUND" ? "revoked" : "expired";
      transaction.set(
          userRef,
          {
            subscriptionTier: "free",
            subscriptionStatus: nextStatus,
            subscriptionExpiresAtMillis: expiresAtMillis || nowMs,
            subscriptionProvider: "revenuecat",
            updatedAt: timestampNow,
          },
          {merge: true},
      );
      transaction.set(
          publicRef,
          {
            subscriptionTier: "free",
            updatedAt: timestampNow,
          },
          {merge: true},
      );
      transaction.set(eventRef, {...baseAudit, subscriptionTier: "free", status: nextStatus});
      return {ok: true, status: 200, subscriptionTier: "free", subscriptionStatus: nextStatus};
    }

    if (eventType === "NON_RENEWING_PURCHASE") {
      if (creditGrant <= 0 || !resolvedCreditAccount) {
        transaction.set(eventRef, {...baseAudit, ignoredReason: "unknown_credit_pack"});
        return {ok: true, status: 200, ignored: true, reason: "unknown_credit_pack"};
      }

      const accountRef = dbInstance
          .collection("ai_credit_accounts")
          .doc(resolvedCreditAccount.accountId);
      const accountSnap = await transaction.get(accountRef);
      const existingBonus = Math.max(
          0,
          Number((accountSnap.exists ? accountSnap.data().bonusCredits : 0) || 0),
      );
      const nextBonus = existingBonus + creditGrant;
      const grantRef = accountRef.collection("grants").doc(eventId);

      transaction.set(
          accountRef,
          {
            ownerType: resolvedCreditAccount.ownerType,
            ownerId: resolvedCreditAccount.ownerId,
            tier: resolvedCreditAccount.tier,
            monthlyCredits: resolvedCreditAccount.entitlement.monthlyCredits,
            dailyGuardrail: resolvedCreditAccount.entitlement.dailyGuardrail,
            maxAccounts: resolvedCreditAccount.entitlement.maxAccounts,
            maxKitchens: resolvedCreditAccount.entitlement.maxKitchens,
            bonusCredits: nextBonus,
            updatedAt: timestampNow,
          },
          {merge: true},
      );
      transaction.set(grantRef, {
        eventId,
        userId: uid,
        productId,
        creditsGranted: creditGrant,
        orderId,
        provider: "revenuecat",
        createdAt: timestampNow,
      });
      transaction.set(eventRef, {
        ...baseAudit,
        accountId: resolvedCreditAccount.accountId,
        creditsGranted: creditGrant,
      });
      return {
        ok: true,
        status: 200,
        accountId: resolvedCreditAccount.accountId,
        creditsGranted: creditGrant,
        bonusCredits: nextBonus,
      };
    }

    transaction.set(eventRef, {...baseAudit, ignoredReason: "unhandled_event_type"});
    return {ok: true, status: 200, ignored: true, reason: "unhandled_event_type"};
  });

  return txResult;
}

const revenuecatwebhook = onRequest(
    {
      cors: false,
      region: "us-central1",
      concurrency: 40,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({reason: "method_not_allowed"});
      }

      if (process.env.FUNCTIONS_EMULATOR !== "true") {
        const expectedSecret = safeString(
            process.env.REVENUECAT_WEBHOOK_AUTH_HEADER,
            512,
        );
        if (!expectedSecret) {
          logger.error("REVENUECAT_WEBHOOK_AUTH_HEADER is not configured");
          return res.status(503).json({reason: "webhook_unconfigured"});
        }
        if (!verifyRevenueCatAuthHeader(req.get("authorization"), expectedSecret)) {
          return res.status(401).json({reason: "unauthorized"});
        }
      }

      try {
        const payload = req.body || {};
        const event = payload.event && typeof payload.event === "object" ?
          payload.event :
          payload;
        const result = await processRevenueCatEvent(event);
        return res.status(result.status || 200).json(result);
      } catch (error) {
        logger.error("RevenueCat webhook processing failed", {
          message: error.message,
        });
        return res.status(500).json({reason: "internal"});
      }
    },
);

const onUserCreatedGrantReverseTrial = onDocumentCreated(
    "users/{uid}",
    async (event) => {
      if (!event.data) return;
      const uid = safeString(event.params && event.params.uid, 128);
      if (!uid) return;
      const data = event.data.data() || {};

      let authEmail = "";
      let isAnonymous = Boolean(data.isAnonymous);
      try {
        const authRecord = await auth.getUser(uid);
        if (authRecord) {
          authEmail = safeString(authRecord.email, 320);
          const providers = Array.isArray(authRecord.providerData) ?
            authRecord.providerData :
            [];
          if (!authEmail && providers.length === 0) {
            isAnonymous = true;
          }
        }
      } catch (_) {
        // Auth lookup optional; fallback to user document email.
      }

      // Do not grant Reverse Trial to temporary anonymous guest accounts;
      // they receive it once linked/upgraded to a permanent account.
      if (isAnonymous) {
        return;
      }

      await grantReverseTrialForUser({
        uid,
        email: authEmail || data.email || "",
        isAnonymous,
      });
    },
);

const claimreversetrial = onRequest(
    {
      cors: true,
      region: "us-central1",
      concurrency: 40,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({granted: false, reason: "method_not_allowed"});
      }

      const user = await verifyServerAuth(req, true);
      if (!user) {
        return res.status(401).json({granted: false, reason: "unauthenticated"});
      }

      try {
        const isAnonymous = Boolean(
            user.firebase &&
            user.firebase.sign_in_provider === "anonymous",
        );
        const result = await grantReverseTrialForUser({
          uid: user.uid,
          email: user.email || "",
          isAnonymous,
        });
        return res.status(result.status || 200).json(result);
      } catch (error) {
        logger.error("claimreversetrial failed", {
          message: error && error.message ? error.message : String(error),
          uid: user.uid,
        });
        return res.status(500).json({granted: false, reason: "internal"});
      }
    },
);

module.exports = {
  verifysubscriptionpurchase,
  revenuecatwebhook,
  onUserCreatedGrantReverseTrial,
  claimreversetrial,
  resolveTierFromProductId,
  verifyStorePurchase,
  claimStorePurchaseTransaction,
  verifyAndroidSubscription,
  verifyAppleReceipt,
  verifyRevenueCatAuthHeader,
  resolveTierFromRevenueCatEvent,
  resolveRevenueCatAppUserId,
  processRevenueCatEvent,
  normalizeEmailForTrialHash,
  hashReverseTrialEmail,
  reverseTrialMarkerIds,
  hasActivePaidSubscription,
  grantReverseTrialForUser,
};
