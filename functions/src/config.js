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

const AI_TIERS = {
  free: {
    monthlyCredits: 10,
    dailyGuardrail: 3,
    maxAccounts: 1,
    maxKitchens: 1,
    isPooled: false,
  },
  plus: {
    monthlyCredits: 180,
    dailyGuardrail: 20,
    maxAccounts: 2,
    maxKitchens: 1,
    isPooled: true,
  },
  pro: {
    monthlyCredits: 600,
    dailyGuardrail: 50,
    maxAccounts: 6,
    maxKitchens: 2,
    isPooled: true,
  },
};

const AI_ACTION_COSTS = {
  recipe_text_import: 1,
  recipe_web_import: 1,
  recipe_video_import: 3,
  receipt_ocr: 1,
  recipe_adaptation: 1,
  recipe_translation: 0,
  recipe_price_estimate: 1,
  pantry_meal_suggestion: 1,
};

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

/**
 * @param {string} text Searchable text.
 * @param {number=} maxTokens Token cap.
 * @return {Array<string>}
 */
function recipeTokensForText(text, maxTokens = 80) {
  const normalized = safeString(text, 10000)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, " ")
      .trim();
  if (!normalized) return [];

  const tokens = new Set();
  for (const word of normalized.split(/\s+/)) {
    if (word.length < 2) continue;
    tokens.add(word);

    if (word.length >= 4) {
      const prefixLimit = Math.min(word.length, 12);
      for (let end = 3; end <= prefixLimit; end++) {
        tokens.add(word.substring(0, end));
      }
    }

    if (tokens.size >= maxTokens) break;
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
  const searchableText = [
    data.title,
    data.description,
    data.sourceAuthor,
    data.originRegion,
    data.originalLanguage,
    ...tags,
    ...hardware,
    ...ingredients,
  ].filter(Boolean).join(" ");

  return {
    titleLower: safeString(data.title, 240).toLowerCase(),
    searchTokens: recipeTokensForText(searchableText, 120),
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
 * @param {Object=} userData Private user document data.
 * @return {Object}
 */
function entitlementForUserData(userData = {}) {
  const tier = normalizedSubscriptionTier(
      userData.subscriptionTier || userData.subscriptiontier || userData.tier,
  );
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

/**
 * @param {string} uid User id.
 * @return {Promise<Object>}
 */
async function resolveAiCreditAccount(uid) {
  const userDoc = await db.collection("users").doc(uid).get();
  const userData = userDoc.data() || {};
  const tier = normalizedSubscriptionTier(
      userData.subscriptionTier || userData.subscriptiontier || userData.tier,
  );
  const entitlement = AI_TIERS[tier];

  if (entitlement.isPooled) {
    const householdId = safeString(userData.currentHouseholdId, 128);
    if (householdId) {
      const householdDoc = await db.collection("households").doc(householdId).get();
      const householdData = householdDoc.data() || {};
      const memberIds = Array.isArray(householdData.memberIds) ? householdData.memberIds : [];
      if (householdDoc.exists && memberIds.includes(uid)) {
        return {
          accountId: `household_${householdId}`,
          ownerType: "household",
          ownerId: householdId,
          tier,
          entitlement,
        };
      }
    }
  }

  return {
    accountId: `user_${uid}`,
    ownerType: "user",
    ownerId: uid,
    tier: "free",
    entitlement: AI_TIERS.free,
  };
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
  entitlementForUserData,
  aiCreditPeriodId,
  aiCreditDayId,
  verifyRequestUser,
  verifyServerAuth,
  resolveAiCreditAccount,
  canAccessAiCreditAccount,
  createPendingRewardEvent,
  createNotification,
};
