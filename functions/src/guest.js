const {onRequest} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {getRemoteConfig} = require("firebase-admin/remote-config");
const crypto = require("crypto");
const {
  db,
  auth,
  FieldValue,
  Timestamp,
  logger,
  AI_CREDIT_REGION,
  DAY_MS,
  safeString,
  verifyServerAuth,
} = require("./config");

const GUEST_AI_LIMIT = 1;
const GUEST_INACTIVITY_DAYS = (() => {
  const parsed = Number.parseInt(process.env.GUEST_INACTIVITY_DAYS || "", 10);
  return Number.isFinite(parsed) && parsed >= 1 && parsed <= 730 ? parsed : 180;
})();
const GUEST_DEVICE_QUOTA_TTL_DAYS = 180;
const GUEST_RC_CACHE_TTL_MS = 5 * 60 * 1000;

let cachedGuestAiEnabled = null;
let cachedGuestAiEnabledAtMs = 0;

const GUEST_USER_SUBCOLLECTIONS = [
  "saved_recipes",
  "saved_posts",
  "saved_bites",
  "cooking_plans",
  "active_cooking_sessions",
  "recipe_imports",
  "recipe_adaptations",
  "recipe_translations",
  "generated_price_estimates",
  "recipe_cost_sidecars",
  "blocked_users",
];

/**
 * Returns true when the decoded Firebase ID token belongs to an anonymous guest.
 * @param {Object=} decoded Decoded Firebase ID token.
 * @return {boolean}
 */
function isAnonymousGuestToken(decoded) {
  return Boolean(
      decoded &&
      decoded.firebase &&
      decoded.firebase.sign_in_provider === "anonymous",
  );
}

/**
 * Normalizes IPv4 to /24 or IPv6 to /48 prefix for privacy-safe anti-abuse hashing.
 * @param {string=} rawIp Raw IP or X-Forwarded-For value.
 * @return {string}
 */
function extractIpPrefix(rawIp) {
  const first = String(rawIp || "").split(",")[0].trim();
  if (!first) return "unknown";
  const mapped = first.startsWith("::ffff:") ? first.slice(7) : first;
  if (/^\d{1,3}(?:\.\d{1,3}){3}$/.test(mapped)) {
    const parts = mapped.split(".");
    return `${parts[0]}.${parts[1]}.${parts[2]}.0/24`;
  }
  if (mapped.includes(":")) {
    const groups = mapped.split(":").filter(Boolean);
    return `${groups.slice(0, 3).join(":")}::/48`;
  }
  return "unknown";
}

/**
 * Computes a salted SHA-256 ledger key for guest device anti-abuse tracking.
 * @param {string} kind Key namespace ("token" | "fp").
 * @param {string} value Raw identifier value.
 * @param {string=} salt Secret or app-scoped salt.
 * @return {string}
 */
function hashGuestDeviceKey(
    kind,
    value,
    salt = process.env.GUEST_DEVICE_SALT || "slera-guest-ledger-v1",
) {
  const normalized = String(value || "").trim().slice(0, 512);
  const digest = crypto
      .createHash("sha256")
      .update(`${salt}:${kind}:${normalized}`, "utf8")
      .digest("hex")
      .slice(0, 40);
  return `${kind}_${digest}`;
}

/**
 * Builds deduplicated hashed device ledger keys from device token, fingerprint, and IP prefix.
 * @param {Object} params Input headers.
 * @return {Array<string>}
 */
function buildGuestDeviceKeys({deviceToken = "", fingerprint = "", ip = "", salt} = {}) {
  const keys = new Set();
  const token = String(deviceToken || "").trim();
  const fp = String(fingerprint || "").trim();
  const ipPrefix = extractIpPrefix(ip);

  if (token.length >= 12 && token.length <= 200) {
    keys.add(hashGuestDeviceKey("token", token, salt));
  }
  if (fp.length >= 8 && fp.length <= 256) {
    keys.add(hashGuestDeviceKey("fp", `${fp}|${ipPrefix}`, salt));
  }
  return Array.from(keys);
}

/**
 * Reads Remote Config `feature_guest_ai_enabled` kill-switch with 5-minute TTL cache.
 * @param {Object=} deps Optional test overrides.
 * @return {Promise<boolean>}
 */
async function isGuestAiEnabled(deps = {}) {
  const env = deps.env || process.env;
  if (String(env.FEATURE_GUEST_AI_ENABLED || "").trim().toLowerCase() === "false") {
    return false;
  }
  if (deps.override !== undefined) return Boolean(deps.override);
  if (env.FUNCTIONS_EMULATOR === "true" || env.NODE_ENV === "test") {
    return true;
  }
  const now = Date.now();
  if (
    cachedGuestAiEnabled !== null &&
    now - cachedGuestAiEnabledAtMs < GUEST_RC_CACHE_TTL_MS
  ) {
    return cachedGuestAiEnabled;
  }
  try {
    const rc = getRemoteConfig();
    const serverTemplate = await rc.getServerTemplate({
      defaultConfig: {feature_guest_ai_enabled: "true"},
    });
    const enabled = serverTemplate.evaluate().getBoolean("feature_guest_ai_enabled");
    cachedGuestAiEnabled = enabled;
    cachedGuestAiEnabledAtMs = now;
    return enabled;
  } catch (_) {
    return true;
  }
}

/**
 * Converts a Firestore timestamp-like value to epoch millis.
 * @param {*} value Timestamp-like value.
 * @return {number|null}
 */
function toMillis(value) {
  if (!value) return null;
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (value instanceof Date) return value.getTime();
  if (typeof value.toMillis === "function") return value.toMillis();
  if (typeof value.seconds === "number") return value.seconds * 1000;
  return null;
}

/**
 * Atomically enforces guest 1-use AI quota across both `guest_device_quotas`
 * and `users/{uid}` inside Firestore transactions.
 * @param {Object} params Quota enforcement params.
 * @return {Promise<Object>}
 */
async function consumeGuestAiQuota({
  dbInstance = db,
  uid,
  action = "recipe_web_import",
  sourceId = "",
  deviceToken = "",
  fingerprint = "",
  ip = "",
  now = new Date(),
  limit = GUEST_AI_LIMIT,
  ttlDays = GUEST_DEVICE_QUOTA_TTL_DAYS,
  guestAiEnabledOverride,
  salt,
}) {
  const enabled = await isGuestAiEnabled({override: guestAiEnabledOverride});
  if (!enabled) {
    return {
      allowed: false,
      status: 503,
      code: "GUEST_AI_DISABLED",
      reason: "GUEST_AI_DISABLED",
      isGuest: true,
    };
  }

  const cleanUid = safeString(uid, 128);
  if (!cleanUid) {
    return {
      allowed: false,
      status: 401,
      code: "unauthenticated",
      reason: "unauthenticated",
      isGuest: true,
    };
  }

  const nowMs = now.getTime();
  const expiresAtDate = new Date(nowMs + ttlDays * DAY_MS);
  const expiresAt = Timestamp.fromDate(expiresAtDate);
  const deviceKeys = buildGuestDeviceKeys({deviceToken, fingerprint, ip, salt});
  const userRef = dbInstance.collection("users").doc(cleanUid);
  const deviceRefs = deviceKeys.map((k) => dbInstance.collection("guest_device_quotas").doc(k));

  const txResult = await dbInstance.runTransaction(async (transaction) => {
    const snaps = await Promise.all([
      transaction.get(userRef),
      ...deviceRefs.map((ref) => transaction.get(ref)),
    ]);
    const userSnap = snaps[0];
    const deviceSnaps = snaps.slice(1);
    const userData = userSnap.exists ? userSnap.data() || {} : {};
    const used = Math.max(0, Number(userData.guestAiUsed || 0));

    if (used >= limit) {
      return {
        allowed: false,
        status: 403,
        code: "GUEST_AI_LIMIT_REACHED",
        reason: "GUEST_AI_LIMIT_REACHED",
        isGuest: true,
        limit,
        remaining: 0,
      };
    }

    for (let i = 0; i < deviceSnaps.length; i++) {
      const snap = deviceSnaps[i];
      if (!snap.exists) continue;
      const data = snap.data() || {};
      const expMs = toMillis(data.expiresAt);
      const expired = expMs !== null && expMs <= nowMs;
      if (!expired && Number(data.uses || 0) >= limit) {
        return {
          allowed: false,
          status: 403,
          code: "GUEST_AI_LIMIT_REACHED",
          reason: "GUEST_AI_LIMIT_REACHED",
          blockedByDevice: true,
          isGuest: true,
          limit,
          remaining: 0,
        };
      }
    }

    const nextUsed = used + 1;
    const userUpdate = {
      isGuest: true,
      tier: "guest",
      guestAiUsed: nextUsed,
      guestAiLimit: limit,
      lastGuestAiAction: safeString(action, 80),
      lastActiveAt: Timestamp.fromDate(now),
      updatedAt: Timestamp.fromDate(now),
    };
    if (!userSnap.exists) {
      userUpdate.createdAt = Timestamp.fromDate(now);
    }
    transaction.set(userRef, userUpdate, {merge: true});

    for (let i = 0; i < deviceRefs.length; i++) {
      const snap = deviceSnaps[i];
      const data = snap.exists ? snap.data() || {} : {};
      const expMs = toMillis(data.expiresAt);
      const expired = expMs !== null && expMs <= nowMs;
      const nextDeviceUses = expired ? 1 : Number(data.uses || 0) + 1;
      transaction.set(deviceRefs[i], {
        key: deviceKeys[i],
        uses: nextDeviceUses,
        lastUid: cleanUid,
        action: safeString(action, 80),
        sourceId: safeString(sourceId, 240),
        createdAt: expired || !data.createdAt ? Timestamp.fromDate(now) : data.createdAt,
        updatedAt: Timestamp.fromDate(now),
        expiresAt,
      });
    }

    const ledgerRef = userRef.collection("guest_ai_ledger").doc();
    transaction.set(ledgerRef, {
      uid: cleanUid,
      action: safeString(action, 80),
      sourceId: safeString(sourceId, 240),
      deviceKeys,
      status: "spent",
      createdAt: Timestamp.fromDate(now),
    });

    return {
      allowed: true,
      status: 200,
      isGuest: true,
      spentByGuest: true,
      accountId: `guest_${cleanUid}`,
      periodId: "guest",
      ledgerId: ledgerRef.id,
      deviceKeys,
      limit,
      remaining: Math.max(0, limit - nextUsed),
      cost: 1,
    };
  });

  return txResult;
}

/**
 * Refunds a guest 1-use AI slot when the AI call fails without returning a usable result.
 * @param {Object} params Refund parameters.
 * @return {Promise<boolean>}
 */
async function refundGuestAiQuota({
  dbInstance = db,
  uid,
  ledgerId = "",
  deviceKeys = [],
  now = new Date(),
}) {
  const cleanUid = safeString(uid, 128);
  if (!cleanUid) return false;
  const userRef = dbInstance.collection("users").doc(cleanUid);
  const refs = (Array.isArray(deviceKeys) ? deviceKeys : [])
      .filter((k) => typeof k === "string" && k.length > 0)
      .map((k) => dbInstance.collection("guest_device_quotas").doc(k));

  await dbInstance.runTransaction(async (transaction) => {
    const snaps = await Promise.all([
      transaction.get(userRef),
      ...refs.map((ref) => transaction.get(ref)),
    ]);
    const userSnap = snaps[0];
    if (userSnap.exists) {
      const used = Math.max(0, Number((userSnap.data() || {}).guestAiUsed || 0));
      if (used > 0) {
        transaction.update(userRef, {
          guestAiUsed: used - 1,
          updatedAt: Timestamp.fromDate(now),
        });
      }
    }
    for (let i = 0; i < refs.length; i++) {
      const snap = snaps[i + 1];
      if (!snap.exists) continue;
      const data = snap.data() || {};
      if (data.lastUid !== cleanUid) continue;
      transaction.update(refs[i], {
        uses: Math.max(0, Number(data.uses || 0) - 1),
        updatedAt: Timestamp.fromDate(now),
      });
    }
    if (ledgerId) {
      const ledgerRef = userRef.collection("guest_ai_ledger").doc(ledgerId);
      transaction.set(ledgerRef, {
        status: "refunded",
        refundedAt: Timestamp.fromDate(now),
      }, {merge: true});
    }
  });
  return true;
}

/**
 * Deletes a guest user's Firestore data, private household, username reservation, and Auth record.
 * @param {string} uid Guest Firebase UID.
 * @param {Object=} deps Optional test overrides.
 * @return {Promise<void>}
 */
async function deleteGuestAccountCompletely(uid, deps = {}) {
  const dbInstance = deps.dbInstance || db;
  const authInstance = deps.authInstance || auth;
  const userRef = dbInstance.collection("users").doc(uid);
  const userSnap = await userRef.get();
  const userData = userSnap.exists ? userSnap.data() || {} : {};
  const username = safeString(userData.username, 50).toLowerCase();

  if (username) {
    const usernameRef = dbInstance.collection("usernames").doc(username);
    const usernameSnap = await usernameRef.get();
    if (usernameSnap.exists && (usernameSnap.data() || {}).userId === uid) {
      await usernameRef.delete().catch(() => {});
    }
  }

  await dbInstance.recursiveDelete(userRef);
  await dbInstance.recursiveDelete(dbInstance.collection("users_public").doc(uid)).catch(() => {});
  await dbInstance.recursiveDelete(dbInstance.collection("households").doc(`private_${uid}`)).catch(() => {});

  await authInstance.deleteUser(uid).catch((err) => {
    if (!err || err.code !== "auth/user-not-found") {
      logger.warn("Failed to delete guest Auth user", {uid, code: err && err.code});
    }
  });
}

/**
 * Promotes a linked anonymous guest account from `guest` to `free` while preserving uid & data.
 */
const upgradeguestaccount = onRequest(
    {
      cors: true,
      region: AI_CREDIT_REGION,
      concurrency: 40,
      maxInstances: 10,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }
      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }
      if (isAnonymousGuestToken(decoded)) {
        return res.status(400).json({
          code: "link_required",
          error: "Link Google or Email/Password before upgrading your guest account.",
        });
      }

      const now = FieldValue.serverTimestamp();
      const userRef = db.collection("users").doc(decoded.uid);
      const snapshot = await userRef.get();
      const data = snapshot.exists ? snapshot.data() || {} : {};

      const updatePayload = {
        isGuest: false,
        tier: data.tier === "plus" || data.tier === "pro" ? data.tier : "free",
        subscriptionTier:
          data.subscriptionTier === "plus" || data.subscriptionTier === "pro" ?
            data.subscriptionTier :
            "free",
        upgradedAt: data.upgradedAt || now,
        lastActiveAt: now,
        updatedAt: now,
      };
      if (decoded.email) {
        updatePayload.email = decoded.email;
      }
      if (decoded.email_verified !== undefined) {
        updatePayload.emailVerified = Boolean(decoded.email_verified);
      }

      await userRef.set(updatePayload, {merge: true});
      return res.status(200).json({
        ok: true,
        uid: decoded.uid,
        isGuest: false,
        tier: updatePayload.tier,
      });
    },
);

/**
 * Merges an anonymous guest account's Firestore data into an existing permanent account.
 * Requires verified tokens for BOTH the target account (Authorization header)
 * and the guest account (`body.guestIdToken`).
 */
const mergeguestaccount = onRequest(
    {
      cors: true,
      region: AI_CREDIT_REGION,
      concurrency: 20,
      maxInstances: 10,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }
      const targetDecoded = await verifyServerAuth(req, true);
      if (!targetDecoded) {
        return res.status(401).json({error: "unauthenticated"});
      }
      if (isAnonymousGuestToken(targetDecoded)) {
        return res.status(403).json({
          code: "target_account_required",
          error: "Sign in to a permanent account to merge guest data.",
        });
      }

      const guestIdToken = safeString(req.body && req.body.guestIdToken, 8000);
      if (!guestIdToken) {
        return res.status(400).json({code: "invalid_guest_token", error: "Missing guestIdToken."});
      }

      let guestDecoded;
      try {
        guestDecoded = await auth.verifyIdToken(guestIdToken);
      } catch (_) {
        return res.status(401).json({code: "invalid_guest_token", error: "Invalid guestIdToken."});
      }
      if (!isAnonymousGuestToken(guestDecoded)) {
        return res.status(400).json({
          code: "not_a_guest_token",
          error: "Source token must belong to an anonymous guest account.",
        });
      }

      const guestUid = guestDecoded.uid;
      const targetUid = targetDecoded.uid;
      if (guestUid === targetUid) {
        return res.status(200).json({ok: true, merged: {subcollectionDocs: 0, recipes: 0}});
      }

      const srcRef = db.collection("users").doc(guestUid);
      const dstRef = db.collection("users").doc(targetUid);
      let subcollectionDocs = 0;

      for (const name of GUEST_USER_SUBCOLLECTIONS) {
        const snap = await srcRef.collection(name).get();
        if (snap.empty) continue;
        const batch = db.batch();
        let writes = 0;
        for (const doc of snap.docs) {
          const dstDoc = dstRef.collection(name).doc(doc.id);
          const existing = await dstDoc.get();
          if (existing.exists) continue;
          const payload = Object.assign({}, doc.data());
          if ("userId" in payload) payload.userId = targetUid;
          batch.set(dstDoc, payload);
          writes++;
          subcollectionDocs++;
        }
        if (writes > 0) await batch.commit();
      }

      // Copy private household subcollections (pantry_lines, shopping lists, etc.) if present
      const srcHouseholdRef = db.collection("households").doc(`private_${guestUid}`);
      const dstHouseholdRef = db.collection("households").doc(`private_${targetUid}`);
      const subcollections = await srcHouseholdRef.listCollections();
      for (const col of subcollections) {
        const snap = await col.get();
        if (snap.empty) continue;
        const batch = db.batch();
        let writes = 0;
        for (const doc of snap.docs) {
          const dstDoc = dstHouseholdRef.collection(col.id).doc(doc.id);
          const existing = await dstDoc.get();
          if (existing.exists) continue;
          const payload = Object.assign({}, doc.data());
          if (payload.householdId === `private_${guestUid}`) {
            payload.householdId = `private_${targetUid}`;
          }
          batch.set(dstDoc, payload);
          writes++;
          subcollectionDocs++;
        }
        if (writes > 0) await batch.commit();
      }

      // Re-parent authored private/manual recipes belonging to the guest
      const authoredSnap = await db.collection("recipes")
          .where("authorId", "==", guestUid)
          .limit(200)
          .get();
      let recipesMoved = 0;
      if (!authoredSnap.empty) {
        const batch = db.batch();
        for (const doc of authoredSnap.docs) {
          batch.update(doc.ref, {authorId: targetUid});
          recipesMoved++;
        }
        await batch.commit();
      }

      await dstRef.set({
        lastActiveAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});

      await deleteGuestAccountCompletely(guestUid);

      return res.status(200).json({
        ok: true,
        merged: {subcollectionDocs, recipes: recipesMoved},
      });
    },
);

/**
 * Daily scheduled cleanup deleting anonymous guest accounts inactive for
 * GUEST_INACTIVITY_DAYS (default: 180 days / 6 months).
 */
const cleanupinactiveguests = onSchedule(
    {
      schedule: "every 24 hours",
      region: AI_CREDIT_REGION,
      memory: "256MiB",
      timeoutSeconds: 180,
    },
    async () => {
      const cutoff = Timestamp.fromDate(new Date(Date.now() - GUEST_INACTIVITY_DAYS * DAY_MS));
      const snap = await db.collection("users")
          .where("isGuest", "==", true)
          .where("lastActiveAt", "<", cutoff)
          .limit(100)
          .get();

      for (const doc of snap.docs) {
        const data = doc.data() || {};
        if (data.isGuest !== true) continue;
        if (data.tier === "free" || data.tier === "plus" || data.tier === "pro") continue;
        try {
          await deleteGuestAccountCompletely(doc.id);
        } catch (err) {
          logger.warn("Inactive guest cleanup failed", {
            uid: doc.id,
            message: err && err.message,
          });
        }
      }
    },
);

module.exports = {
  GUEST_AI_LIMIT,
  GUEST_INACTIVITY_DAYS,
  GUEST_DEVICE_QUOTA_TTL_DAYS,
  isAnonymousGuestToken,
  extractIpPrefix,
  hashGuestDeviceKey,
  buildGuestDeviceKeys,
  isGuestAiEnabled,
  consumeGuestAiQuota,
  refundGuestAiQuota,
  deleteGuestAccountCompletely,
  upgradeguestaccount,
  mergeguestaccount,
  cleanupinactiveguests,
};
