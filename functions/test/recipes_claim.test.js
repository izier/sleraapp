const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {
  evaluateRecipeClaim,
  cleanParsedRecipeImport,
  cleanPublicVariationRecipe,
  findMatchingExistingRecipeDoc,
} = require("../src/recipes");

describe("Creator Recipe Claim Validation Tests", () => {
  it("rejects claiming a recipe not authored by external_source", () => {
    const res = evaluateRecipeClaim({
      recipeData: {
        authorId: "other_user_123",
        sourceType: "original",
        sourceAuthor: "chef_budi",
      },
      user: {uid: "attacker_1"},
      userHandles: ["chef_budi"],
      creatorHandle: "chef_budi",
    });

    assert.equal(res.ok, false);
    assert.equal(res.status, 403);
    assert.equal(res.reason, "recipe_not_claimable");
  });

  it("rejects already-verified recipes", () => {
    const res = evaluateRecipeClaim({
      recipeData: {
        authorId: "external_source",
        sourceType: "imported",
        sourceAuthor: "chef_budi",
        isVerifiedCreator: true,
      },
      user: {uid: "user_1"},
      userHandles: ["chef_budi"],
      creatorHandle: "chef_budi",
    });

    assert.equal(res.ok, false);
    assert.equal(res.status, 403);
    assert.equal(res.reason, "recipe_not_claimable");
  });

  it("rejects caller whose profile handles do not match creatorHandle", () => {
    const res = evaluateRecipeClaim({
      recipeData: {
        authorId: "external_source",
        sourceType: "imported",
        sourceAuthor: "chef_budi",
      },
      user: {uid: "attacker_1"},
      userHandles: ["random_user"],
      creatorHandle: "@chef_budi",
    });

    assert.equal(res.ok, false);
    assert.equal(res.status, 403);
    assert.equal(res.reason, "handle_mismatch");
  });

  it("rejects claim when source attribution belongs to a different creator", () => {
    const res = evaluateRecipeClaim({
      recipeData: {
        authorId: "external_source",
        sourceType: "imported",
        sourceAuthor: "chef_sinta",
      },
      user: {uid: "user_1"},
      userHandles: ["chef_budi"],
      creatorHandle: "chef_budi",
    });

    assert.equal(res.ok, false);
    assert.equal(res.status, 403);
    assert.equal(res.reason, "source_attribution_mismatch");
  });

  it("allows verified handle match on unclaimed imported recipe", () => {
    const res = evaluateRecipeClaim({
      recipeData: {
        authorId: "external_source",
        sourceType: "imported",
        sourceAuthor: "@Chef_Budi",
      },
      user: {uid: "uid_budi", name: "Chef Budi"},
      userHandles: ["chef_budi"],
      creatorHandle: "chef_budi",
    });

    assert.equal(res.ok, true);
    assert.equal(res.status, 200);
    assert.equal(res.updateData.authorId, "uid_budi");
    assert.equal(res.updateData.isVerifiedCreator, true);
    assert.equal(res.updateData.claimedFromAuthorId, "external_source");
  });

  it("rejects claiming recipes attributed to reserved platform names like YouTube or TikTok", () => {
    for (const platform of ["YouTube", "TikTok", "Instagram", "Facebook", "web"]) {
      const res = evaluateRecipeClaim({
        recipeData: {
          authorId: "external_source",
          sourceType: "imported",
          sourceAuthor: platform,
        },
        user: {uid: "attacker_1", name: platform},
        userHandles: [platform.toLowerCase()],
        creatorHandle: platform,
      });
      assert.equal(res.ok, false);
      assert.equal(res.status, 403);
      assert.equal(res.reason, "generic_source_not_claimable");
    }
  });

  it("cleanParsedRecipeImport binds authorId and defaults imported visibility to private", () => {
    const cleaned = cleanParsedRecipeImport(
        {
          title: "Garlic Chili Noodles",
          ingredients: [{name: "noodles", quantity: 200, unit: "g"}],
          steps: [{stepNumber: 1, instruction: "Boil noodles cleanly"}],
          sourceUrl: "https://example.com/noodles?utm_source=tiktok",
          visibility: "public",
        },
        {authorId: "uid_importer", visibility: "private"},
    );

    assert.equal(cleaned.error, null);
    assert.ok(cleaned.recipe);
    assert.equal(cleaned.recipe.authorId, "uid_importer");
    assert.equal(cleaned.recipe.visibility, "private");
    assert.equal(cleaned.recipe.sourceUrl, "https://example.com/noodles");
  });

  it("cleanParsedRecipeImport credits external_source, sets public visibility, and derives sourceAuthor for URL imports", () => {
    const cleaned = cleanParsedRecipeImport(
        {
          title: "Garlic Butter Spaghetti",
          ingredients: [{name: "spaghetti", quantity: 200, unit: "g"}],
          steps: [{stepNumber: 1, instruction: "Toss pasta in garlic butter"}],
          sourceUrl: "https://www.youtube.com/watch?v=abc123",
        },
        {
          authorId: "external_source",
          visibility: "public",
          importedBy: "uid_importer",
        },
    );

    assert.equal(cleaned.error, null);
    assert.ok(cleaned.recipe);
    assert.equal(cleaned.recipe.authorId, "external_source");
    assert.equal(cleaned.recipe.importedBy, "uid_importer");
    assert.equal(cleaned.recipe.visibility, "public");
    assert.equal(cleaned.recipe.sourceAuthor, "YouTube");
  });

  it("cleanParsedRecipeImport deduplicates resized and query variants of mainImageUrl from imageUrls", () => {
    const cleaned = cleanParsedRecipeImport(
        {
          title: "Honey Garlic Chicken",
          ingredients: [{name: "chicken breast", quantity: 500, unit: "g"}],
          steps: [{instruction: "Sear chicken in pan."}],
          mainImageUrl:
            "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken.jpg?resize=1200%2C800",
          imageUrls: [
            "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken.jpg",
            "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-500x500.jpg",
            "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Step1.jpg?w=600",
            "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Step1.jpg",
          ],
        },
        {authorId: "uid_importer", visibility: "private"},
    );

    assert.equal(cleaned.error, null);
    assert.deepEqual(cleaned.recipe.imageUrls, [
      "https://www.recipetineats.com/tachyon/2020/02/Honey-Garlic-Chicken-Step1.jpg",
    ]);
  });

  it("cleanPublicVariationRecipe deduplicates canonical image variants against mainImageUrl", () => {
    const cleaned = cleanPublicVariationRecipe(
        {
          title: "Halal Honey Garlic Chicken",
          ingredients: [{name: "chicken", quantity: 500, unit: "g"}],
          steps: [{instruction: "Cook chicken thoroughly."}],
          mainImageUrl: "https://cdn.example.com/dish-main.jpg?w=1080",
          imageUrls: [
            "https://cdn.example.com/dish-main.jpg",
            "https://cdn.example.com/dish-main-300x300.jpg?quality=80",
            "https://cdn.example.com/dish-side.jpg?resize=640,480",
            "https://cdn.example.com/dish-side.jpg",
          ],
        },
        {
          servings: 4,
          originalLanguage: "en",
          mainImageUrl: "https://cdn.example.com/dish-main.jpg",
          imageUrls: [],
        },
        {
          parentRecipeId: "parent_123",
          variationKind: "template",
          goalKey: "halal",
          goal: "Halal",
        },
    );

    assert.equal(cleaned.error, null);
    assert.deepEqual(cleaned.recipe.imageUrls, [
      "https://cdn.example.com/dish-side.jpg",
    ]);
  });

  it("findMatchingExistingRecipeDoc allows multi-recipe compilations sharing sourceUrl to create distinct docs per title", () => {
    const doc1 = {
      id: "doc_level_1",
      data: () => ({title: "Level 1: Classic Buffalo Chicken Wings"}),
    };

    // Second recipe from the same YouTube compilation must NOT collapse onto doc_level_1.
    const matchForLevel2 = findMatchingExistingRecipeDoc(
        [doc1],
        "Level 2: Sweet Chili Glazed Chicken Wings",
        true,
    );
    assert.equal(matchForLevel2, null);

    // Re-importing the exact same recipe title MUST still deduplicate to doc_level_1.
    const matchForLevel1 = findMatchingExistingRecipeDoc(
        [doc1],
        "Level 1: Classic Buffalo Chicken Wings",
        true,
    );
    assert.equal(matchForLevel1 && matchForLevel1.id, "doc_level_1");

    // Single-recipe non-multi import continues to deduplicate by URL when 1 doc exists.
    const singleMatch = findMatchingExistingRecipeDoc(
        [doc1],
        "Slightly Different Title",
        false,
    );
    assert.equal(singleMatch && singleMatch.id, "doc_level_1");
  });

  it("cleanParsedRecipeImport sanitizes and preserves valid nutrition maps", () => {
    const cleaned = cleanParsedRecipeImport(
        {
          title: "Teriyaki Salmon",
          ingredients: [{name: "salmon", quantity: 200, unit: "g"}],
          steps: [{instruction: "Pan sear salmon for 5 minutes."}],
          nutrition: {
            calories: 440,
            protein: 36,
            carbohydrates: 12,
            fat: 26,
            fiber: 1.5,
            sodium: 590,
            nutriScore: "B",
            ecoScore: "unknown",
            basis: "per_serving",
            source: "ai_estimate",
            confidence: "medium",
            extraKey: "ignored",
          },
        },
        {authorId: "uid_importer", visibility: "private"},
    );

    assert.equal(cleaned.error, null);
    assert.ok(cleaned.recipe.nutrition);
    assert.equal(cleaned.recipe.nutrition.calories, 440);
    assert.equal(cleaned.recipe.nutrition.protein, 36);
    assert.equal(cleaned.recipe.nutrition.nutriScore, "b");
    assert.equal(cleaned.recipe.nutrition.ecoScore, undefined);
    assert.equal(cleaned.recipe.nutrition.extraKey, undefined);
    assert.equal(cleaned.recipe.nutrition.basis, "per_serving");
    assert.equal(cleaned.recipe.nutrition.source, "ai_estimate");
    assert.equal(cleaned.recipe.nutrition.confidence, "medium");

    const invalidNutrition = cleanParsedRecipeImport(
        {
          title: "Plain Toast",
          ingredients: [{name: "bread", quantity: 1, unit: "slice"}],
          steps: [{instruction: "Toast bread."}],
          nutrition: {nutriScore: "a"},
        },
        {authorId: "uid_importer", visibility: "private"},
    );
    assert.equal(invalidNutrition.recipe.nutrition, undefined);
  });

  it("cleanPublicVariationRecipe sanitizes and preserves valid nutrition maps", () => {
    const cleaned = cleanPublicVariationRecipe(
        {
          title: "Lower Calorie Chicken Rice",
          ingredients: [{name: "chicken breast", quantity: 180, unit: "g"}],
          steps: [{instruction: "Steam chicken and serve."}],
          nutrition: {
            calories: 320,
            protein: 34,
            carbohydrates: 28,
            fat: 7,
            basis: "per_serving",
            source: "ai_estimate",
            confidence: "high",
          },
        },
        {servings: 2, originalLanguage: "en", imageUrls: []},
        {
          parentRecipeId: "parent_1",
          variationKind: "template",
          goalKey: "lower_calorie",
          goal: "Lower calorie",
        },
    );

    assert.equal(cleaned.error, null);
    assert.ok(cleaned.recipe.nutrition);
    assert.equal(cleaned.recipe.nutrition.calories, 320);
    assert.equal(cleaned.recipe.nutrition.basis, "per_serving");
    assert.equal(cleaned.recipe.nutrition.source, "ai_estimate");
    assert.equal(cleaned.recipe.nutrition.confidence, "high");
  });
});
