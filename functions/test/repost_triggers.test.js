const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {resolveRepostTarget} = require("../src/social_triggers");

describe("Repost Target Resolution Tests", () => {
  it("resolves standard recipe reposts to recipes collection", () => {
    assert.deepEqual(
        resolveRepostTarget("recipe_123", {
          targetId: "recipe_123",
          targetType: "recipe",
        }),
        {collectionName: "recipes", docId: "recipe_123"},
    );
  });

  it("normalizes variation IDs onto parent recipe doc", () => {
    assert.deepEqual(
        resolveRepostTarget("recipe_123_var_keto", {
          targetId: "recipe_123_var_keto",
          targetType: "recipe",
        }),
        {collectionName: "recipes", docId: "recipe_123"},
    );
  });

  it("resolves bite reposts to video_posts collection without stripping _var_", () => {
    assert.deepEqual(
        resolveRepostTarget("bite_1_var_clip", {
          targetId: "bite_1_var_clip",
          targetType: "bite",
        }),
        {collectionName: "video_posts", docId: "bite_1_var_clip"},
    );
  });

  it("resolves post reposts to posts collection", () => {
    assert.deepEqual(
        resolveRepostTarget("post_1", {
          targetId: "post_1",
          targetType: "post",
        }),
        {collectionName: "posts", docId: "post_1"},
    );
  });

  it("falls back to repostId when payload targetId is absent", () => {
    assert.deepEqual(
        resolveRepostTarget("recipe_fallback", {targetType: "RECIPE"}),
        {collectionName: "recipes", docId: "recipe_fallback"},
    );
  });

  it("returns null when both targetId and repostId are empty", () => {
    assert.equal(resolveRepostTarget("", {}), null);
    assert.equal(resolveRepostTarget("   ", {targetId: "   "}), null);
  });
});
