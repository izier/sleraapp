const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {escapeHtml, buildShareCardHtml} = require("../src/social");

describe("Share Card HTML Generator", () => {
  it("escapes XSS payloads in titles, descriptions, and tweaks", () => {
    const escaped = escapeHtml("<script>alert(\"xss\")</script> & 'quote'");
    assert.equal(escaped.includes("<script>"), false);
    assert.equal(escaped.includes("&lt;script&gt;"), true);

    const html = buildShareCardHtml({
      type: "recipe",
      id: "r1",
      title: "Pasta <script>alert(1)</script>",
      description: "Best <b>dish</b> \"ever\"",
      imageUrl: "javascript:alert(1)",
      ingredientsPreview: ["<img src=x onerror=alert(1)> Garlic"],
    });
    assert.equal(html.includes("<script>"), false);
    assert.equal(html.includes("javascript:alert"), false);
    assert.equal(html.includes("<img"), false);
    assert.equal(html.includes("https://slera.app/recipe/r1"), true);
  });

  it("renders rich public recipe card with servings, steps, and ingredient preview", () => {
    const html = buildShareCardHtml({
      type: "recipe",
      id: "rec_123",
      title: "Nasi Goreng Kampung",
      description: "Smoky Indonesian fried rice ready in 15 minutes.",
      imageUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp/o/nasi.jpg",
      authorName: "Slera Kitchen",
      servings: 2,
      stepCount: 4,
      ingredientsPreview: ["2 plate cooked rice", "3 cloves garlic"],
    });
    assert.equal(html.includes("Nasi Goreng Kampung"), true);
    assert.equal(html.includes("2 servings"), true);
    assert.equal(html.includes("4 steps"), true);
    assert.equal(html.includes("2 plate cooked rice"), true);
    assert.equal(html.includes("Open in Slera"), true);
    assert.equal(html.includes("https://slera.app/recipe/rec_123"), true);
  });

  it("renders public Post card with star rating, linked recipe, and tweak note", () => {
    const html = buildShareCardHtml({
      type: "post",
      id: "post_1",
      title: "Tuscan Chicken — Post by Chef Maya",
      description: "Turned out super creamy!",
      imageUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp/o/post.jpg",
      authorName: "Chef Maya",
      rating: 5,
      tweakNote: "Added spinach and chili flakes",
      recipeTitle: "Tuscan Chicken",
      recipeId: "rec_tuscan",
    });
    assert.equal(html.includes("★ 5/5"), true);
    assert.equal(html.includes("Added spinach and chili flakes"), true);
    assert.equal(html.includes("Cooked: Tuscan Chicken"), true);
    assert.equal(html.includes("https://slera.app/recipe/rec_tuscan"), true);
  });

  it("supports standalone post share cards without linked recipe", () => {
    const html = buildShareCardHtml({
      type: "post",
      id: "post_2",
      title: "Anyone have a great smash burger recipe?",
      description: "Looking for crispy lacy edges.",
      authorName: "Chef Maya",
    });
    assert.equal(html.includes("★"), false);
    assert.equal(html.includes("Cooked:"), false);
    assert.equal(html.includes("Anyone have a great smash burger recipe?"), true);
  });
});
