const {describe, it} = require("node:test");
const assert = require("node:assert/strict");
const {
  findRecipeJsonLd,
  parseStructuredIngredientLine,
  extractTimersFromText,
  parseSchemaOrgRecipe,
  isVideoSocialUrl,
  extractYouTubeVideoId,
  extractYoutubeTranscriptPackageText,
  normalizeStepClips,
} = require("../src/video");
const {cleanRecipeSteps} = require("../src/config");

describe("Schema.org Recipe Parser Unit Tests", () => {
  it("findRecipeJsonLd detects root Recipe @type", () => {
    const list = [
      {"@context": "https://schema.org", "@type": "WebSite"},
      {
        "@context": "https://schema.org",
        "@type": "Recipe",
        "name": "Soto Ayam",
      },
    ];
    const found = findRecipeJsonLd(list);
    assert.ok(found);
    assert.equal(found.name, "Soto Ayam");
  });

  it("findRecipeJsonLd detects nested @graph Recipe", () => {
    const list = [
      {
        "@context": "https://schema.org",
        "@graph": [
          {"@type": "Organization", "name": "Cooking Org"},
          {"@type": "Recipe", "name": "Rendang Sapi"},
        ],
      },
    ];
    const found = findRecipeJsonLd(list);
    assert.ok(found);
    assert.equal(found.name, "Rendang Sapi");
  });

  it("parseStructuredIngredientLine handles gram, gr, and g correctly", () => {
    const parsedGr = parseStructuredIngredientLine("500 gr dada ayam");
    assert.ok(parsedGr);
    assert.equal(parsedGr.quantity, 500);
    assert.equal(parsedGr.unit, "gr");
    assert.equal(parsedGr.name, "dada ayam");
    assert.equal(parsedGr.ingredientId, "dada_ayam");

    const parsedG = parseStructuredIngredientLine("250 g tepung terigu");
    assert.ok(parsedG);
    assert.equal(parsedG.quantity, 250);
    assert.equal(parsedG.unit, "g");
    assert.equal(parsedG.name, "tepung terigu");

    const parsedGram = parseStructuredIngredientLine("100 gram gula");
    assert.ok(parsedGram);
    assert.equal(parsedGram.quantity, 100);
    assert.equal(parsedGram.unit, "gram");
    assert.equal(parsedGram.name, "gula");
  });

  it("parseStructuredIngredientLine handles secukupnya and fractions", () => {
    const secukupnya = parseStructuredIngredientLine("Secukupnya minyak goreng");
    assert.ok(secukupnya);
    assert.equal(secukupnya.quantity, 0.0);
    assert.equal(secukupnya.unit, "secukupnya");
    assert.equal(secukupnya.name, "minyak goreng");

    const fraction = parseStructuredIngredientLine("1/2 sdt garam");
    assert.ok(fraction);
    assert.equal(fraction.quantity, 0.5);
    assert.equal(fraction.unit, "sdt");
    assert.equal(fraction.name, "garam");
  });

  it("extractTimersFromText extracts minutes, hours, and seconds", () => {
    assert.deepEqual(extractTimersFromText("Diamkan selama 30 menit"), [1800]);
    assert.deepEqual(extractTimersFromText("Rebus 2 jam lalu tiriskan"), [7200]);
    assert.deepEqual(extractTimersFromText("Tunggu 45 detik"), [45]);
  });

  it("parseSchemaOrgRecipe builds complete Slera recipe model", () => {
    const mockCookpadRecipe = {
      "@context": "https://schema.org",
      "@type": "Recipe",
      "name": "Ayam Goreng Bawang Putih",
      "image": "https://example.com/ayam.jpg",
      "recipeYield": "4 orang",
      "description": "Ayam goreng renyah bumbu marinasi.",
      "author": {"@type": "Person", "name": "Lina"},
      "recipeIngredient": [
        "500 gr dada ayam",
        "4 siung bawang putih cincang",
        "1 sdt garam",
      ],
      "recipeInstructions": [
        {
          "@type": "HowToStep",
          "text": "Campur semua bumbu dan diamkan 30 menit.",
          "image": ["https://example.com/step1.jpg"],
        },
        {
          "@type": "HowToStep",
          "text": "Goreng hingga matang dan sajikan.",
        },
      ],
      "recipeCuisine": "Indonesia",
    };

    const parsed = parseSchemaOrgRecipe(
        mockCookpadRecipe,
        "https://cookpad.com/id/resep/26638648",
        "Page Title",
    );

    assert.ok(parsed);
    assert.equal(parsed.needsMoreContent, false);
    assert.equal(parsed.title, "Ayam Goreng Bawang Putih");
    assert.equal(parsed.sourceAuthor, "Lina");
    assert.equal(parsed.servings, 4);
    assert.equal(parsed.originalLanguage, "id");
    assert.equal(parsed.ingredients.length, 3);
    assert.equal(parsed.steps.length, 2);
    assert.deepEqual(parsed.steps[0].timers, [1800]);
    assert.deepEqual(parsed.steps[0].imageUrls, ["https://example.com/step1.jpg"]);
  });

  it("isVideoSocialUrl and extractYouTubeVideoId detect social and video platforms", () => {
    assert.equal(
        extractYouTubeVideoId("https://www.youtube.com/shorts/dQw4w9WgXcQ?feature=share"),
        "dQw4w9WgXcQ",
    );
    assert.equal(
        extractYouTubeVideoId("https://youtu.be/dQw4w9WgXcQ?si=abc"),
        "dQw4w9WgXcQ",
    );
    assert.equal(isVideoSocialUrl("https://vt.tiktok.com/ZS12345/"), true);
    assert.equal(isVideoSocialUrl("https://www.instagram.com/reel/C12345/"), true);
    assert.equal(isVideoSocialUrl("https://www.facebook.com/share/r/12345/"), true);
    assert.equal(isVideoSocialUrl("https://x.com/chef/status/12345"), true);
    assert.equal(isVideoSocialUrl("https://cookpad.com/id/resep/123"), false);
  });

  it("extractYoutubeTranscriptPackageText preserves timestamps in ms and seconds", () => {
    const msText = extractYoutubeTranscriptPackageText({
      status: "fulfilled",
      value: [
        {text: "Heat the wok", offset: 12000, duration: 3200},
        {text: "Add beaten eggs", offset: 25400, duration: 2800},
      ],
    });
    assert.equal(msText, "[12s] Heat the wok\n[25s] Add beaten eggs");

    const secText = extractYoutubeTranscriptPackageText({
      status: "fulfilled",
      value: [
        {text: "Add garlic", offset: 8.4, duration: 2.5},
        {text: "Stir fry rice", offset: 19.2, duration: 3.1},
      ],
    });
    assert.equal(secText, "[8s] Add garlic\n[19s] Stir fry rice");
  });

  it("normalizeStepClips and cleanRecipeSteps preserve valid clip bounds", () => {
    const normalized = normalizeStepClips([
      {instruction: "Prep", videoTimestamp: 0},
      {instruction: "Fry", videoTimestamp: 15},
      {instruction: "Simmer", videoTimestamp: 40, videoEndTimestamp: 65},
      {instruction: "Invalid end", videoTimestamp: 80, videoEndTimestamp: 70},
    ]);
    assert.equal(normalized[0].videoTimestamp, 0);
    assert.equal(normalized[0].videoEndTimestamp, 15);
    assert.equal(normalized[1].videoTimestamp, 15);
    assert.equal(normalized[1].videoEndTimestamp, 40);
    assert.equal(normalized[2].videoEndTimestamp, 65);
    assert.equal(normalized[3].videoEndTimestamp, null);

    const cleaned = cleanRecipeSteps(normalized);
    assert.equal(cleaned[0].videoTimestamp, 0);
    assert.equal(cleaned[0].videoEndTimestamp, 15);
    assert.equal(cleaned[2].videoTimestamp, 40);
    assert.equal(cleaned[2].videoEndTimestamp, 65);
    assert.equal(cleaned[3].videoEndTimestamp, null);
  });
});
