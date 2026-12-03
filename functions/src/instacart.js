const {onRequest} = require("firebase-functions/v2/https");
const crypto = require("crypto");
const {
  db,
  FieldValue,
  logger,
  safeString,
  verifyServerAuth,
} = require("./config");

const INSTACART_REGION = "us-central1";
const DEFAULT_INSTACART_IDP_BASE_URL = "https://connect.dev.instacart.tools";
const DEFAULT_PARTNER_LINKBACK_URL = "https://slera.app";
const MAX_ITEMS = 50;
const HOURLY_RATE_LIMIT = 20;
const DAILY_RATE_LIMIT = 60;
const HOUR_MS = 60 * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;
const IDP_TIMEOUT_MS = 10000;

/**
 * Strips ASCII control characters, collapses whitespace, and caps length.
 * @param {*} value Raw input value.
 * @param {number} maxLen Maximum string length.
 * @return {string}
 */
function sanitizeText(value, maxLen = 160) {
  if (value === undefined || value === null) return "";
  const raw = String(value);
  let stripped = "";
  for (let i = 0; i < raw.length; i++) {
    const code = raw.charCodeAt(i);
    stripped += (code < 32 || code === 127) ? " " : raw[i];
  }
  return stripped
      .replace(/\s+/g, " ")
      .trim()
      .substring(0, maxLen);
}

/**
 * Validates that a candidate linkback URL is HTTPS on slera.app (or defaults cleanly).
 * @param {*} rawUrl Candidate partner linkback URL.
 * @return {string}
 */
function resolvePartnerLinkbackUrl(rawUrl) {
  const cleaned = sanitizeText(rawUrl, 500);
  if (!cleaned) return DEFAULT_PARTNER_LINKBACK_URL;
  try {
    const parsed = new URL(cleaned);
    const host = (parsed.hostname || "").toLowerCase();
    if (
      parsed.protocol === "https:" &&
      (host === "slera.web.app" || host === "slera.app" || host.endsWith(".slera.app"))
    ) {
      return parsed.toString();
    }
  } catch (_) {
    // Fall back to canonical root URL.
  }
  return DEFAULT_PARTNER_LINKBACK_URL;
}

/**
 * Validates and normalizes incoming createinstacartrecipelink request payloads.
 * @param {*} body Raw HTTP JSON body.
 * @return {Object} Validation result `{ ok, error?, value? }`.
 */
function validateInstacartPayload(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return {ok: false, error: "invalid_payload"};
  }

  if (!Array.isArray(body.items) || body.items.length === 0) {
    return {ok: false, error: "items_required"};
  }
  if (body.items.length > MAX_ITEMS) {
    return {ok: false, error: "too_many_items"};
  }

  const lineItems = [];
  for (const rawItem of body.items) {
    if (!rawItem || typeof rawItem !== "object" || Array.isArray(rawItem)) {
      return {ok: false, error: "invalid_item"};
    }
    const name = sanitizeText(rawItem.name, 160);
    if (!name) {
      return {ok: false, error: "invalid_item_name"};
    }

    let quantity = 1;
    if (
      rawItem.quantity !== undefined &&
      rawItem.quantity !== null &&
      rawItem.quantity !== ""
    ) {
      const parsedQty = Number(rawItem.quantity);
      if (Number.isFinite(parsedQty) && parsedQty > 0) {
        quantity = Math.min(Math.max(Number(parsedQty.toFixed(3)), 0.01), 1000);
      }
    }

    const unit = sanitizeText(rawItem.unit, 40) || "each";
    lineItems.push({name, quantity, unit});
  }

  const title = sanitizeText(body.title, 160) || "Slera Shopping List";
  const region = sanitizeText(body.region, 16).toUpperCase() || "US";
  const partnerLinkbackUrl = resolvePartnerLinkbackUrl(body.partnerLinkbackUrl);

  return {
    ok: true,
    value: {
      title,
      region,
      partnerLinkbackUrl,
      lineItems,
    },
  };
}

/**
 * Resolves Instacart IDP and Impact.com runtime configuration from env vars
 * (without binding unprovisioned defineSecret params).
 *
 * `INSTACART_IDP_API_KEY` is required for IDP proxy calls; `IMPACT_PARTNER_ID`
 * and `IMPACT_CAMPAIGN_ID` are optional and appended to tracking params when set.
 *
 * @param {Object=} env Environment map override.
 * @return {Object}
 */
function resolveInstacartConfig(env = process.env) {
  const sourceEnv = env || {};
  const apiKey = safeString(sourceEnv.INSTACART_IDP_API_KEY, 500);
  if (!apiKey) {
    return {
      configured: false,
      code: "idp_not_configured",
    };
  }

  const rawBaseUrl =
    safeString(sourceEnv.INSTACART_IDP_BASE_URL, 500) ||
    DEFAULT_INSTACART_IDP_BASE_URL;
  let baseUrl = "";
  try {
    const parsed = new URL(rawBaseUrl);
    if (parsed.protocol !== "https:" || !parsed.hostname) {
      return {
        configured: false,
        code: "idp_not_configured",
      };
    }
    baseUrl = parsed.toString().replace(/\/+$/, "");
  } catch (_) {
    return {
      configured: false,
      code: "idp_not_configured",
    };
  }

  const impactPartnerId = sanitizeText(sourceEnv.IMPACT_PARTNER_ID, 200);
  const impactCampaignId = sanitizeText(sourceEnv.IMPACT_CAMPAIGN_ID, 200);

  return {
    configured: true,
    apiKey,
    baseUrl,
    impactPartnerId,
    impactCampaignId,
  };
}

/**
 * Atomically checks and increments hourly (20/hr) and daily (60/day) rate
 * limits on `instacart_rate_limits/{uid}` via Firestore Admin transaction.
 * @param {Object} params Rate-limit parameters.
 * @return {Promise<Object>}
 */
async function checkAndIncrementInstacartRateLimit({
  dbInstance = db,
  uid,
  nowMs = Date.now(),
  serverTimestamp = () => FieldValue.serverTimestamp(),
}) {
  const rateRef = dbInstance.collection("instacart_rate_limits").doc(uid);

  return dbInstance.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(rateRef);
    const data = snapshot.exists ? snapshot.data() || {} : {};

    const storedHourReset = Number(data.hourResetAtMs);
    const hourWindowExpired =
      !Number.isFinite(storedHourReset) || nowMs >= storedHourReset;
    const hourResetAtMs = hourWindowExpired ?
      nowMs + HOUR_MS :
      storedHourReset;
    const hourCount = hourWindowExpired ?
      0 :
      Math.max(0, Math.trunc(Number(data.hourCount || 0)));

    const storedDayReset = Number(data.dayResetAtMs);
    const dayWindowExpired =
      !Number.isFinite(storedDayReset) || nowMs >= storedDayReset;
    const dayResetAtMs = dayWindowExpired ?
      nowMs + DAY_MS :
      storedDayReset;
    const dayCount = dayWindowExpired ?
      0 :
      Math.max(0, Math.trunc(Number(data.dayCount || 0)));

    if (dayCount >= DAILY_RATE_LIMIT) {
      return {
        allowed: false,
        reason: "daily_rate_limit_exceeded",
        retryAfterSeconds: Math.max(1, Math.ceil((dayResetAtMs - nowMs) / 1000)),
        hourCount,
        dayCount,
      };
    }

    if (hourCount >= HOURLY_RATE_LIMIT) {
      return {
        allowed: false,
        reason: "hourly_rate_limit_exceeded",
        retryAfterSeconds: Math.max(1, Math.ceil((hourResetAtMs - nowMs) / 1000)),
        hourCount,
        dayCount,
      };
    }

    const nextHourCount = hourCount + 1;
    const nextDayCount = dayCount + 1;
    transaction.set(
        rateRef,
        {
          uid,
          hourCount: nextHourCount,
          hourResetAtMs,
          dayCount: nextDayCount,
          dayResetAtMs,
          updatedAt: serverTimestamp(),
        },
        {merge: true},
    );

    return {
      allowed: true,
      hourCount: nextHourCount,
      dayCount: nextDayCount,
      hourResetAtMs,
      dayResetAtMs,
    };
  });
}

/**
 * Validates that the Instacart IDP `products_link_url` is strictly HTTPS and
 * appends Impact.com affiliate & UTM tracking parameters cleanly via URLSearchParams.
 * @param {Object} params URL wiring parameters.
 * @return {string|null} Tracked HTTPS URL or null when invalid.
 */
function buildTrackedInstacartUrl({
  productsLinkUrl,
  uid,
  impactPartnerId = "",
  impactCampaignId = "",
}) {
  if (typeof productsLinkUrl !== "string") return null;
  const trimmed = productsLinkUrl.trim();
  if (!trimmed) return null;

  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch (_) {
    return null;
  }

  if (parsed.protocol !== "https:" || !parsed.hostname) {
    return null;
  }

  const subId1 = crypto
      .createHash("sha256")
      .update(String(uid || ""), "utf8")
      .digest("hex")
      .slice(0, 16);

  parsed.searchParams.set("utm_source", "slera");
  parsed.searchParams.set("utm_medium", "affiliate");
  parsed.searchParams.set("utm_campaign", "idp_recipe");
  parsed.searchParams.set("subId1", subId1);

  if (impactPartnerId) {
    parsed.searchParams.set("irpid", impactPartnerId);
  }
  if (impactCampaignId) {
    parsed.searchParams.set("ircid", impactCampaignId);
  }

  return parsed.toString();
}

/**
 * Sets an HTTP response header safely across Express and mock responses.
 * @param {Object} res Response object.
 * @param {string} name Header name.
 * @param {string} value Header value.
 */
function setResponseHeader(res, name, value) {
  if (typeof res.setHeader === "function") {
    res.setHeader(name, value);
  } else if (typeof res.set === "function") {
    res.set(name, value);
  }
}

/**
 * Core HTTP handler for `createinstacartrecipelink` with injectable
 * dependencies for deterministic offline unit testing.
 * @param {Object} req HTTP request.
 * @param {Object} res HTTP response.
 * @param {Object=} deps Optional dependencies (`db`, `env`, `fetchImpl`, `verifyAuth`, `nowMs`, `serverTimestamp`).
 * @return {Promise<*>}
 */
async function handleCreateInstacartRecipeLink(req, res, deps = {}) {
  const method = String(req.method || "").toUpperCase();
  if (method === "OPTIONS") {
    return res.status(204).send("");
  }
  if (method !== "POST") {
    return res.status(405).json({ok: false, error: "method-not-allowed"});
  }

  const verifyAuth = deps.verifyAuth || verifyServerAuth;
  const decoded = await verifyAuth(req, true);
  if (!decoded || !decoded.uid) {
    const statusCode =
      decoded && (decoded.status === 403 || decoded.errorStatus === 403) ?
        403 :
        401;
    return res.status(statusCode).json({
      ok: false,
      error: statusCode === 403 ? "forbidden" : "unauthenticated",
    });
  }

  const env = deps.env || process.env;
  const config = resolveInstacartConfig(env);
  if (!config.configured) {
    return res.status(503).json({
      ok: false,
      code: "idp_not_configured",
      fallbackMode: "search_url",
    });
  }

  const validated = validateInstacartPayload(req.body);
  if (!validated.ok || !validated.value) {
    return res.status(400).json({
      ok: false,
      error: validated.error || "invalid_payload",
    });
  }

  const dbInstance = deps.db || db;
  const nowMs = Number.isFinite(deps.nowMs) ? deps.nowMs : Date.now();
  const serverTimestamp =
    deps.serverTimestamp || (() => FieldValue.serverTimestamp());

  let rateResult;
  try {
    rateResult = await checkAndIncrementInstacartRateLimit({
      dbInstance,
      uid: decoded.uid,
      nowMs,
      serverTimestamp,
    });
  } catch (rateError) {
    logger.error("Instacart rate limit transaction failed", {
      message: rateError && rateError.message ? rateError.message : String(rateError),
      uid: decoded.uid,
    });
    return res.status(500).json({
      ok: false,
      code: "rate_limit_error",
      fallbackMode: "search_url",
    });
  }

  if (!rateResult.allowed) {
    setResponseHeader(res, "Retry-After", String(rateResult.retryAfterSeconds));
    return res.status(429).json({
      ok: false,
      code: "rate_limit_exceeded",
      error: rateResult.reason,
      retryAfterSeconds: rateResult.retryAfterSeconds,
      fallbackMode: "search_url",
    });
  }

  const fetchImpl = deps.fetchImpl || global.fetch;
  if (typeof fetchImpl !== "function") {
    return res.status(503).json({
      ok: false,
      code: "idp_not_configured",
      fallbackMode: "search_url",
    });
  }

  const {title, partnerLinkbackUrl, lineItems} = validated.value;
  const idpEndpoint = `${config.baseUrl}/idp/v1/products/recipe`;
  const idpBody = {
    title,
    link_type: "recipe",
    partner_linkback_url: partnerLinkbackUrl,
    line_items: lineItems,
  };

  try {
    const controller =
      typeof AbortController === "function" ? new AbortController() : null;
    const timeoutId = controller ?
      setTimeout(() => controller.abort(), IDP_TIMEOUT_MS) :
      null;

    let idpResponse;
    try {
      idpResponse = await fetchImpl(idpEndpoint, {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${config.apiKey}`,
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: JSON.stringify(idpBody),
        ...(controller ? {signal: controller.signal} : {}),
      });
    } finally {
      if (timeoutId) clearTimeout(timeoutId);
    }

    if (!idpResponse || !idpResponse.ok) {
      const upstreamStatus = idpResponse ? idpResponse.status : 0;
      logger.warn("Instacart IDP upstream returned non-OK status", {
        status: upstreamStatus,
        uid: decoded.uid,
      });
      return res.status(502).json({
        ok: false,
        code: "idp_upstream_error",
        fallbackMode: "search_url",
        upstreamStatus,
      });
    }

    const idpData = await idpResponse.json();
    const trackedUrl = buildTrackedInstacartUrl({
      productsLinkUrl: idpData && idpData.products_link_url,
      uid: decoded.uid,
      impactPartnerId: config.impactPartnerId,
      impactCampaignId: config.impactCampaignId,
    });

    if (!trackedUrl) {
      logger.warn("Instacart IDP returned missing or non-HTTPS products_link_url", {
        uid: decoded.uid,
      });
      return res.status(502).json({
        ok: false,
        code: "invalid_idp_response",
        fallbackMode: "search_url",
      });
    }

    return res.status(200).json({
      ok: true,
      url: trackedUrl,
      productsLinkUrl: trackedUrl,
      itemCount: lineItems.length,
    });
  } catch (error) {
    logger.warn("Instacart IDP request failed", {
      message: error && error.message ? error.message : String(error),
      uid: decoded.uid,
    });
    return res.status(502).json({
      ok: false,
      code: "idp_upstream_error",
      fallbackMode: "search_url",
    });
  }
}

const createinstacartrecipelink = onRequest(
    {
      cors: true,
      region: INSTACART_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    (req, res) => handleCreateInstacartRecipeLink(req, res),
);

module.exports = {
  createinstacartrecipelink,
  handleCreateInstacartRecipeLink,
  validateInstacartPayload,
  resolveInstacartConfig,
  resolvePartnerLinkbackUrl,
  checkAndIncrementInstacartRateLimit,
  buildTrackedInstacartUrl,
  sanitizeText,
  DEFAULT_INSTACART_IDP_BASE_URL,
  DEFAULT_PARTNER_LINKBACK_URL,
  MAX_ITEMS,
  HOURLY_RATE_LIMIT,
  DAILY_RATE_LIMIT,
};
