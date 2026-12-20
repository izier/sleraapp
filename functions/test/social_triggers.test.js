const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {
  evaluateBiteModeration,
  isTrustedBiteMediaHost,
  parseGeminiModerationVerdict,
  moderateBiteWithGemini,
  runBiteModerationPipeline,
  countUniqueVideoReporters,
} = require("../src/social_triggers");

describe("Bites Video Post Moderation Tests", () => {
  it("recognizes trusted Firebase Storage hosts and rejects arbitrary domains", () => {
    assert.equal(isTrustedBiteMediaHost("firebasestorage.googleapis.com"), true);
    assert.equal(isTrustedBiteMediaHost("sleraapp.firebasestorage.app"), true);
    assert.equal(isTrustedBiteMediaHost("evil-example.com"), false);
  });

  it("flags posts with prohibited text terms", () => {
    const decision = evaluateBiteModeration({
      creatorId: "user_1",
      recipeId: "recipe_1",
      videoUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp/o/video.mp4",
      title: "Great scam deal",
    });
    assert.equal(decision.status, "flagged_moderation");
    assert.equal(decision.flagReason, "automated_text_policy_violation");
  });

  it("flags posts with missing metadata or non-HTTPS URLs", () => {
    const decision = evaluateBiteModeration({
      creatorId: "user_1",
      recipeId: "recipe_1",
      videoUrl: "http://firebasestorage.googleapis.com/video.mp4",
      title: "Soto Ayam",
    });
    assert.equal(decision.status, "flagged_moderation");
    assert.equal(decision.flagReason, "invalid_video_post_metadata");
  });

  it("keeps unverified external HTTPS video URLs in pending_review", () => {
    const decision = evaluateBiteModeration({
      creatorId: "user_1",
      recipeId: "recipe_1",
      videoUrl: "https://random-cdn.example.com/clip.mp4",
      title: "Rendang Tutorial",
    });
    assert.equal(decision.status, "pending_review");
    assert.equal(decision.auditAction, "video_post_queued_manual_review");
    assert.equal(decision.moderationReason, "unverified_external_media_host");
  });

  it("auto-approves valid first-party Firebase Storage videos without policy violations", () => {
    const decision = evaluateBiteModeration({
      creatorId: "user_1",
      recipeId: "recipe_1",
      videoUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp.appspot.com/o/bites%2F1.mp4",
      title: "Quick Nasi Goreng",
    });
    assert.equal(decision.status, "approved");
    assert.equal(decision.auditAction, "video_post_auto_approved");
  });

  it("parses Gemini moderation JSON verdicts accurately", () => {
    const safeVerdict = parseGeminiModerationVerdict(
        "```json\n{\"safe\": true, \"category\": \"none\", \"reason\": \"Cooking tutorial\"}\n```",
    );
    assert.deepEqual(safeVerdict, {
      valid: true,
      safe: true,
      category: "none",
      reason: "Cooking tutorial",
    });

    const invalid = parseGeminiModerationVerdict("not json output");
    assert.deepEqual(invalid, {valid: false});
  });

  it("holds trusted Bites in pending_review when Gemini moderation is unavailable", async () => {
    const decision = await runBiteModerationPipeline({
      data: {
        creatorId: "user_1",
        recipeId: "recipe_1",
        videoUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp.appspot.com/o/bites%2F1.mp4",
        title: "Soto Ayam",
      },
      apiKey: "",
    });
    assert.equal(decision.status, "pending_review");
    assert.equal(decision.auditAction, "video_post_queued_ai_unavailable");
    assert.equal(decision.moderationReason, "ai_moderation_unavailable");
  });

  it("flags trusted Bites as flagged_moderation when Gemini detects unsafe content", async () => {
    const fakeGenAI = {
      getGenerativeModel: () => ({
        generateContent: async () => ({
          response: {
            text: () => JSON.stringify({
              safe: false,
              category: "violence",
              reason: "unsafe imagery",
            }),
          },
        }),
      }),
    };

    const decision = await runBiteModerationPipeline({
      data: {
        creatorId: "user_1",
        recipeId: "recipe_1",
        videoUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp.appspot.com/o/bites%2F1.mp4",
        thumbnailUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp.appspot.com/o/bites%2F1.jpg",
        title: "Test Post",
      },
      moderateWithGemini: (biteData) => moderateBiteWithGemini({
        data: biteData,
        apiKey: "test-key",
        genAI: fakeGenAI,
        httpClient: {
          get: async () => ({
            data: Buffer.from("img-bytes"),
            headers: {"content-type": "image/jpeg"},
          }),
        },
      }),
    });

    assert.equal(decision.status, "flagged_moderation");
    assert.equal(decision.auditAction, "video_post_ai_flagged");
    assert.equal(decision.flagReason, "automated_ai_safety_violation");
    assert.equal(decision.moderationReason, "unsafe imagery");
  });

  it("approves trusted Bites only when both deterministic and Gemini checks pass", async () => {
    const decision = await runBiteModerationPipeline({
      data: {
        creatorId: "user_1",
        recipeId: "recipe_1",
        videoUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp.appspot.com/o/bites%2F1.mp4",
        title: "Nasi Goreng Kampung",
      },
      moderateWithGemini: async () => ({
        available: true,
        safe: true,
        category: "none",
        reason: "Food recipe clip",
      }),
    });

    assert.equal(decision.status, "approved");
    assert.equal(decision.auditAction, "video_post_auto_approved");
  });

  it("deduplicates repeated reports from the same user when counting Bite reporters", () => {
    const duplicateDocs = [
      {id: "r1", data: () => ({reporterUserId: "user_a"})},
      {id: "r2", data: () => ({reporterUserId: "user_a"})},
      {id: "r3", data: () => ({reporterUserId: "user_a"})},
      {id: "r4", data: () => ({reporterUserId: "user_b"})},
    ];
    assert.equal(countUniqueVideoReporters(duplicateDocs), 2);

    const distinctDocs = [
      ...duplicateDocs,
      {id: "r5", data: () => ({reporterUserId: "user_c"})},
    ];
    assert.equal(countUniqueVideoReporters(distinctDocs), 3);
  });
});
