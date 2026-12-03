const {initializeApp} = require("firebase-admin/app");
const {
  getFirestore,
  FieldPath,
  FieldValue,
  Timestamp,
} = require("firebase-admin/firestore");
const {getAuth} = require("firebase-admin/auth");
const {getAppCheck} = require("firebase-admin/app-check");
const logger = require("firebase-functions/logger");
const {defineSecret} = require("firebase-functions/params");

initializeApp();
const db = getFirestore();
const auth = getAuth();
const appCheck = getAppCheck();
const geminiApiKey = defineSecret("GEMINI_API_KEY");

const NOTIFICATION_TYPE = {
  SYSTEM: "system",
  SOCIAL: "social",
  CHAT: "chat",
};

const USERNAME_LOOKUP_REGION = "us-central1";
const AI_CREDIT_REGION = "us-central1";
const HOUSEHOLD_REGION = "us-central1";
const RECIPE_IMPORT_REGION = "us-central1";
const VARIATION_REGION = "us-central1";
const SOURCE_IMPORT_AUTHOR_ID = "external_source";
const SLERA_VARIATION_AUTHOR_ID = "slera_ai";

const SUBSCRIPTION_GRACE_MS = 3 * 24 * 60 * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;
const REVERSE_TRIAL_PRODUCT_ID = "slera_reverse_trial_14d";
const REVERSE_TRIAL_PROVIDER = "reverse_trial";
const DEFAULT_REVERSE_TRIAL_DAYS = 14;
const FEATURE_REVERSE_TRIAL_ENABLED =
  String(
      process.env.FEATURE_REVERSE_TRIAL_ENABLED !== undefined ?
        process.env.FEATURE_REVERSE_TRIAL_ENABLED :
        (process.env.feature_reverse_trial_enabled !== undefined ?
          process.env.feature_reverse_trial_enabled :
          "true"),
  ).trim().toLowerCase() !== "false";
const REVERSE_TRIAL_DAYS = clampedIntValue(
    process.env.REVERSE_TRIAL_DAYS !== undefined ?
      process.env.REVERSE_TRIAL_DAYS :
      process.env.reverse_trial_days,
    1,
    90,
    DEFAULT_REVERSE_TRIAL_DAYS,
);

/**
 * Bounded integer parser available before helper declarations.
 * @param {*} value Raw value.
 * @param {number} min Minimum value.
 * @param {number} max Maximum value.
 * @param {number} fallback Default value.
 * @return {number}
 */
function clampedIntValue(value, min, max, fallback) {
  const raw = value === undefined || value === null ? "" : String(value);
  const parsed = Number.parseInt(raw, 10);
  if (!Number.isFinite(parsed)) return fallback;
  return Math.min(Math.max(parsed, min), max);
}

/**
 * Parses a boolean-like config flag with default fallback.
 * @param {*} value Raw flag value.
 * @param {boolean} fallback Default boolean value.
 * @return {boolean}
 */
function parseBooleanFlag(value, fallback) {
  if (typeof value === "boolean") return value;
  if (value === undefined || value === null || value === "") return fallback;
  const normalized = String(value).trim().toLowerCase();
  if (normalized === "true" || normalized === "1" || normalized === "yes") {
    return true;
  }
  if (normalized === "false" || normalized === "0" || normalized === "no") {
    return false;
  }
  return fallback;
}

/**
 * Resolves Reverse Trial toggle and duration from overrides, env, and defaults.
 * @param {Object=} env Environment map.
 * @param {Object=} overrides Optional Remote Config or test overrides.
 * @return {{feature_reverse_trial_enabled: boolean, reverse_trial_days: number}}
 */
function resolveReverseTrialConfig(env = process.env, overrides = {}) {
  const sourceEnv = env || {};
  const sourceOverrides = overrides || {};
  const enabledRaw =
    sourceOverrides.feature_reverse_trial_enabled !== undefined ?
      sourceOverrides.feature_reverse_trial_enabled :
      (sourceEnv.FEATURE_REVERSE_TRIAL_ENABLED !== undefined ?
        sourceEnv.FEATURE_REVERSE_TRIAL_ENABLED :
        sourceEnv.feature_reverse_trial_enabled);
  const daysRaw =
    sourceOverrides.reverse_trial_days !== undefined ?
      sourceOverrides.reverse_trial_days :
      (sourceEnv.REVERSE_TRIAL_DAYS !== undefined ?
        sourceEnv.REVERSE_TRIAL_DAYS :
        sourceEnv.reverse_trial_days);

  return {
    feature_reverse_trial_enabled: parseBooleanFlag(
        enabledRaw,
        FEATURE_REVERSE_TRIAL_ENABLED,
    ),
    reverse_trial_days: clampedIntValue(
        daysRaw,
        1,
        90,
        REVERSE_TRIAL_DAYS,
    ),
  };
}

const AI_TIERS = {
  free: {
    monthlyCredits: 15,
    dailyGuardrail: 5,
    maxAccounts: 1,
    maxKitchens: 1,
    isPooled: false,
  },
  plus: {
    monthlyCredits: 120,
    dailyGuardrail: 25,
    maxAccounts: 2,
    maxKitchens: 1,
    isPooled: true,
  },
  pro: {
    monthlyCredits: 300,
    dailyGuardrail: 50,
    maxAccounts: 6,
    maxKitchens: 2,
    isPooled: true,
  },
};

const AI_ACTION_COSTS = {
  recipe_text_import: 1,
  recipe_web_import: 1,
  recipe_video_import: 2,
  receipt_ocr: 1,
  recipe_adaptation: 1,
  recipe_translation: 0,
  recipe_price_estimate: 1,
  pantry_meal_suggestion: 1,
  cooking_voice_help: 1,
  taste_rescue_ai: 1,
};

const CREDIT_PACK_GRANTS = {
  slera_credits_25: 25,
  slera_credits_75: 75,
};

/**
 * Resolves bonus AI credit grant for a consumable pack SKU.
 * @param {*} productId Store product identifier.
 * @param {Object=} env Environment map override for SKU lookup.
 * @return {number} Credit grant (>0) or 0 when unrecognized.
 */
function resolveCreditPackGrant(productId, env = process.env) {
  const id = safeString(productId, 160);
  if (!id) return 0;

  const pack25Sku = safeString(env.IAP_SLERA_CREDITS_25, 160) || "slera_credits_25";
  const pack75Sku = safeString(env.IAP_SLERA_CREDITS_75, 160) || "slera_credits_75";

  if (id === pack25Sku || id === "slera_credits_25") return 25;
  if (id === pack75Sku || id === "slera_credits_75") return 75;
  return Number(CREDIT_PACK_GRANTS[id] || 0);
}

/**
 * @param {*} value Raw value.
 * @param {number} maxSize Maximum returned string length.
 * @return {string}
 */
function safeString(value, maxSize = 200) {
  return String(value || "").trim().substring(0, maxSize);
}

/**
 * @param {*} value Raw username.
 * @return {string}
 */
function normalizeUsername(value) {
  return safeString(value, 50).toLowerCase();
}

/**
 * @param {string} username Normalized username.
 * @return {boolean}
 */
function validUsername(username) {
  return /^[a-z0-9._]{3,50}$/.test(username);
}

/**
 * @param {*} value Raw value.
 * @return {string}
 */
function normalizedIdPart(value) {
  return safeString(value, 120)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "_")
      .replace(/^_+|_+$/g, "");
}

/**
 * @param {*} value Raw tag/search value.
 * @return {string}
 */
function recipeSlug(value) {
  return safeString(value, 120)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-+|-+$/g, "");
}

const RECIPE_SEARCH_STOPWORDS = new Set([
  "the", "and", "for", "with", "that", "this", "from", "into", "only",
  "very", "your", "you", "are", "was", "were", "make", "made", "takes",
  "without", "then", "than", "some", "more", "most", "all", "can", "will",
  "just", "like", "over", "such", "have", "has", "had", "not", "but",
  "dan", "yang", "dengan", "untuk", "dari", "ini", "itu", "atau", "pada",
  "dalam", "bisa", "saja", "juga", "lagi", "akan", "agar", "karena",
  "secukupnya", "sesuai", "selera",
]);

const CJK_TOKEN_REGEX = /[\u4e00-\u9fff\u3040-\u30ff\uac00-\ud7af]/;

/**
 * Extracts normalized whole-word tokens preserving Unicode letters/numbers.
 * @param {string} text Raw text.
 * @return {Array<string>}
 */
function extractRecipeWords(text) {
  const normalized = safeString(text, 10000).toLowerCase();
  if (!normalized) return [];
  const matches = normalized.match(/[\p{L}\p{N}]+/gu) || [];
  return matches.filter((word) => {
    if (RECIPE_SEARCH_STOPWORDS.has(word)) return false;
    if (CJK_TOKEN_REGEX.test(word)) return word.length > 0;
    return word.length >= 2;
  });
}

/**
 * @param {string} text Searchable text.
 * @param {number=} maxTokens Token cap.
 * @param {string=} prefixText Optional priority text for prefix expansion.
 * @return {Array<string>}
 */
function recipeTokensForText(text, maxTokens = 80, prefixText = null) {
  const primaryWords = extractRecipeWords(text);
  if (primaryWords.length === 0) return [];

  const tokens = new Set();
  for (const word of primaryWords) {
    tokens.add(word);
    if (tokens.size >= maxTokens) break;
  }

  if (tokens.size < maxTokens) {
    const prefixWords = prefixText !== null ?
      extractRecipeWords(prefixText) :
      primaryWords;
    for (const word of prefixWords) {
      if (tokens.size >= maxTokens) break;
      if (word.length < 4 || CJK_TOKEN_REGEX.test(word)) continue;
      const prefixLimit = Math.min(word.length, 8);
      for (let end = 3; end <= prefixLimit; end++) {
        tokens.add(word.substring(0, end));
        if (tokens.size >= maxTokens) break;
      }
    }
  }

  return Array.from(tokens).slice(0, maxTokens);
}

/**
 * @param {Object} data Recipe document data.
 * @return {string}
 */
function normalizedRecipeVisibility(data) {
  if (["public", "private", "draft"].includes(data.visibility)) {
    return data.visibility;
  }
  return data.sourceType === "imported" ? "private" : "public";
}

/**
 * @param {Object} data Recipe document data.
 * @return {Object}
 */
function recipeSearchIndexFields(data) {
  const tags = Array.isArray(data.tags) ? data.tags.map(String) : [];
  const hardware = Array.isArray(data.hardware) ?
    data.hardware.map(String) :
    [];
  const ingredients = Array.isArray(data.ingredients) ?
    data.ingredients.map((ingredient) => safeString(ingredient.name, 160)) :
    [];
  const primaryText = [
    data.title,
    ...ingredients,
    ...tags,
    data.sourceAuthor,
    data.originRegion,
    ...hardware,
  ].filter(Boolean).join(" ");
  const prefixText = [
    data.title,
    ...tags,
    ...ingredients,
  ].filter(Boolean).join(" ");

  return {
    titleLower: safeString(data.title, 240).toLowerCase(),
    searchTokens: recipeTokensForText(primaryText, 100, prefixText),
    tagSlugs: Array.from(new Set(tags.map(recipeSlug))).filter(Boolean)
        .slice(0, 40),
    hardwareSlugs: Array.from(new Set(hardware.map(recipeSlug)))
        .filter(Boolean)
        .slice(0, 40),
    language: safeString(data.originalLanguage || "en", 20).toLowerCase(),
    visibility: normalizedRecipeVisibility(data),
  };
}

/**
 * @param {*} value Raw value.
 * @param {number=} fallback Fallback number.
 * @return {number}
 */
function safeNumber(value, fallback = 0) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

/**
 * @param {*} value Raw value.
 * @param {number} min Minimum value.
 * @param {number} max Maximum value.
 * @param {number=} fallback Fallback integer.
 * @return {number}
 */
function clampedInt(value, min, max, fallback = min) {
  const parsed = Math.trunc(safeNumber(value, fallback));
  return Math.min(Math.max(parsed, min), max);
}

/**
 * @param {*} value Raw URL.
 * @param {number=} maxSize Max URL length.
 * @return {string|null}
 */
function safeHttpUrl(value, maxSize = 1500) {
  const text = safeString(value, maxSize);
  if (!text) return null;
  try {
    const url = new URL(text);
    if (url.protocol === "http:" || url.protocol === "https:") {
      return url.toString();
    }
  } catch (_) {
    return null;
  }
  return null;
}

/**
 * @param {*} value Raw list.
 * @param {number} maxItems Item cap.
 * @param {number} maxSize String cap.
 * @return {Array<string>}
 */
function cleanStringList(value, maxItems, maxSize) {
  if (!Array.isArray(value)) return [];
  const result = [];
  const seen = new Set();
  for (const item of value) {
    const text = safeString(item, maxSize);
    if (!text) continue;
    const key = text.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    result.push(text);
    if (result.length >= maxItems) break;
  }
  return result;
}

/**
 * @param {*} value Raw list.
 * @param {number} maxItems Item cap.
 * @return {Array<string>}
 */
function cleanHttpUrlList(value, maxItems) {
  if (!Array.isArray(value)) return [];
  const result = [];
  const seen = new Set();
  for (const item of value) {
    const url = safeHttpUrl(item);
    if (!url) continue;
    const key = url.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    result.push(url);
    if (result.length >= maxItems) break;
  }
  return result;
}

/**
 * @param {*} value Raw ingredients.
 * @return {Array<Object>}
 */
function cleanRecipeIngredients(value) {
  if (!Array.isArray(value)) return [];
  const result = [];
  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const name = safeString(item.name, 160);
    if (!name) continue;
    const unit = safeString(item.unit, 40);
    const quantity = safeNumber(item.quantity, 0);
    const displayName = safeString(
        item.displayName || `${quantity || ""} ${unit} ${name}`.trim(),
        220,
    );
    result.push({
      id: safeString(item.id, 120) || `ingredient_${result.length}`,
      name,
      displayName: displayName || name,
      quantity,
      unit,
      note: safeString(item.note, 500) || null,
      ingredientId: safeString(item.ingredientId, 160) ||
        normalizedIdPart(name),
    });
    if (result.length >= 120) break;
  }
  return result;
}

/**
 * @param {*} value Raw steps.
 * @return {Array<Object>}
 */
function cleanRecipeSteps(value) {
  if (!Array.isArray(value)) return [];
  const result = [];
  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const instruction = safeString(item.instruction, 2000);
    if (!instruction) continue;
    const rawTimers = Array.isArray(item.timers) ? item.timers : [];
    const timers = rawTimers
        .map((t) => safeNumber(t, null))
        .filter((t) => t !== null && t > 0);
    const videoTimestamp = item.videoTimestamp !== null &&
      item.videoTimestamp !== undefined ?
      clampedInt(item.videoTimestamp, 0, 86400, 0) :
      null;
    const rawEnd = item.videoEndTimestamp !== null &&
      item.videoEndTimestamp !== undefined ?
      clampedInt(item.videoEndTimestamp, 0, 86400, 0) :
      null;
    const videoEndTimestamp =
      rawEnd !== null && rawEnd > (videoTimestamp || 0) ? rawEnd : null;
    result.push({
      instruction,
      timers,
      imageUrls: cleanHttpUrlList(item.imageUrls, 10),
      videoUrls: cleanHttpUrlList(item.videoUrls, 10),
      videoTimestamp,
      videoEndTimestamp,
    });
    if (result.length >= 150) break;
  }
  return result;
}

/**
 * @param {string=} tier Raw tier value.
 * @return {string}
 */
function normalizedSubscriptionTier(tier) {
  const normalized = safeString(tier, 20).toLowerCase();
  return AI_TIERS[normalized] ? normalized : "free";
}

/**
 * Resolves the effective active subscription tier from user data, enforcing
 * server-side expiration and revocation status.
 * @param {Object=} userData Private user document data.
 * @param {number=} nowMs Current epoch timestamp in milliseconds.
 * @return {string} "free" | "plus" | "pro"
 */
function effectiveSubscriptionTier(userData = {}, nowMs = Date.now()) {
  const rawTier = normalizedSubscriptionTier(
      userData.subscriptionTier || userData.subscriptiontier || userData.tier,
  );
  if (rawTier === "free") return "free";

  const status = safeString(userData.subscriptionStatus, 40).toLowerCase();
  if (status === "expired" || status === "revoked") {
    return "free";
  }

  const expiresAt = Number(userData.subscriptionExpiresAtMillis || 0);
  if (status === "trialing") {
    if (!Number.isFinite(expiresAt) || expiresAt <= 0 || nowMs >= expiresAt) {
      return "free";
    }
    return rawTier;
  }

  if (Number.isFinite(expiresAt) && expiresAt > 0) {
    const graceBuffer =
      status === "grace_period" || status === "billing_retry" ?
        SUBSCRIPTION_GRACE_MS :
        0;
    if (expiresAt + graceBuffer <= nowMs) {
      return "free";
    }
  }

  return rawTier;
}

/**
 * @param {Object=} userData Private user document data.
 * @param {number=} nowMs Current epoch timestamp in milliseconds.
 * @return {Object}
 */
function entitlementForUserData(userData = {}, nowMs = Date.now()) {
  const tier = effectiveSubscriptionTier(userData, nowMs);
  return AI_TIERS[tier] || AI_TIERS.free;
}

/**
 * @param {Date} date Current date.
 * @return {string}
 */
function aiCreditPeriodId(date) {
  return date.toISOString().substring(0, 7);
}

/**
 * @param {Date} date Current date.
 * @return {string}
 */
function aiCreditDayId(date) {
  return date.toISOString().substring(0, 10);
}

/**
 * @param {Object} req HTTP request.
 * @return {Promise<Object|null>}
 */
async function verifyRequestUser(req) {
  const header = req.get("authorization") || "";
  const match = header.match(/^Bearer (.+)$/i);
  if (!match) return null;

  try {
    return await getAuth().verifyIdToken(match[1]);
  } catch (error) {
    logger.warn("Failed to verify ID token", {message: error.message});
    return null;
  }
}

/**
 * Verifies both Bearer Auth ID token and optional/required App Check header.
 * @param {Object} req HTTP request.
 * @param {boolean=} requireAppCheck Whether to enforce App Check header validation.
 * @return {Promise<Object|null>} Decoded user token if valid, null otherwise.
 */
async function verifyServerAuth(req, requireAppCheck = false) {
  const user = await verifyRequestUser(req);
  if (!user) {
    logger.warn("Unauthorized request: Missing or invalid Bearer ID token");
    return null;
  }

  if (requireAppCheck && process.env.FUNCTIONS_EMULATOR !== "true") {
    const appCheckToken = req.get("x-firebase-appcheck") || req.get("X-Firebase-AppCheck");
    if (!appCheckToken) {
      logger.warn("Unauthorized request: Missing X-Firebase-AppCheck header");
      return null;
    }
    try {
      await appCheck.verifyToken(appCheckToken);
    } catch (error) {
      logger.warn("Failed to verify App Check token", {message: error.message});
      return null;
    }
  }

  return user;
}

const TIER_RANK = {
  free: 0,
  plus: 1,
  pro: 2,
};

/**
 * Resolves the AI credit account descriptor from already-fetched user, optional
 * household, and optional household-owner snapshots (preserving paid tiers for
 * both solo subscribers and invited members of a Plus/Pro household).
 * @param {string} uid User id.
 * @param {Object=} userData User document data.
 * @param {Object|null=} householdData Optional household document data.
 * @param {number=} nowMs Current epoch timestamp in milliseconds.
 * @param {Object|null=} ownerData Optional household owner user document data.
 * @return {Object}
 */
function buildAiCreditAccountDescriptor(
    uid,
    userData = {},
    householdData = null,
    nowMs = Date.now(),
    ownerData = null,
) {
  const personalTier = effectiveSubscriptionTier(userData, nowMs);
  const householdId = safeString(userData.currentHouseholdId, 128);
  const memberIds = householdData && Array.isArray(householdData.memberIds) ?
    householdData.memberIds :
    [];
  const isMember = Boolean(householdId && householdData && memberIds.includes(uid));

  let effectiveTier = personalTier;
  if (isMember && ownerData) {
    const ownerTier = effectiveSubscriptionTier(ownerData, nowMs);
    if ((TIER_RANK[ownerTier] || 0) > (TIER_RANK[effectiveTier] || 0)) {
      effectiveTier = ownerTier;
    }
  }

  const entitlement = AI_TIERS[effectiveTier] || AI_TIERS.free;

  if (entitlement.isPooled && isMember && !householdId.startsWith("private_")) {
    return {
      accountId: `household_${householdId}`,
      ownerType: "household",
      ownerId: householdId,
      tier: effectiveTier,
      entitlement,
    };
  }

  return {
    accountId: `user_${uid}`,
    ownerType: "user",
    ownerId: uid,
    tier: personalTier,
    entitlement: AI_TIERS[personalTier] || AI_TIERS.free,
  };
}

/**
 * @param {string} uid User id.
 * @param {number=} nowMs Current epoch timestamp in milliseconds.
 * @return {Promise<Object>}
 */
async function resolveAiCreditAccount(uid, nowMs = Date.now()) {
  const userDoc = await db.collection("users").doc(uid).get();
  const userData = userDoc.data() || {};

  let householdData = null;
  let ownerData = null;
  const householdId = safeString(userData.currentHouseholdId, 128);
  if (householdId) {
    const householdDoc = await db.collection("households").doc(householdId).get();
    if (householdDoc.exists) {
      householdData = householdDoc.data() || {};
      const ownerId = safeString(householdData.ownerId, 128);
      if (ownerId && ownerId !== uid) {
        const ownerDoc = await db.collection("users").doc(ownerId).get();
        if (ownerDoc.exists) {
          ownerData = ownerDoc.data() || {};
        }
      }
    }
  }

  return buildAiCreditAccountDescriptor(
      uid,
      userData,
      householdData,
      nowMs,
      ownerData,
  );
}

/**
 * @param {string} uid User id.
 * @param {Object} account Account document data.
 * @return {Promise<boolean>}
 */
async function canAccessAiCreditAccount(uid, account) {
  if (!account) return false;
  if (account.ownerType === "user") return account.ownerId === uid;
  if (account.ownerType !== "household") return false;

  const householdId = safeString(account.ownerId, 128);
  if (!householdId) return false;

  const householdDoc = await db.collection("households").doc(householdId).get();
  const household = householdDoc.data() || {};
  const memberIds = Array.isArray(household.memberIds) ? household.memberIds : [];
  return householdDoc.exists && memberIds.includes(uid);
}

/**
 * @param {Object} params Reward event fields.
 * @return {Promise<void>}
 */
async function createPendingRewardEvent({userId, type, sourceId, points, metadata}) {
  if (!userId) return;
  await db.collection("reward_events").add({
    userId,
    type,
    sourceId,
    points,
    status: "pending_validation",
    metadata: metadata || {},
    createdAt: FieldValue.serverTimestamp(),
  });
}

/**
 * Creates a notification for a user.
 */
async function createNotification({userId, title, body, type, metadata}) {
  if (!userId) return;
  try {
    await db.collection("notifications").add({
      userId,
      title,
      body,
      type: type || NOTIFICATION_TYPE.SYSTEM,
      timestamp: FieldValue.serverTimestamp(),
      isRead: false,
      metadata: metadata || {},
    });
  } catch (error) {
    logger.error("Failed to create notification", {error: error.message, userId});
  }
}

module.exports = {
  db,
  auth,
  FieldPath,
  FieldValue,
  Timestamp,
  logger,
  geminiApiKey,
  NOTIFICATION_TYPE,
  USERNAME_LOOKUP_REGION,
  AI_CREDIT_REGION,
  HOUSEHOLD_REGION,
  RECIPE_IMPORT_REGION,
  VARIATION_REGION,
  SOURCE_IMPORT_AUTHOR_ID,
  SLERA_VARIATION_AUTHOR_ID,
  AI_TIERS,
  AI_ACTION_COSTS,
  CREDIT_PACK_GRANTS,
  SUBSCRIPTION_GRACE_MS,
  DAY_MS,
  FEATURE_REVERSE_TRIAL_ENABLED,
  REVERSE_TRIAL_DAYS,
  REVERSE_TRIAL_PRODUCT_ID,
  REVERSE_TRIAL_PROVIDER,
  feature_reverse_trial_enabled: FEATURE_REVERSE_TRIAL_ENABLED,
  reverse_trial_days: REVERSE_TRIAL_DAYS,
  resolveReverseTrialConfig,
  safeString,
  normalizeUsername,
  validUsername,
  normalizedIdPart,
  recipeSlug,
  recipeTokensForText,
  normalizedRecipeVisibility,
  recipeSearchIndexFields,
  safeNumber,
  clampedInt,
  safeHttpUrl,
  cleanStringList,
  cleanHttpUrlList,
  cleanRecipeIngredients,
  cleanRecipeSteps,
  normalizedSubscriptionTier,
  effectiveSubscriptionTier,
  resolveCreditPackGrant,
  entitlementForUserData,
  aiCreditPeriodId,
  aiCreditDayId,
  verifyRequestUser,
  verifyServerAuth,
  buildAiCreditAccountDescriptor,
  resolveAiCreditAccount,
  canAccessAiCreditAccount,
  createPendingRewardEvent,
  createNotification,
};
