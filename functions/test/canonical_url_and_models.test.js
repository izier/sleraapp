const {describe, it, beforeEach} = require("node:test");
const assert = require("node:assert/strict");

const {canonicalizeRecipeUrl, isTrackingParam} = require("../src/canonical_url");
const {
  resolveModelCandidates,
  runWithModelFallback,
  isUnsupportedModelError,
  setRemoteConfigFetcherForTesting,
  resetModelRouterCacheForTesting,
} = require("../src/ai_models");

describe("canonical_url helper", () => {
  it("normalizes YouTube, TikTok, Instagram, X, and blog variants to identical cache hashes", () => {
    const ytVariants = [
      "https://www.youtube.com/watch?v=dQw4w9WgXcQ&si=share_abc",
      "https://youtu.be/dQw4w9WgXcQ?t=15&si=other",
      "https://m.youtube.com/shorts/dQw4w9WgXcQ?feature=share",
      "https://www.youtube.com/live/dQw4w9WgXcQ?utm_source=ig",
    ];
    const baseYt = canonicalizeRecipeUrl(ytVariants[0]);
    assert.ok(baseYt);
    assert.equal(baseYt.canonicalUrl, "https://www.youtube.com/watch?v=dQw4w9WgXcQ");
    assert.equal(baseYt.canonicalCacheKey, "youtube:dQw4w9WgXcQ");
    assert.match(baseYt.cacheHash, /^[a-f0-9]{64}$/);

    ytVariants.slice(1).forEach((raw) => {
      const normalized = canonicalizeRecipeUrl(raw);
      assert.ok(normalized);
      assert.equal(normalized.cacheHash, baseYt.cacheHash);
      assert.equal(normalized.canonicalUrl, baseYt.canonicalUrl);
    });

    const igA = canonicalizeRecipeUrl("https://www.instagram.com/reels/C888XYZ/?igsh=abc");
    const igB = canonicalizeRecipeUrl("https://instagram.com/reel/C888XYZ/");
    assert.equal(igA.cacheHash, igB.cacheHash);

    const xA = canonicalizeRecipeUrl("https://twitter.com/user_a/status/1900123?s=20");
    const xB = canonicalizeRecipeUrl("https://x.com/i/status/1900123");
    assert.equal(xA.cacheHash, xB.cacheHash);

    const blogA = canonicalizeRecipeUrl("https://Example.com/pasta/?utm_medium=social&fbclid=999");
    const blogB = canonicalizeRecipeUrl("https://www.example.com/pasta");
    assert.equal(blogA.cacheHash, blogB.cacheHash);
    assert.equal(isTrackingParam("utm_source"), true);
    assert.equal(isTrackingParam("v"), false);
  });

  it("returns null for non-HTTP or empty inputs", () => {
    assert.equal(canonicalizeRecipeUrl(""), null);
    assert.equal(canonicalizeRecipeUrl("1 tbsp soy sauce"), null);
    assert.equal(canonicalizeRecipeUrl("javascript:alert(1)"), null);
  });
});

describe("ai_models Remote Config router", () => {
  beforeEach(() => {
    resetModelRouterCacheForTesting();
    delete process.env.GEMINI_FAST_MODEL;
    delete process.env.GEMINI_MODERATION_MODEL;
    delete process.env.GEMINI_MODEL;
    delete process.env.GEMINI_FALLBACK_CHAIN;
  });

  it("resolves rolling latest defaults and Remote Config overrides per task tier", async () => {
    setRemoteConfigFetcherForTesting(async () => ({
      ai_model_balanced: "gemini-2.5-flash",
      ai_model_moderation: "gemini-2.5-flash-lite",
      ai_model_fallback_chain: "gemini-flash-latest,gemini-3.8-flash",
    }));

    const balanced = await resolveModelCandidates("balanced");
    assert.equal(balanced[0], "gemini-2.5-flash");
    assert.ok(balanced.includes("gemini-3.8-flash"));

    const moderation = await resolveModelCandidates("moderation");
    assert.equal(moderation[0], "gemini-2.5-flash-lite");

    process.env.GEMINI_MODERATION_MODEL = "gemini-custom-mod";
    const envMod = await resolveModelCandidates("moderation");
    assert.equal(envMod[0], "gemini-custom-mod");
  });

  it("demotes 404 unsupported models for subsequent calls and falls back automatically", async () => {
    setRemoteConfigFetcherForTesting(async () => ({
      ai_model_fast: "gemini-retired-model",
      ai_model_fallback_chain: "gemini-flash-latest,gemini-3.8-flash",
    }));

    const attempted = [];
    const {modelName, result} = await runWithModelFallback("fast", async (candidate) => {
      attempted.push(candidate);
      if (candidate === "gemini-retired-model") {
        const err = new Error("404 models/gemini-retired-model is not found for API version v1beta");
        err.status = 404;
        throw err;
      }
      return `parsed-by-${candidate}`;
    });

    assert.equal(modelName, "gemini-flash-lite-latest");
    assert.equal(result, "parsed-by-gemini-flash-lite-latest");
    assert.deepEqual(attempted, ["gemini-retired-model", "gemini-flash-lite-latest"]);

    const nextCandidates = await resolveModelCandidates("fast");
    assert.equal(nextCandidates[0], "gemini-flash-lite-latest");
    assert.equal(nextCandidates[nextCandidates.length - 1], "gemini-retired-model");
    assert.equal(isUnsupportedModelError({status: 404}), true);
  });

  it("treats 'no longer available' errors as unsupported model errors and demotes them", async () => {
    setRemoteConfigFetcherForTesting(async () => ({
      ai_model_fast: "gemini-legacy-retired",
      ai_model_fallback_chain: "gemini-flash-latest,gemini-3.8-flash",
    }));

    assert.equal(
        isUnsupportedModelError(new Error("This model is no longer available for new users.")),
        true,
    );

    const attempted = [];
    const {modelName} = await runWithModelFallback("fast", async (candidate) => {
      attempted.push(candidate);
      if (candidate === "gemini-legacy-retired") {
        throw new Error("gemini-legacy-retired is no longer available");
      }
      return "ok";
    });

    assert.equal(modelName, "gemini-flash-lite-latest");
    assert.deepEqual(attempted, ["gemini-legacy-retired", "gemini-flash-lite-latest"]);
  });
});
