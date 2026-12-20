const {onRequest} = require("firebase-functions/v2/https");
const crypto = require("crypto");
const {canonicalizeRecipeUrl} = require("./canonical_url");
const {dedupeCanonicalImageUrls} = require("./image_url");
const {
  db,
  FieldPath,
  FieldValue,
  Timestamp,
  logger,
  RECIPE_IMPORT_REGION,
  VARIATION_REGION,
  SOURCE_IMPORT_AUTHOR_ID,
  SLERA_VARIATION_AUTHOR_ID,
  safeString,
  normalizedIdPart,
  recipeSearchIndexFields,
  safeNumber,
  clampedInt,
  safeHttpUrl,
  cleanStringList,
  cleanHttpUrlList,
  cleanRecipeIngredients,
  cleanRecipeSteps,
  verifyServerAuth,
} = require("./config");

/**
 * Normalizes a recipe title for multi-recipe deduplication comparison.
 *
 * @param {*} value Raw recipe title.
 * @return {string}
 */
function normalizedTitleKey(value) {
  return safeString(value, 300)
      .toLowerCase()
      .replace(/[^a-z0-9\p{L}]+/gu, " ")
      .trim();
}

/**
 * Selects an existing recipe document to reuse during import, allowing
 * multi-recipe compilations sharing one sourceUrl to create distinct docs
 * per distinct recipe title while still deduplicating matching titles.
 *
 * @param {Array<Object>} candidateDocs Firestore doc snapshots sharing sourceUrl.
 * @param {string} incomingTitle Incoming recipe title.
 * @param {boolean} isMultiRecipe Whether this import is part of a multi-recipe batch.
 * @return {Object|null}
 */
function findMatchingExistingRecipeDoc(
    candidateDocs,
    incomingTitle,
    isMultiRecipe = false,
) {
  if (!Array.isArray(candidateDocs) || candidateDocs.length === 0) {
    return null;
  }
  const incomingKey = normalizedTitleKey(incomingTitle);
  const titleMatch = candidateDocs.find((doc) => {
    const data = typeof doc.data === "function" ? (doc.data() || {}) : (doc || {});
    const existingKey = normalizedTitleKey(data.title);
    return Boolean(existingKey && incomingKey && existingKey === incomingKey);
  });
  if (titleMatch) {
    return titleMatch;
  }
  if (!isMultiRecipe && candidateDocs.length === 1) {
    return candidateDocs[0];
  }
  return null;
}

/**
 * Derives a human-readable source attribution fallback from a recipe URL.
 * @param {string|null|undefined} sourceUrl Canonical source URL.
 * @return {string|null}
 */
function sourceAuthorFallbackFromUrl(sourceUrl) {
  const clean = safeHttpUrl(sourceUrl);
  if (!clean) return null;
  try {
    const host = new URL(clean).hostname.toLowerCase().replace(/^www\./, "");
    if (!host) return null;
    if (host.includes("youtube.com") || host === "youtu.be") return "YouTube";
    if (host.includes("tiktok.com")) return "TikTok";
    if (host.includes("instagram.com") || host === "instagr.am") {
      return "Instagram";
    }
    if (host.includes("facebook.com") || host === "fb.watch") return "Facebook";
    return host;
  } catch (_) {
    return null;
  }
}

/**
 * Sanitizes a nutrition object to match Firestore `validNutritionMap` rules.
 * @param {*} raw Raw nutrition map.
 * @return {Object|null}
 */
function cleanRecipeNutrition(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;

  const parseBoundedNum = (val, max) => {
    if (val === null || val === undefined || val === "") return null;
    let num = typeof val === "number" ? val : Number.NaN;
    if (!Number.isFinite(num) && typeof val === "string") {
      const m = val.trim().match(/-?\d+(?:\.\d+)?/);
      if (m) num = Number(m[0]);
    }
    if (!Number.isFinite(num)) return null;
    return Math.min(Math.max(num, 0), max);
  };

  const calories = parseBoundedNum(raw.calories, 100000);
  const protein = parseBoundedNum(raw.protein, 10000);
  const carbohydrates = parseBoundedNum(raw.carbohydrates, 10000);
  const fat = parseBoundedNum(raw.fat, 10000);

  if (
    calories === null &&
    protein === null &&
    carbohydrates === null &&
    fat === null
  ) {
    return null;
  }

  const out = {
    calories: calories === null ? 0 : calories,
    protein: protein === null ? 0 : protein,
    carbohydrates: carbohydrates === null ? 0 : carbohydrates,
    fat: fat === null ? 0 : fat,
  };

  const saturatedFat = parseBoundedNum(raw.saturatedFat, 10000);
  if (saturatedFat !== null) out.saturatedFat = saturatedFat;

  const fiber = parseBoundedNum(raw.fiber, 5000);
  if (fiber !== null) out.fiber = fiber;

  const sugar = parseBoundedNum(raw.sugar, 10000);
  if (sugar !== null) out.sugar = sugar;

  const sodium = parseBoundedNum(raw.sodium, 100000);
  if (sodium !== null) out.sodium = sodium;

  const novaNum = Number(raw.novaGroup);
  if (Number.isInteger(novaNum) && novaNum >= 1 && novaNum <= 4) {
    out.novaGroup = novaNum;
  }

  const validGrade = (val) => {
    const s = safeString(val, 20).toLowerCase();
    return ["a", "b", "c", "d", "e"].includes(s) ? s : null;
  };
  const nutriScore = validGrade(raw.nutriScore);
  if (nutriScore) out.nutriScore = nutriScore;
  const ecoScore = validGrade(raw.ecoScore);
  if (ecoScore) out.ecoScore = ecoScore;

  const servingSize = safeString(raw.servingSize, 100);
  if (servingSize) out.servingSize = servingSize;

  const basis = safeString(raw.basis, 32).toLowerCase();
  if (["per_serving", "per_100g", "per_recipe"].includes(basis)) {
    out.basis = basis;
  }

  const source = safeString(raw.source, 32).toLowerCase();
  if (
    [
      "tkpi",
      "usda",
      "kalre_catalog",
      "off",
      "bpom_ocr",
      "ai_estimate",
      "manual",
    ].includes(source)
  ) {
    out.source = source;
  }

  const confidence = safeString(raw.confidence, 16).toLowerCase();
  if (["high", "medium", "low"].includes(confidence)) {
    out.confidence = confidence;
  }

  return out;
}

/**
 * @param {*} raw Raw recipe payload from the client preview.
 * @param {Object=} options Author and visibility defaults.
 * @return {Object}
 */
function cleanParsedRecipeImport(raw, options = {}) {
  const authorId = safeString(options.authorId, 128) || SOURCE_IMPORT_AUTHOR_ID;
  const visibility = options.visibility === "public" ? "public" : "private";
  const importedBy = safeString(options.importedBy, 128);
  const source = raw && typeof raw === "object" ? raw : {};
  const rawSourceUrl = safeHttpUrl(source.sourceUrl) || null;
  const canonicalSource = rawSourceUrl ? canonicalizeRecipeUrl(rawSourceUrl) : null;
  const sourceUrl = (canonicalSource && canonicalSource.canonicalUrl) || rawSourceUrl;

  const ingredients = cleanRecipeIngredients(source.ingredients);
  const steps = cleanRecipeSteps(source.steps);
  if (ingredients.length === 0 || steps.length === 0) {
    return {recipe: null, error: "recipe_content_missing"};
  }

  const title = safeString(source.title, 300);
  if (!title) return {recipe: null, error: "title_missing"};

  const imageUrls = cleanHttpUrlList(source.imageUrls, 30);
  const mainImageUrl = safeHttpUrl(source.mainImageUrl) ||
    (imageUrls.length > 0 ? imageUrls[0] : null);
  const remainingImageUrls = dedupeCanonicalImageUrls(
      imageUrls,
      mainImageUrl ? [mainImageUrl] : [],
  );

  const videoDurationNum = Number(source.videoDurationSeconds);
  const videoDurationSeconds =
    Number.isFinite(videoDurationNum) && videoDurationNum > 0 ?
      Math.min(86400, Math.floor(videoDurationNum)) :
      null;
  const nutrition = cleanRecipeNutrition(source.nutrition);

  const recipe = {
    title,
    description: safeString(source.description, 3000),
    ingredients,
    steps,
    authorId,
    ...(importedBy ? {importedBy} : {}),
    createdAt: FieldValue.serverTimestamp(),
    servings: clampedInt(source.servings, 1, 100, 1),
    sourceType: safeString(options.sourceType, 32) || (sourceUrl ? "imported" : "manual"),
    sourceUrl,
    sourceAuthor:
      safeString(source.sourceAuthor, 300) ||
      sourceAuthorFallbackFromUrl(sourceUrl) ||
      null,
    originalLanguage: safeString(source.originalLanguage, 100) || "en",
    tags: cleanStringList(source.tags, 30, 50).map((tag) => tag.toLowerCase()),
    imageUrls: remainingImageUrls.slice(0, 29),
    videoUrl: safeHttpUrl(source.videoUrl),
    ...(videoDurationSeconds ? {videoDurationSeconds} : {}),
    mainImageUrl,
    thumbnailUrl: safeHttpUrl(source.thumbnailUrl),
    notes: safeString(source.notes, 3000) || null,
    portionSize: safeString(source.portionSize, 100) || null,
    hardware: cleanStringList(source.hardware, 30, 80),
    originRegion: safeString(source.originRegion, 200) || null,
    ...(nutrition ? {nutrition} : {}),
    translations: source.translations && typeof source.translations === "object" ?
      source.translations :
      {},
    variations: {},
    visibility,
  };

  Object.assign(recipe, recipeSearchIndexFields(recipe));
  return {recipe, error: null};
}

/**
 * @param {*} value Raw generated estimates.
 * @param {string} region Region from import request.
 * @param {string} currency Currency from import request.
 * @return {Array<Object>}
 */
function cleanGeneratedNationalEstimates(value, region, currency) {
  if (!Array.isArray(value)) return [];
  const cleanRegion = safeString(region, 80);
  const cleanCurrency = safeString(currency, 10).toUpperCase();
  if (!cleanRegion || !cleanCurrency) return [];

  const result = [];
  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const ingredient = safeString(item.ingredient, 160);
    const ingredientId = safeString(item.ingredientId, 160) ||
      normalizedIdPart(ingredient);
    const estimatedPrice = safeNumber(item.estimatedPrice || item.price, 0);
    if (!ingredient || !ingredientId || estimatedPrice <= 0) continue;

    const estimateRegion = safeString(item.region || cleanRegion, 80);
    const estimateCurrency = safeString(
        item.currency || cleanCurrency,
        10,
    ).toUpperCase();
    if (estimateRegion !== cleanRegion || estimateCurrency !== cleanCurrency) {
      continue;
    }

    const minPrice = safeNumber(item.minPrice, estimatedPrice);
    const maxPrice = safeNumber(item.maxPrice, estimatedPrice);
    result.push({
      id: safeString(item.id, 400) ||
        [
          ingredientId,
          normalizedIdPart(cleanRegion),
          normalizedIdPart(cleanCurrency),
          normalizedIdPart(item.quantity || 1),
          normalizedIdPart(item.unit || "pcs"),
        ].filter(Boolean).join("_"),
      ingredientId,
      ingredient,
      region: cleanRegion,
      currency: cleanCurrency,
      quantity: Math.max(safeNumber(item.quantity, 1), 0.000001),
      unit: safeString(item.unit, 80) || "pcs",
      estimatedPrice,
      minPrice: Math.min(minPrice, estimatedPrice),
      maxPrice: Math.max(maxPrice, estimatedPrice),
      confidence: Math.min(Math.max(safeNumber(item.confidence, 0.45), 0), 1),
    });
    if (result.length >= 120) break;
  }
  return result;
}

/**
 * @param {*} value Raw generated estimates.
 * @param {string} fallbackRegion Fallback region from import request.
 * @param {string} fallbackCurrency Fallback currency from import request.
 * @return {Array<Object>}
 */
function cleanGeneratedNationalEstimatesForImport(
    value,
    fallbackRegion,
    fallbackCurrency,
) {
  if (!Array.isArray(value)) return [];
  const result = [];
  const cleanFallbackRegion = safeString(fallbackRegion, 80);
  const cleanFallbackCurrency = safeString(
      fallbackCurrency,
      10,
  ).toUpperCase();

  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const region = safeString(item.region || cleanFallbackRegion, 80);
    const currency = safeString(
        item.currency || cleanFallbackCurrency,
        10,
    ).toUpperCase();
    if (!region || !currency) continue;
    const cleaned = cleanGeneratedNationalEstimates([item], region, currency);
    if (cleaned.length === 0) continue;
    result.push(cleaned[0]);
    if (result.length >= 240) break;
  }

  return result;
}

/**
 * @param {Array<Object>} estimates Generated estimates.
 * @return {Array<{region: string, currency: string, estimates: Array<Object>}>}
 */
function generatedEstimateGroups(estimates) {
  const groups = new Map();
  for (const estimate of estimates) {
    const region = safeString(estimate.region, 80);
    const currency = safeString(estimate.currency, 10).toUpperCase();
    if (!region || !currency) continue;
    const key = `${region}\u0000${currency}`;
    if (!groups.has(key)) {
      groups.set(key, {region, currency, estimates: []});
    }
    groups.get(key).estimates.push(estimate);
  }
  return Array.from(groups.values());
}

/**
 * @param {Object} recipe Cleaned recipe.
 * @return {string}
 */
function recipeIngredientRevision(recipe) {
  const payload = Array.isArray(recipe.ingredients) ?
    recipe.ingredients.map((ingredient) => ({
      id: safeString(ingredient.id, 120),
      ingredientId: safeString(ingredient.ingredientId, 160) || null,
      name: safeString(ingredient.name, 160).toLowerCase(),
      quantity: safeNumber(ingredient.quantity, 0),
      unit: safeString(ingredient.unit, 40).toLowerCase(),
    })) :
    [];
  return crypto
      .createHash("sha256")
      .update(JSON.stringify(payload))
      .digest("hex");
}

/**
 * @param {string} recipeId Recipe id.
 * @param {string} region Region.
 * @param {string} currency Currency.
 * @param {number} servings Servings.
 * @param {string} ingredientRevision Revision hash.
 * @return {string}
 */
function recipeCostSidecarId(
    recipeId,
    region,
    currency,
    servings,
    ingredientRevision,
) {
  return [
    normalizedIdPart(recipeId),
    normalizedIdPart(region),
    normalizedIdPart(currency),
    String(servings),
    ingredientRevision,
  ].filter(Boolean).join("_");
}

/**
 * @param {Object} ingredient Recipe ingredient.
 * @param {Map<string, Object>} estimateMap Estimates by identity.
 * @return {Object|null}
 */
function matchedGeneratedEstimate(ingredient, estimateMap) {
  const ingredientId = safeString(ingredient.ingredientId, 160).toLowerCase();
  if (ingredientId && estimateMap.has(ingredientId)) {
    return estimateMap.get(ingredientId);
  }
  const name = normalizedIdPart(ingredient.name);
  if (name && estimateMap.has(name)) return estimateMap.get(name);

  for (const [key, estimate] of estimateMap.entries()) {
    if (!name || !key) continue;
    if (name === key || name.includes(key) || key.includes(name)) {
      return estimate;
    }
  }
  return null;
}

/**
 * @param {Object} params Build params.
 * @return {Object|null}
 */
function buildGeneratedRecipeCostSidecar(params) {
  const recipe = params.recipe;
  const recipeId = safeString(params.recipeId, 160);
  const region = safeString(params.region, 80);
  const currency = safeString(params.currency, 10).toUpperCase();
  const estimates = params.estimates || [];
  if (!recipeId || !region || !currency || estimates.length === 0) return null;

  const estimateMap = new Map();
  for (const estimate of estimates) {
    estimateMap.set(safeString(estimate.id, 400).toLowerCase(), estimate);
    estimateMap.set(safeString(estimate.ingredientId, 160).toLowerCase(),
        estimate);
    estimateMap.set(normalizedIdPart(estimate.ingredient), estimate);
  }

  const ingredientCosts = [];
  for (const ingredient of recipe.ingredients || []) {
    const estimate = matchedGeneratedEstimate(ingredient, estimateMap);
    if (!estimate) continue;
    ingredientCosts.push({
      ingredientRowId: safeString(ingredient.id, 120),
      ingredientId: safeString(estimate.ingredientId, 160),
      ingredient: safeString(ingredient.name, 160),
      quantity: Math.max(safeNumber(ingredient.quantity, 1), 0.000001),
      unit: safeString(ingredient.unit, 80) || "pcs",
      estimatedPrice: estimate.estimatedPrice,
      minPrice: estimate.minPrice,
      maxPrice: estimate.maxPrice,
      currency: estimate.currency,
      source: "generated_national",
      confidence: estimate.confidence,
      sourceId: estimate.id,
    });
    if (ingredientCosts.length >= 120) break;
  }
  if (ingredientCosts.length === 0) return null;

  const totalCost = ingredientCosts.reduce(
      (total, item) => total + item.estimatedPrice,
      0,
  );
  const totalMin = ingredientCosts.reduce(
      (total, item) => total + item.minPrice,
      0,
  );
  const totalMax = ingredientCosts.reduce(
      (total, item) => total + item.maxPrice,
      0,
  );
  const servings = Math.max(clampedInt(recipe.servings, 1, 1000, 1), 1);
  const ingredientRevision = recipeIngredientRevision(recipe);
  const id = recipeCostSidecarId(
      recipeId,
      region,
      currency,
      servings,
      ingredientRevision,
  );
  const now = new Date();
  const expires = new Date(now.getTime() + 14 * 24 * 60 * 60 * 1000);

  return {
    id,
    userId: "parser_import",
    recipeId,
    region,
    currency,
    servings,
    ingredientRevision,
    totalCost,
    totalMin,
    totalMax,
    pricePerServing: totalCost / servings,
    priceCount: ingredientCosts.length,
    sources: ["generated_national"],
    ingredientCosts,
    generatedAt: Timestamp.fromDate(now),
    updatedAt: Timestamp.fromDate(now),
    expiresAt: Timestamp.fromDate(expires),
    sourceJobId: safeString(params.sourceJobId, 160) || null,
    sourceUrl: safeHttpUrl(recipe.sourceUrl),
    schemaVersion: 1,
  };
}

/**
 * @param {Object} params Persist params.
 * @return {Promise<void>}
 */
async function writeGeneratedRecipeCostSidecar(params) {
  const sidecar = buildGeneratedRecipeCostSidecar(params);
  if (!sidecar) return;
  await db
      .collection("recipe_generated_price_sidecars")
      .doc(sidecar.id)
      .set(sidecar, {merge: true});
}

/**
 * @param {Object} params Persist params with multi-region estimates.
 * @return {Promise<void>}
 */
async function writeGeneratedRecipeCostSidecars(params) {
  const groups = generatedEstimateGroups(params.estimates || []);
  await Promise.all(
      groups.map((group) =>
        writeGeneratedRecipeCostSidecar({
          ...params,
          region: group.region,
          currency: group.currency,
          estimates: group.estimates,
        }),
      ),
  );
}

const RELATIONSHIP_GRADES = new Set([
  "template_variation",
  "custom_variation",
  "major_adaptation",
  "new_recipe_candidate",
]);

/**
 * @param {*} value Raw relationship grade.
 * @param {string} variationKind Sanitized requested variation kind.
 * @return {string}
 */
function normalizedRelationshipGrade(value, variationKind) {
  const normalized = safeString(value, 80)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "_")
      .replace(/^_+|_+$/g, "");
  if (RELATIONSHIP_GRADES.has(normalized)) return normalized;
  return variationKind === "template" ?
    "template_variation" :
    "custom_variation";
}

/**
 * @param {string} grade Normalized relationship grade.
 * @return {string}
 */
function defaultRelationshipReason(grade) {
  if (grade === "new_recipe_candidate") {
    return "The generated result is better treated as an inspired recipe.";
  }
  if (grade === "major_adaptation") {
    return "The generated result changes a major part of the recipe.";
  }
  return "The generated result remains connected to the parent recipe.";
}

/**
 * @param {*} raw Raw variation payload from the client AI preview.
 * @param {Object} parent Parent public recipe document data.
 * @param {Object} meta Sanitized variation metadata.
 * @return {Object}
 */
function cleanPublicVariationRecipe(raw, parent, meta) {
  const source = raw && typeof raw === "object" ? raw : {};
  const relationshipGrade = normalizedRelationshipGrade(
      source.relationshipGrade,
      meta.variationKind,
  );
  const relationshipReason = safeString(source.relationshipReason, 500) ||
    defaultRelationshipReason(relationshipGrade);
  const inspiredRecipe = relationshipGrade === "new_recipe_candidate";

  const ingredients = cleanRecipeIngredients(source.ingredients);
  const steps = cleanRecipeSteps(source.steps);
  if (ingredients.length === 0 || steps.length === 0) {
    return {recipe: null, error: "recipe_content_missing"};
  }

  const title = safeString(source.title, 300);
  if (!title) return {recipe: null, error: "title_missing"};

  const sourceImageUrls = cleanHttpUrlList(source.imageUrls, 30);
  const parentImageUrls = cleanHttpUrlList(parent.imageUrls, 30);
  const imageUrls = sourceImageUrls.length > 0 ? sourceImageUrls : parentImageUrls;
  const mainImageUrl = safeHttpUrl(source.mainImageUrl) ||
    safeHttpUrl(parent.mainImageUrl) ||
    (imageUrls.length > 0 ? imageUrls[0] : null);
  const remainingImageUrls = dedupeCanonicalImageUrls(
      imageUrls,
      mainImageUrl ? [mainImageUrl] : [],
  );
  const nutrition = cleanRecipeNutrition(source.nutrition);

  const recipe = {
    title,
    description: safeString(source.description, 3000) ||
      safeString(parent.description, 3000),
    ingredients,
    steps,
    authorId: SLERA_VARIATION_AUTHOR_ID,
    createdAt: FieldValue.serverTimestamp(),
    servings: clampedInt(source.servings, 1, 100, parent.servings || 1),
    sourceType: inspiredRecipe ? "manual" : "variation",
    sourceUrl: safeHttpUrl(source.sourceUrl) || safeHttpUrl(parent.sourceUrl),
    sourceAuthor: "SLERA",
    originalLanguage: safeString(
        source.originalLanguage || parent.originalLanguage || "en",
        100,
    ),
    tags: cleanStringList(source.tags, 30, 50).map((tag) => tag.toLowerCase()),
    imageUrls: remainingImageUrls.slice(0, 29),
    videoUrl: safeHttpUrl(source.videoUrl) || safeHttpUrl(parent.videoUrl),
    mainImageUrl,
    thumbnailUrl: safeHttpUrl(source.thumbnailUrl) ||
      safeHttpUrl(parent.thumbnailUrl),
    notes: safeString(source.notes, 3000) || null,
    portionSize: safeString(source.portionSize, 100) ||
      safeString(parent.portionSize, 100) ||
      null,
    hardware: cleanStringList(source.hardware, 30, 80),
    originRegion: safeString(source.originRegion || parent.originRegion, 200) ||
      null,
    ...(nutrition ? {nutrition} : {}),
    translations: {},
    variations: {},
    visibility: "public",
    parentRecipeId: inspiredRecipe ? null : meta.parentRecipeId,
    variationKind: inspiredRecipe ? null : meta.variationKind,
    goalKey: inspiredRecipe ? null : meta.goalKey,
    generatedGoalSummary: meta.goal,
    relationshipGrade,
    relationshipReason,
    inspiredByRecipeId: inspiredRecipe ? meta.parentRecipeId : null,
    inspiredByVariationRequest: inspiredRecipe ? meta.goal : null,
  };

  Object.assign(recipe, recipeSearchIndexFields(recipe));
  return {recipe, error: null};
}

/**
 * @param {string} parentRecipeId Parent recipe id.
 * @param {string} goalKey Sanitized goal key.
 * @return {string}
 */
function templateVariationDocId(parentRecipeId, goalKey) {
  return `${normalizedIdPart(parentRecipeId)}_var_${normalizedIdPart(goalKey)}`;
}

const importparsedrecipe = onRequest(
    {
      cors: true,
      region: RECIPE_IMPORT_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const body = req.body || {};
      const payload = body.recipe || body;
      const hasPublicSourceUrl = Boolean(safeHttpUrl(payload && payload.sourceUrl));
      const cleaned = cleanParsedRecipeImport(payload, hasPublicSourceUrl ? {
        authorId: SOURCE_IMPORT_AUTHOR_ID,
        visibility: "public",
        importedBy: decoded.uid,
        sourceType: "imported",
      } : {
        authorId: decoded.uid,
        visibility: "private",
        sourceType: "manual",
      });
      if (cleaned.error || !cleaned.recipe) {
        return res.status(400).json({error: cleaned.error || "invalid_recipe"});
      }
      const priceRegion = safeString(body.priceRegion, 80);
      const priceCurrency = safeString(body.priceCurrency, 10).toUpperCase();
      const sourceJobId = safeString(body.sourceJobId, 160);
      const multiRecipeCount = Number(body.multiRecipeCount);
      const isMultiRecipe =
        body.isMultiRecipe === true ||
        (Number.isFinite(multiRecipeCount) && multiRecipeCount > 1);
      const generatedEstimates = cleanGeneratedNationalEstimatesForImport(
          body.nationalPriceEstimates,
          priceRegion,
          priceCurrency,
      );

      const rawInputSourceUrl = safeHttpUrl(payload && payload.sourceUrl);

      try {
        let matchedExistingDoc = null;
        const sourceUrlCandidates = [];
        const seenUrls = new Set();
        [cleaned.recipe.sourceUrl, rawInputSourceUrl].forEach((candidate) => {
          const clean = safeHttpUrl(candidate);
          if (clean && !seenUrls.has(clean)) {
            seenUrls.add(clean);
            sourceUrlCandidates.push(clean);
          }
        });
        for (const candidateUrl of sourceUrlCandidates) {
          const ownSnap = await db
              .collection("recipes")
              .where("authorId", "==", decoded.uid)
              .where("sourceUrl", "==", candidateUrl)
              .limit(25)
              .get();
          const publicSnap = await db
              .collection("recipes")
              .where("sourceUrl", "==", candidateUrl)
              .where("visibility", "==", "public")
              .limit(25)
              .get();

          const candidateDocs = [...ownSnap.docs, ...publicSnap.docs];
          const match = findMatchingExistingRecipeDoc(
              candidateDocs,
              cleaned.recipe.title,
              isMultiRecipe,
          );
          if (match) {
            matchedExistingDoc = match;
            break;
          }
        }
        if (matchedExistingDoc) {
          await writeGeneratedRecipeCostSidecars({
            recipeId: matchedExistingDoc.id,
            recipe: matchedExistingDoc.data() || cleaned.recipe,
            estimates: generatedEstimates,
            sourceJobId,
          });
          return res.status(200).json({recipeId: matchedExistingDoc.id});
        }

        const doc = db.collection("recipes").doc();
        await doc.set({
          id: doc.id,
          ...cleaned.recipe,
        });
        await writeGeneratedRecipeCostSidecars({
          recipeId: doc.id,
          recipe: {id: doc.id, ...cleaned.recipe},
          estimates: generatedEstimates,
          sourceJobId,
        });

        return res.status(200).json({recipeId: doc.id});
      } catch (error) {
        logger.error("Parsed recipe import failed", {
          message: error.message,
          userId: decoded.uid,
          sourceUrl: cleaned.recipe.sourceUrl,
        });
        return res.status(500).json({error: "internal"});
      }
    },
);

const publishpublicvariation = onRequest(
    {
      cors: true,
      region: VARIATION_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const body = req.body || {};
      const parentRecipeId = safeString(body.parentRecipeId, 160);
      const requestedKind = safeString(body.variationKind, 40).toLowerCase();
      const variationKind = requestedKind === "template" ?
        "template" :
        "custom";
      const goal = safeString(body.goal, 300);
      const goalKey = normalizedIdPart(body.goalKey || goal || "custom");
      if (!parentRecipeId || !goal || !goalKey) {
        return res.status(400).json({error: "invalid_variation_request"});
      }

      try {
        const parentRef = db.collection("recipes").doc(parentRecipeId);
        const parentDoc = await parentRef.get();
        const parent = parentDoc.data() || {};
        if (!parentDoc.exists || parent.visibility !== "public") {
          return res.status(404).json({error: "parent_not_found"});
        }
        if (parent.sourceType === "variation") {
          return res.status(400).json({error: "nested_variation"});
        }

        const cleaned = cleanPublicVariationRecipe(body.recipe, parent, {
          parentRecipeId,
          variationKind,
          goalKey,
          goal,
        });
        if (cleaned.error || !cleaned.recipe) {
          return res.status(400).json({
            error: cleaned.error || "invalid_variation",
          });
        }

        const recipes = db.collection("recipes");
        const publishedAs = cleaned.recipe.sourceType === "manual" ?
          "inspired_recipe" :
          "variation";
        const usesTemplateSlot = publishedAs === "variation" &&
          variationKind === "template";
        const docRef = usesTemplateSlot ?
          recipes.doc(templateVariationDocId(parentRecipeId, goalKey)) :
          recipes.doc();

        const result = await db.runTransaction(async (transaction) => {
          const existingDoc = await transaction.get(docRef);
          if (existingDoc.exists) {
            const existing = existingDoc.data() || {};
            return {
              recipeId: docRef.id,
              reusedExisting: true,
              publishedAs: "variation",
              relationshipGrade: existing.relationshipGrade ||
                cleaned.recipe.relationshipGrade,
            };
          }

          transaction.set(docRef, {
            id: docRef.id,
            ...cleaned.recipe,
          });
          transaction.set(
              db.collection("recipe_variation_audits").doc(docRef.id),
              {
                recipeId: docRef.id,
                parentRecipeId,
                requesterUserId: decoded.uid,
                variationKind,
                goalKey,
                goal,
                publishedAs,
                relationshipGrade: cleaned.recipe.relationshipGrade,
                relationshipReason: cleaned.recipe.relationshipReason,
                createdAt: FieldValue.serverTimestamp(),
              },
              {merge: false},
          );
          return {
            recipeId: docRef.id,
            reusedExisting: false,
            publishedAs,
            relationshipGrade: cleaned.recipe.relationshipGrade,
          };
        });

        return res.status(200).json(result);
      } catch (error) {
        logger.error("Public variation publish failed", {
          message: error.message,
          userId: decoded.uid,
          parentRecipeId,
          goalKey,
        });
        return res.status(500).json({error: "internal"});
      }
    },
);

const backfillrecipesearchindex = onRequest(async (req, res) => {
  try {
    const decoded = await verifyServerAuth(req, true);
    if (!decoded) {
      return res.status(401).json({updated: 0, reason: "unauthenticated"});
    }

    if (decoded.admin !== true) {
      return res.status(403).json({updated: 0, reason: "forbidden"});
    }

    const limit = Math.min(
        Math.max(Number(req.query.limit || 200), 1),
        400,
    );
    const after = safeString(req.query.after, 200);
    let query = db
        .collection("recipes")
        .orderBy(FieldPath.documentId())
        .limit(limit);

    if (after) {
      query = query.startAfter(after);
    }

    const snapshot = await query.get();
    if (snapshot.empty) {
      return res.status(200).json({updated: 0, done: true});
    }

    const batch = db.batch();
    let updated = 0;
    let nextAfter = "";

    snapshot.docs.forEach((doc) => {
      const data = doc.data() || {};
      batch.set(doc.ref, recipeSearchIndexFields(data), {merge: true});
      updated++;
      nextAfter = doc.id;
    });

    await batch.commit();
    return res.status(200).json({
      updated,
      done: snapshot.size < limit,
      nextAfter,
    });
  } catch (error) {
    logger.error("Recipe search index backfill failed", {
      message: error.message,
    });
    return res.status(500).json({updated: 0, reason: "internal"});
  }
});

const RESERVED_PLATFORM_HANDLES = new Set([
  "youtube",
  "tiktok",
  "instagram",
  "facebook",
  "pinterest",
  "reddit",
  "twitter",
  "x",
  "web",
  "unknown",
  "external_source",
  "slera",
]);

/**
 * Normalizes a creator handle for case-insensitive comparison.
 * @param {*} value Raw handle or username.
 * @return {string}
 */
function normalizeClaimHandle(value) {
  return safeString(value, 100).replace(/^@+/, "").trim().toLowerCase();
}

/**
 * Validates whether a user can claim an imported recipe.
 * @param {Object} params Validation inputs.
 * @return {Object} Validation outcome with ok/status/reason/updateData.
 */
function evaluateRecipeClaim({
  recipeData,
  user,
  userHandles = [],
  creatorHandle,
}) {
  const data = recipeData && typeof recipeData === "object" ? recipeData : {};
  const claimHandle = normalizeClaimHandle(creatorHandle);
  if (!claimHandle) {
    return {ok: false, status: 400, reason: "invalid_payload"};
  }

  const isImported = data.authorId === SOURCE_IMPORT_AUTHOR_ID &&
    (data.sourceType === "imported" || Boolean(data.sourceUrl));
  if (!isImported || data.isVerifiedCreator === true) {
    return {ok: false, status: 403, reason: "recipe_not_claimable"};
  }

  const isAdmin = Boolean(user && user.admin === true);
  const callerHandles = new Set(
      (Array.isArray(userHandles) ? userHandles : [])
          .map((h) => normalizeClaimHandle(h))
          .filter(Boolean),
  );
  if (!isAdmin && !callerHandles.has(claimHandle)) {
    return {ok: false, status: 403, reason: "handle_mismatch"};
  }

  const attributedSourceAuthor = normalizeClaimHandle(data.sourceAuthor);
  const attributedAuthorName = normalizeClaimHandle(data.authorName);
  const targetAttribution = attributedSourceAuthor || attributedAuthorName;
  if (
    !isAdmin &&
    (RESERVED_PLATFORM_HANDLES.has(claimHandle) ||
      RESERVED_PLATFORM_HANDLES.has(targetAttribution))
  ) {
    return {ok: false, status: 403, reason: "generic_source_not_claimable"};
  }
  if (!isAdmin && (!targetAttribution || targetAttribution !== claimHandle)) {
    return {ok: false, status: 403, reason: "source_attribution_mismatch"};
  }

  return {
    ok: true,
    status: 200,
    updateData: {
      authorId: user.uid,
      authorName: safeString(user.name, 100) || safeString(creatorHandle, 100),
      isVerifiedCreator: true,
      claimedFromAuthorId: data.authorId,
      claimedAt: FieldValue.serverTimestamp(),
    },
  };
}

const claimcreatorrecipe = onRequest(
    {
      cors: true,
      region: VARIATION_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({reason: "method_not_allowed"});
      }

      try {
        const user = await verifyServerAuth(req, true);
        if (!user) {
          return res.status(401).json({reason: "unauthenticated"});
        }

        const recipeId = safeString(req.body && req.body.recipeId, 100);
        const creatorHandle = safeString(req.body && req.body.creatorHandle, 100);

        if (!recipeId || !creatorHandle) {
          return res.status(400).json({reason: "invalid_payload"});
        }

        const docRef = db.collection("recipes").doc(recipeId);
        const publicUserRef = db.collection("users_public").doc(user.uid);
        const txResult = await db.runTransaction(async (transaction) => {
          const [doc, publicUserDoc] = await transaction.getAll(docRef, publicUserRef);
          if (!doc.exists) {
            return {ok: false, status: 404, reason: "recipe_not_found"};
          }

          const publicData = publicUserDoc.exists ? (publicUserDoc.data() || {}) : {};
          const evaluation = evaluateRecipeClaim({
            recipeData: doc.data(),
            user,
            userHandles: [publicData.username],
            creatorHandle,
          });

          if (!evaluation.ok) {
            return evaluation;
          }

          transaction.update(docRef, evaluation.updateData);
          return evaluation;
        });

        if (!txResult.ok) {
          return res.status(txResult.status).json({reason: txResult.reason});
        }

        return res.status(200).json({recipeId, success: true});
      } catch (error) {
        logger.error("Claim creator recipe failed", {message: error.message});
        return res.status(500).json({reason: "internal"});
      }
    },
);

module.exports = {
  importparsedrecipe,
  publishpublicvariation,
  backfillrecipesearchindex,
  claimcreatorrecipe,
  cleanParsedRecipeImport,
  cleanPublicVariationRecipe,
  cleanRecipeNutrition,
  normalizeClaimHandle,
  evaluateRecipeClaim,
  normalizedTitleKey,
  findMatchingExistingRecipeDoc,
};

