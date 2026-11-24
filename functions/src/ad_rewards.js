const {onRequest} = require("firebase-functions/v2/https");
const crypto = require("crypto");
const axios = require("axios");
const {
  db,
  FieldValue,
  AI_CREDIT_REGION,
  safeString,
  aiCreditDayId,
  aiCreditPeriodId,
  resolveAiCreditAccount,
  logger,
} = require("./config");

const ADMOB_VERIFIER_KEYS_URL =
  "https://www.gstatic.com/admob/reward/verifier-keys.json";
const KEY_CACHE_TTL_MS = 24 * 60 * 60 * 1000;
const DEFAULT_REWARDED_CREDITS_PER_AD = 1;
const DEFAULT_REWARDED_DAILY_CAP = 2;
const DEFAULT_REWARDED_MONTHLY_CAP = 15;

let cachedVerifierKeys = null;
let cachedKeysFetchedAtMs = 0;

/**
 * Decodes a base64 or base64url string into a raw Buffer.
 * @param {string} value Base64/base64url input.
 * @return {Buffer}
 */
function decodeBase64UrlToBuffer(value) {
  const cleaned = String(value || "")
      .trim()
      .replace(/-/g, "+")
      .replace(/_/g, "/");
  if (!cleaned) return Buffer.alloc(0);
  const padLen = (4 - (cleaned.length % 4)) % 4;
  return Buffer.from(cleaned + "=".repeat(padLen), "base64");
}

/**
 * Extracts and URL-decodes the canonical AdMob SSV query string prior to `&signature=`.
 * Per AdMob SSV docs, query parameter values are decoded before ECDSA-SHA256 verification.
 *
 * @param {string} rawUrlOrQuery Full request URL/path or raw query string.
 * @return {string}
 */
function extractVerifiableSsvPayload(rawUrlOrQuery) {
  const raw = String(rawUrlOrQuery || "").trim();
  if (!raw) return "";

  const qIndex = raw.indexOf("?");
  const queryString = qIndex >= 0 ? raw.slice(qIndex + 1) : raw;
  const sigMarkerIndex = queryString.indexOf("&signature=");
  if (sigMarkerIndex < 0) {
    return "";
  }

  const rawBeforeSig = queryString.slice(0, sigMarkerIndex);
  if (!rawBeforeSig) return "";

  const decodedParts = [];
  const pairs = rawBeforeSig.split("&");
  for (const pair of pairs) {
    if (!pair) continue;
    const eqIndex = pair.indexOf("=");
    if (eqIndex < 0) {
      decodedParts.push(decodeQueryComponentSafe(pair));
      continue;
    }
    const key = decodeQueryComponentSafe(pair.slice(0, eqIndex));
    const val = decodeQueryComponentSafe(pair.slice(eqIndex + 1));
    decodedParts.push(`${key}=${val}`);
  }
  return decodedParts.join("&");
}

/**
 * Safely decodes a query component while falling back to the raw token if malformed.
 * @param {string} token Encoded query key or value.
 * @return {string}
 */
function decodeQueryComponentSafe(token) {
  const normalized = String(token || "").replace(/\+/g, " ");
  try {
    return decodeURIComponent(normalized);
  } catch (_) {
    return normalized;
  }
}

/**
 * Normalizes AdMob verifier-keys JSON into a `{[keyId]: pem}` map.
 * @param {*} rawBody JSON payload from Google AdMob key endpoint.
 * @return {Object<string, string>}
 */
function parseVerifierKeysPayload(rawBody) {
  const map = {};
  const list = rawBody && Array.isArray(rawBody.keys) ? rawBody.keys : [];
  for (const item of list) {
    if (!item || item.keyId === undefined || item.keyId === null) continue;
    const keyId = String(item.keyId).trim();
    if (!keyId) continue;
    let pem = typeof item.pem === "string" ? item.pem.trim() : "";
    if (!pem && typeof item.base64 === "string" && item.base64.trim()) {
      const wrapped = item.base64.trim().replace(/(.{64})/g, "$1\n").trim();
      pem = `-----BEGIN PUBLIC KEY-----\n${wrapped}\n-----END PUBLIC KEY-----`;
    }
    if (pem) {
      map[keyId] = pem;
    }
  }
  return map;
}

/**
 * Fetches and caches Google's official AdMob Rewarded SSV ECDSA public keys.
 * @param {Object=} options Optional fetch config.
 * @return {Promise<Object<string, string>>}
 */
async function fetchAdMobVerifierKeys(options = {}) {
  const nowMs = Number.isFinite(options.nowMs) ? options.nowMs : Date.now();
  const forceRefresh = options.forceRefresh === true;
  if (
    !forceRefresh &&
    cachedVerifierKeys &&
    nowMs - cachedKeysFetchedAtMs < KEY_CACHE_TTL_MS
  ) {
    return cachedVerifierKeys;
  }

  const httpGet = options.httpGet || axios.get;
  const response = await httpGet(ADMOB_VERIFIER_KEYS_URL, {timeout: 8000});
  const parsed = parseVerifierKeysPayload(response && response.data);
  if (Object.keys(parsed).length === 0) {
    throw new Error("empty_verifier_keys");
  }
  cachedVerifierKeys = parsed;
  cachedKeysFetchedAtMs = nowMs;
  return parsed;
}

/**
 * Verifies an AdMob SSV ECDSA-SHA256 callback signature against a key map.
 * @param {Object} params Verification inputs.
 * @return {boolean}
 */
function verifyAdMobSsvSignature({rawUrl, signature, keyId, keysMap}) {
  const cleanKeyId = safeString(keyId, 80);
  const cleanSig = safeString(signature, 512);
  if (!cleanKeyId || !cleanSig || !keysMap || !keysMap[cleanKeyId]) {
    return false;
  }

  const payload = extractVerifiableSsvPayload(rawUrl);
  if (!payload) {
    return false;
  }

  const signatureBuffer = decodeBase64UrlToBuffer(cleanSig);
  if (signatureBuffer.length === 0) {
    return false;
  }

  try {
    return crypto.verify(
        "sha256",
        Buffer.from(payload, "utf8"),
        keysMap[cleanKeyId],
        signatureBuffer,
    );
  } catch (_) {
    return false;
  }
}

/**
 * Parses optional JSON `custom_data` attached by the app to AdMob SSV options.
 * @param {*} rawCustomData Query parameter string.
 * @return {Object}
 */
function parseSsvCustomData(rawCustomData) {
  const cleaned = safeString(rawCustomData, 500);
  if (!cleaned) return {};
  try {
    const parsed = JSON.parse(cleaned);
    return parsed && typeof parsed === "object" ? parsed : {};
  } catch (_) {
    return {};
  }
}

/**
 * Resolves positive integer configuration from env with safe fallback.
 * @param {*} rawValue Environment variable string.
 * @param {number} fallback Default integer value.
 * @param {number} min Minimum allowed value.
 * @param {number} max Maximum allowed value.
 * @return {number}
 */
function positiveBoundedInt(rawValue, fallback, min, max) {
  const parsed = Number.parseInt(String(rawValue || ""), 10);
  if (!Number.isFinite(parsed) || parsed < min || parsed > max) {
    return fallback;
  }
  return parsed;
}

/**
 * Validates optional comma-separated rewarded ad unit allowlist from env.
 * @param {string} adUnit Ad unit reported by AdMob SSV query.
 * @param {Object=} env Environment object.
 * @return {boolean}
 */
function isAllowedRewardedAdUnit(adUnit, env = process.env) {
  const configured = safeString(env && env.ADMOB_REWARDED_AD_UNIT_IDS, 800);
  if (!configured) return true;
  const allowlist = configured
      .split(",")
      .map((item) => item.trim())
      .filter(Boolean);
  if (allowlist.length === 0) return true;
  return Boolean(adUnit && allowlist.includes(adUnit));
}

/**
 * Atomically grants self-funding AI bonus credits for a verified AdMob SSV event.
 * Enforces idempotency per `transaction_id` and per-account UTC daily caps.
 *
 * @param {Object} query Parsed callback query parameters.
 * @param {Object=} deps Injected dependencies for unit testing.
 * @return {Promise<Object>}
 */
async function processAdMobSsvReward(query, deps = {}) {
  const dbInstance = deps.dbInstance || db;
  const env = deps.env || process.env;
  const nowMs = Number.isFinite(deps.nowMs) ? deps.nowMs : Date.now();
  const resolveCreditAccount = deps.resolveCreditAccount || resolveAiCreditAccount;
  const timestampNow = deps.serverTimestamp ?
    deps.serverTimestamp() :
    FieldValue.serverTimestamp();

  const uid = safeString(query && query.user_id, 128);
  const transactionId = safeString(query && query.transaction_id, 180);
  const adUnit = safeString(query && query.ad_unit, 160);
  const keyId = safeString(query && query.key_id, 80);
  const customData = parseSsvCustomData(query && query.custom_data);
  const placement = safeString(customData.placement, 80) || null;

  if (!uid || !transactionId) {
    return {ok: false, status: 400, reason: "missing_required_params"};
  }

  if (!isAllowedRewardedAdUnit(adUnit, env)) {
    return {ok: false, status: 403, reason: "invalid_ad_unit"};
  }

  const creditsPerAd = positiveBoundedInt(
      env && env.ADMOB_REWARDED_CREDITS_PER_AD,
      DEFAULT_REWARDED_CREDITS_PER_AD,
      1,
      20,
  );
  const dailyCap = positiveBoundedInt(
      env && env.ADMOB_REWARDED_DAILY_CAP,
      DEFAULT_REWARDED_DAILY_CAP,
      1,
      50,
  );
  const monthlyCap = positiveBoundedInt(
      env && env.ADMOB_REWARDED_MONTHLY_CAP,
      DEFAULT_REWARDED_MONTHLY_CAP,
      1,
      200,
  );

  const nowDate = new Date(nowMs);
  const dayId = aiCreditDayId(nowDate);
  const monthId = aiCreditPeriodId(nowDate);
  const resolvedAccount = await resolveCreditAccount(uid, nowMs);
  const userRef = dbInstance.collection("users").doc(uid);
  const eventRef = dbInstance.collection("ad_reward_events").doc(transactionId);
  const accountRef = dbInstance
      .collection("ai_credit_accounts")
      .doc(resolvedAccount.accountId);
  const grantRef = accountRef.collection("grants").doc(`admob_${transactionId}`);

  return dbInstance.runTransaction(async (transaction) => {
    const [userSnap, eventSnap, accountSnap] = await transaction.getAll(
        userRef,
        eventRef,
        accountRef,
    );

    if (!userSnap.exists) {
      return {ok: false, status: 404, reason: "user_not_found"};
    }

    if (eventSnap.exists) {
      return {
        ok: true,
        status: 200,
        duplicate: true,
        accountId: resolvedAccount.accountId,
        creditsGranted: 0,
      };
    }

    const accountData = accountSnap.exists ? accountSnap.data() || {} : {};
    const usedToday =
      accountData.rewardedAdDayDate === dayId ?
        Math.max(0, Number(accountData.rewardedAdsToday || 0)) :
        0;
    const usedThisMonth =
      accountData.rewardedAdMonthId === monthId ?
        Math.max(0, Number(accountData.rewardedAdsThisMonth || 0)) :
        0;

    if (usedToday >= dailyCap || usedThisMonth >= monthlyCap) {
      const monthlyCapReached = usedThisMonth >= monthlyCap;
      transaction.set(eventRef, {
        transactionId,
        userId: uid,
        accountId: resolvedAccount.accountId,
        keyId: keyId || null,
        adUnit: adUnit || null,
        placement,
        creditsGranted: 0,
        rewardedAdDayDate: dayId,
        rewardedAdsToday: usedToday,
        rewardedAdMonthId: monthId,
        rewardedAdsThisMonth: usedThisMonth,
        status: "cap_reached",
        createdAt: timestampNow,
      });
      return {
        ok: true,
        status: 200,
        capReached: true,
        monthlyCapReached,
        accountId: resolvedAccount.accountId,
        creditsGranted: 0,
        rewardedAdsToday: usedToday,
        dailyCap,
        rewardedAdsThisMonth: usedThisMonth,
        monthlyCap,
      };
    }

    const currentBonus = Math.max(0, Number(accountData.bonusCredits || 0));
    const nextBonus = currentBonus + creditsPerAd;
    const nextAdsToday = usedToday + 1;
    const nextAdsThisMonth = usedThisMonth + 1;

    transaction.set(
        accountRef,
        {
          ownerType: resolvedAccount.ownerType,
          ownerId: resolvedAccount.ownerId,
          tier: resolvedAccount.tier,
          monthlyCredits: resolvedAccount.entitlement.monthlyCredits,
          dailyGuardrail: resolvedAccount.entitlement.dailyGuardrail,
          maxAccounts: resolvedAccount.entitlement.maxAccounts,
          maxKitchens: resolvedAccount.entitlement.maxKitchens,
          bonusCredits: nextBonus,
          rewardedAdDayDate: dayId,
          rewardedAdsToday: nextAdsToday,
          rewardedAdMonthId: monthId,
          rewardedAdsThisMonth: nextAdsThisMonth,
          updatedAt: timestampNow,
        },
        {merge: true},
    );

    transaction.set(grantRef, {
      eventId: `admob_${transactionId}`,
      transactionId,
      userId: uid,
      adUnit: adUnit || null,
      placement,
      creditsGranted: creditsPerAd,
      provider: "admob_ssv",
      createdAt: timestampNow,
    });

    transaction.set(eventRef, {
      transactionId,
      userId: uid,
      accountId: resolvedAccount.accountId,
      keyId: keyId || null,
      adUnit: adUnit || null,
      placement,
      creditsGranted: creditsPerAd,
      bonusCredits: nextBonus,
      rewardedAdDayDate: dayId,
      rewardedAdsToday: nextAdsToday,
      rewardedAdMonthId: monthId,
      rewardedAdsThisMonth: nextAdsThisMonth,
      status: "credited",
      createdAt: timestampNow,
    });

    return {
      ok: true,
      status: 200,
      accountId: resolvedAccount.accountId,
      creditsGranted: creditsPerAd,
      bonusCredits: nextBonus,
      rewardedAdsToday: nextAdsToday,
      dailyCap,
      rewardedAdsThisMonth: nextAdsThisMonth,
      monthlyCap,
    };
  });
}

const admobssvcallback = onRequest(
    {
      cors: false,
      region: AI_CREDIT_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "GET") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const query = req.query || {};
      const keyId = safeString(query.key_id, 80);
      const signature = safeString(query.signature, 512);
      const rawUrl = req.originalUrl || req.url || "";

      if (!keyId || !signature || !rawUrl.includes("&signature=")) {
        return res.status(400).json({ok: false, reason: "invalid_ssv_query"});
      }

      try {
        let keysMap = await fetchAdMobVerifierKeys();
        if (!keysMap[keyId]) {
          keysMap = await fetchAdMobVerifierKeys({forceRefresh: true});
        }

        const verified = verifyAdMobSsvSignature({
          rawUrl,
          signature,
          keyId,
          keysMap,
        });
        if (!verified) {
          logger.warn("AdMob SSV signature verification failed", {
            keyId,
            transactionId: safeString(query.transaction_id, 80),
          });
          return res.status(403).json({ok: false, reason: "invalid_signature"});
        }

        const outcome = await processAdMobSsvReward(query);
        return res.status(outcome.status || 200).json(outcome);
      } catch (error) {
        logger.error("AdMob SSV callback error", {
          message: error && error.message ? error.message : String(error),
        });
        return res.status(500).json({ok: false, reason: "internal"});
      }
    },
);

/**
 * Overrides Google AdMob verifier keys in memory for unit tests.
 * @param {Object<string, string>} keysMap Map of keyId to PEM public key.
 * @param {number=} fetchedAtMs Cache timestamp.
 */
function setVerifierKeysCacheForTesting(keysMap, fetchedAtMs = Date.now()) {
  cachedVerifierKeys = keysMap || null;
  cachedKeysFetchedAtMs = fetchedAtMs;
}

/**
 * Clears cached AdMob verifier public keys.
 */
function resetVerifierKeysCacheForTesting() {
  cachedVerifierKeys = null;
  cachedKeysFetchedAtMs = 0;
}

module.exports = {
  admobssvcallback,
  ADMOB_VERIFIER_KEYS_URL,
  DEFAULT_REWARDED_CREDITS_PER_AD,
  DEFAULT_REWARDED_DAILY_CAP,
  DEFAULT_REWARDED_MONTHLY_CAP,
  decodeBase64UrlToBuffer,
  extractVerifiableSsvPayload,
  parseVerifierKeysPayload,
  fetchAdMobVerifierKeys,
  verifyAdMobSsvSignature,
  processAdMobSsvReward,
  setVerifierKeysCacheForTesting,
  resetVerifierKeysCacheForTesting,
};
