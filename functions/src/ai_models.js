const {getRemoteConfig} = require("firebase-admin/remote-config");
const {logger, safeString} = require("./config");

const DEFAULT_TASK_MODELS = {
  fast: "gemini-flash-lite-latest",
  balanced: "gemini-flash-latest",
  multimodal: "gemini-flash-latest",
  moderation: "gemini-flash-lite-latest",
};

const DEFAULT_FALLBACK_CHAIN =
  "gemini-3.5-flash-lite,gemini-3.8-flash";

const REMOTE_CONFIG_DEFAULTS = {
  ai_model_fast: DEFAULT_TASK_MODELS.fast,
  ai_model_balanced: DEFAULT_TASK_MODELS.balanced,
  ai_model_multimodal: DEFAULT_TASK_MODELS.multimodal,
  ai_model_moderation: DEFAULT_TASK_MODELS.moderation,
  ai_model_fallback_chain: DEFAULT_FALLBACK_CHAIN,
};

const CACHE_TTL_MS = 5 * 60 * 1000;
const FAILURE_RETRY_COOLDOWN_MS = 60 * 1000;

let cachedTemplateValues = null;
let cachedAtMs = 0;
let lastFailureAtMs = 0;
let remoteConfigFetcherOverride = null;
const demotedModels = new Set();

/**
 * Normalizes a task tier name to one of the supported router keys.
 *
 * @param {string} task Requested task name.
 * @return {string}
 */
function normalizeTask(task) {
  const cleaned = safeString(task, 32).toLowerCase();
  if (Object.prototype.hasOwnProperty.call(DEFAULT_TASK_MODELS, cleaned)) {
    return cleaned;
  }
  return "balanced";
}

/**
 * Reads Remote Config model parameters from firebase-admin with a 5-minute TTL cache.
 *
 * @return {Promise<Object<string, string>>}
 */
async function getRemoteConfigModelValues() {
  const now = Date.now();
  if (cachedTemplateValues && now - cachedAtMs < CACHE_TTL_MS) {
    return cachedTemplateValues;
  }
  if (!remoteConfigFetcherOverride && lastFailureAtMs > 0 && now - lastFailureAtMs < FAILURE_RETRY_COOLDOWN_MS) {
    return {};
  }

  try {
    if (typeof remoteConfigFetcherOverride === "function") {
      const provided = await remoteConfigFetcherOverride();
      cachedTemplateValues = normalizeModelConfigMap(provided || {});
      cachedAtMs = now;
      lastFailureAtMs = 0;
      return cachedTemplateValues;
    }

    const rc = getRemoteConfig();
    const serverTemplate = await rc.getServerTemplate({
      defaultConfig: REMOTE_CONFIG_DEFAULTS,
    });
    const serverConfig = serverTemplate.evaluate();
    const values = {};
    for (const key of Object.keys(REMOTE_CONFIG_DEFAULTS)) {
      const val = safeString(serverConfig.getString(key), 240);
      if (val) {
        values[key] = val;
      }
    }
    cachedTemplateValues = values;
    cachedAtMs = now;
    lastFailureAtMs = 0;
    return values;
  } catch (err) {
    lastFailureAtMs = now;
    logger.warn("Remote Config model lookup unavailable; using defaults", {
      message: err && err.message ? err.message : String(err),
    });
    return {};
  }
}

/**
 * Normalizes a key-value map of Remote Config overrides for testing or caching.
 *
 * @param {Object} raw Raw map.
 * @return {Object<string, string>}
 */
function normalizeModelConfigMap(raw) {
  const out = {};
  for (const key of Object.keys(REMOTE_CONFIG_DEFAULTS)) {
    const val = safeString(raw[key], 240);
    if (val) {
      out[key] = val;
    }
  }
  return out;
}

/**
 * Splits a comma-separated fallback chain into unique model names.
 *
 * @param {string} chainRaw Comma-separated model list.
 * @return {Array<string>}
 */
function parseFallbackChain(chainRaw) {
  if (!chainRaw) return [];
  const parts = String(chainRaw)
      .split(",")
      .map((item) => safeString(item, 80))
      .filter(Boolean);
  const deduped = [];
  const seen = new Set();
  for (const part of parts) {
    if (!seen.has(part)) {
      seen.add(part);
      deduped.push(part);
    }
  }
  return deduped;
}

/**
 * Resolves an ordered candidate list of Gemini models for a task tier.
 *
 * Priority order:
 * 1. options.explicitModel
 * 2. Environment override (`GEMINI_<TASK>_MODEL` or `GEMINI_MODEL`)
 * 3. Remote Config key (`ai_model_<task>`)
 * 4. Task default (`DEFAULT_TASK_MODELS[task]`)
 * 5. Deduped fallback chain (`GEMINI_FALLBACK_CHAIN` / RC `ai_model_fallback_chain`)
 * Sticky unsupported models are moved to the tail.
 *
 * @param {string} task Task tier: fast | balanced | multimodal | moderation.
 * @param {Object=} options Optional overrides.
 * @return {Promise<Array<string>>}
 */
async function resolveModelCandidates(task, options) {
  const normalizedTask = normalizeTask(task);
  const rcValues = await getRemoteConfigModelValues();
  const explicit = safeString(options && options.explicitModel, 80);

  const taskEnvKey = `GEMINI_${normalizedTask.toUpperCase()}_MODEL`;
  const taskEnvOverride = safeString(process.env[taskEnvKey], 80);
  const globalEnvOverride =
    normalizedTask === "moderation" ? "" : safeString(process.env.GEMINI_MODEL, 80);

  const rcTaskKey = `ai_model_${normalizedTask}`;
  const rcModel = safeString(rcValues[rcTaskKey], 80);
  const defaultModel = DEFAULT_TASK_MODELS[normalizedTask];

  const envFallbackChain = safeString(process.env.GEMINI_FALLBACK_CHAIN, 240);
  const rcFallbackChain = safeString(rcValues.ai_model_fallback_chain, 240);
  const chain = parseFallbackChain(
      envFallbackChain || rcFallbackChain || DEFAULT_FALLBACK_CHAIN,
  );

  const rawCandidates = [
    explicit,
    taskEnvOverride,
    globalEnvOverride,
    rcModel,
    defaultModel,
    ...chain,
  ].filter(Boolean);

  const unique = [];
  const seen = new Set();
  for (const name of rawCandidates) {
    if (!seen.has(name)) {
      seen.add(name);
      unique.push(name);
    }
  }

  const healthy = [];
  const demoted = [];
  for (const name of unique) {
    if (demotedModels.has(name)) {
      demoted.push(name);
    } else {
      healthy.push(name);
    }
  }

  return [...healthy, ...demoted];
}

/**
 * Returns whether an SDK or HTTP error indicates an invalid, removed, or unsupported model ID.
 *
 * @param {*} err Error thrown by model execution.
 * @return {boolean}
 */
function isUnsupportedModelError(err) {
  if (!err) return false;
  const status = err.status || err.statusCode || (err.response && err.response.status);
  if (Number(status) === 404) {
    return true;
  }
  const msg = String(err.message || err).toLowerCase();
  return (
    msg.includes("not found for api version") ||
    msg.includes("no longer available") ||
    msg.includes("models/") && msg.includes("not found") ||
    msg.includes("404") ||
    msg.includes("unsupported model") ||
    msg.includes("unknown model") ||
    msg.includes("model is not supported") ||
    msg.includes("deprecated") && msg.includes("model")
  );
}

/**
 * Demotes a model name for the rest of the warm function instance lifetime.
 *
 * @param {string} modelName Model ID to demote.
 */
function markModelUnsupported(modelName) {
  const cleaned = safeString(modelName, 80);
  if (cleaned) {
    demotedModels.add(cleaned);
  }
}

/**
 * Runs a generative AI task across ordered Remote Config candidates with automatic fallback.
 *
 * @param {string} task Task tier: fast | balanced | multimodal | moderation.
 * @param {Function} runner Async callback `(modelName, index) => Promise<T>`.
 * @param {Object=} options Optional model overrides.
 * @return {Promise<{modelName: string, result: *}>}
 */
async function runWithModelFallback(task, runner, options) {
  const candidates = await resolveModelCandidates(task, options);
  let lastError = null;

  for (let i = 0; i < candidates.length; i += 1) {
    const modelName = candidates[i];
    try {
      const result = await runner(modelName, i);
      return {modelName, result};
    } catch (err) {
      lastError = err;
      if (isUnsupportedModelError(err)) {
        markModelUnsupported(modelName);
        logger.warn("Gemini model unsupported or retired; demoting for fallback", {
          task,
          modelName,
          message: err && err.message ? err.message : String(err),
        });
        continue;
      }
      if (err && err.noModelFallback === true) {
        throw err;
      }
      if (options && options.fallbackOnAnyError === false) {
        throw err;
      }
      logger.warn("Gemini model attempt failed; trying next candidate", {
        task,
        modelName,
        attempt: i + 1,
        totalCandidates: candidates.length,
        message: err && err.message ? err.message : String(err),
      });
    }
  }

  throw lastError || new Error(`No Gemini models succeeded for task "${task}".`);
}

/**
 * Overrides the Remote Config fetcher for deterministic unit tests.
 *
 * @param {Function|null} fn Async fetcher returning a key/value map, or null to restore default.
 */
function setRemoteConfigFetcherForTesting(fn) {
  remoteConfigFetcherOverride = typeof fn === "function" ? fn : null;
  cachedTemplateValues = null;
  cachedAtMs = 0;
  lastFailureAtMs = 0;
}

/**
 * Clears cached Remote Config values and sticky demotions for tests.
 */
function resetModelRouterCacheForTesting() {
  cachedTemplateValues = null;
  cachedAtMs = 0;
  lastFailureAtMs = 0;
  remoteConfigFetcherOverride = null;
  demotedModels.clear();
}

module.exports = {
  DEFAULT_TASK_MODELS,
  DEFAULT_FALLBACK_CHAIN,
  REMOTE_CONFIG_DEFAULTS,
  resolveModelCandidates,
  runWithModelFallback,
  isUnsupportedModelError,
  markModelUnsupported,
  setRemoteConfigFetcherForTesting,
  resetModelRouterCacheForTesting,
};
