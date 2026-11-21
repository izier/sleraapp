const {onCall} = require("firebase-functions/v2/https");
const {
  db,
  FieldValue,
  safeString,
  normalizedIdPart,
  logger,
} = require("./config");
const {
  candidatePriceIndexDocTargets,
} = require("../price_intelligence");

const MIN_K_ANONYMITY = 3;

/**
 * Canonical basket definitions for commodity tracking and inflation metrics.
 */
const BASKET_DEFINITIONS = {
  sembako: {
    id: "sembako",
    name: "Sembako (9 Bahan Pokok)",
    region: "indonesia",
    currency: "IDR",
    items: [
      {ingredientId: "rice", name: "Beras", baselineQuantity: 5.0, unit: "kg"},
      {
        ingredientId: "cooking_oil",
        name: "Minyak Goreng",
        baselineQuantity: 2.0,
        unit: "l",
      },
      {
        ingredientId: "sugar",
        name: "Gula Pasir",
        baselineQuantity: 1.0,
        unit: "kg",
      },
      {
        ingredientId: "chicken_egg",
        name: "Telur Ayam",
        baselineQuantity: 10.0,
        unit: "pcs",
      },
      {
        ingredientId: "chicken",
        name: "Daging Ayam",
        baselineQuantity: 1.0,
        unit: "kg",
      },
      {
        ingredientId: "beef",
        name: "Daging Sapi",
        baselineQuantity: 1.0,
        unit: "kg",
      },
      {
        ingredientId: "milk",
        name: "Susu",
        baselineQuantity: 1.0,
        unit: "l",
      },
      {
        ingredientId: "shallot",
        name: "Bawang Merah",
        baselineQuantity: 0.25,
        unit: "kg",
      },
      {
        ingredientId: "garlic",
        name: "Bawang Putih",
        baselineQuantity: 0.25,
        unit: "kg",
      },
      {
        ingredientId: "salt",
        name: "Garam",
        baselineQuantity: 0.5,
        unit: "kg",
      },
    ],
  },
  protein_staples: {
    id: "protein_staples",
    name: "Protein Staples Basket",
    region: "global",
    currency: "IDR",
    items: [
      {
        ingredientId: "chicken",
        name: "Chicken",
        baselineQuantity: 1.0,
        unit: "kg",
      },
      {ingredientId: "beef", name: "Beef", baselineQuantity: 1.0, unit: "kg"},
      {ingredientId: "fish", name: "Fish", baselineQuantity: 1.0, unit: "kg"},
      {
        ingredientId: "chicken_egg",
        name: "Eggs",
        baselineQuantity: 10.0,
        unit: "pcs",
      },
      {ingredientId: "tofu", name: "Tofu", baselineQuantity: 1.0, unit: "kg"},
      {
        ingredientId: "tempeh",
        name: "Tempeh",
        baselineQuantity: 1.0,
        unit: "kg",
      },
    ],
  },
};

/**
 * Calculates price trend delta and classification.
 * @param {number} averagePrice Moving average price.
 * @param {number} lastPrice Most recently reported price.
 * @return {{trend: string, deltaPercent: number}}
 */
function computePriceTrend(averagePrice, lastPrice) {
  const avg = Number(averagePrice) || 0;
  const last = Number(lastPrice) || avg;
  if (avg <= 0) {
    return {trend: "stable", deltaPercent: 0};
  }

  const delta = last - avg;
  const deltaPercent = Math.round((delta / avg) * 1000) / 10;

  if (deltaPercent > 5.0) {
    return {trend: "rising", deltaPercent};
  }
  if (deltaPercent < -5.0) {
    return {trend: "falling", deltaPercent};
  }
  return {trend: "stable", deltaPercent};
}

/**
 * Calculates percentage savings between two basket totals.
 * @param {number} baselineCost Reference cost (e.g. supermarket).
 * @param {number} comparisonCost Comparison cost (e.g. traditional market).
 * @return {number} Positive percentage saved.
 */
function computeSavingsPercent(baselineCost, comparisonCost) {
  if (!baselineCost || baselineCost <= 0 || !comparisonCost) return 0;
  const diff = baselineCost - comparisonCost;
  return Math.round((diff / baselineCost) * 1000) / 10;
}

/**
 * Computes market basket aggregate metrics across commodities and store types.
 * @param {Object} basketDef Basket definition.
 * @param {Array<Object>} indices Price index documents.
 * @param {Object=} options Location and currency options.
 * @return {Object}
 */
function computeMarketBasketAggregate(basketDef, indices, options = {}) {
  const currency = options.currency || basketDef.currency || "IDR";
  const indexMap = new Map();

  for (const doc of indices) {
    if (!doc || !doc.ingredientId) continue;
    const storeType = doc.storeType || "unknown";
    const key = `${doc.ingredientId}:${storeType}`;
    if (!indexMap.has(key)) {
      indexMap.set(key, doc);
    }
    // Also index fallback by ingredientId alone
    if (!indexMap.has(doc.ingredientId)) {
      indexMap.set(doc.ingredientId, doc);
    }
  }

  const commodities = [];
  let totalCost = 0;
  let totalMinCost = 0;
  let totalMaxCost = 0;
  let totalSamples = 0;
  let kAnonymityPassed = true;

  const storeTotals = {
    traditional_market: {cost: 0, count: 0, samples: 0},
    supermarket: {cost: 0, count: 0, samples: 0},
    wholesale: {cost: 0, count: 0, samples: 0},
  };

  for (const item of basketDef.items) {
    const generalIndex = indexMap.get(item.ingredientId);
    if (!generalIndex) continue;

    const avgPrice = Number(generalIndex.averagePrice || generalIndex.price || 0);
    const minPrice = Number(generalIndex.minPrice || avgPrice);
    const maxPrice = Number(generalIndex.maxPrice || avgPrice);
    const lastPrice = Number(generalIndex.lastPrice || avgPrice);
    const sampleCount = Number(generalIndex.sampleCount || 0);

    const itemCost = Math.round(avgPrice * item.baselineQuantity * 100) / 100;
    const itemMinCost = Math.round(minPrice * item.baselineQuantity * 100) / 100;
    const itemMaxCost = Math.round(maxPrice * item.baselineQuantity * 100) / 100;

    totalCost += itemCost;
    totalMinCost += itemMinCost;
    totalMaxCost += itemMaxCost;
    totalSamples += sampleCount;

    if (sampleCount < MIN_K_ANONYMITY) {
      kAnonymityPassed = false;
    }

    const trend = computePriceTrend(avgPrice, lastPrice);

    commodities.push({
      ingredientId: item.ingredientId,
      name: item.name,
      baselineQuantity: item.baselineQuantity,
      unit: item.unit,
      averagePrice: avgPrice,
      minPrice,
      maxPrice,
      lastPrice,
      estimatedCost: itemCost,
      sampleCount,
      kAnonymityMet: sampleCount >= MIN_K_ANONYMITY,
      trend: trend.trend,
      trendDeltaPercent: trend.deltaPercent,
    });

    // Check store type splits
    for (const st of ["traditional_market", "supermarket", "wholesale"]) {
      const storeSpecific = indexMap.get(`${item.ingredientId}:${st}`);
      if (storeSpecific) {
        const p = Number(storeSpecific.averagePrice || storeSpecific.price || 0);
        storeTotals[st].cost += Math.round(p * item.baselineQuantity * 100) / 100;
        storeTotals[st].count += 1;
        storeTotals[st].samples += Number(storeSpecific.sampleCount || 0);
      }
    }
  }

  // Calculate store spreads
  const storeComparison = {};
  const superCost = storeTotals.supermarket.cost;
  for (const [st, val] of Object.entries(storeTotals)) {
    if (val.count > 0) {
      storeComparison[st] = {
        basketCost: Math.round(val.cost * 100) / 100,
        coveredCount: val.count,
        sampleCount: val.samples,
        savingsVsSupermarketPercent: superCost > 0 ?
          computeSavingsPercent(superCost, val.cost) :
          0,
      };
    }
  }

  const coverageRatio = basketDef.items.length > 0 ?
    commodities.length / basketDef.items.length :
    0;
  const trustLevel = (coverageRatio >= 0.7 && kAnonymityPassed && totalSamples >= 15) ?
    "trusted" :
    (coverageRatio >= 0.4 ? "growing" : "provisional");

  return {
    basketId: basketDef.id,
    basketName: basketDef.name,
    region: options.region || basketDef.region || "Indonesia",
    city: options.city || "",
    currency,
    basketCost: Math.round(totalCost * 100) / 100,
    minBasketCost: Math.round(totalMinCost * 100) / 100,
    maxBasketCost: Math.round(totalMaxCost * 100) / 100,
    itemCount: basketDef.items.length,
    coveredItemCount: commodities.length,
    coveragePercent: Math.round(coverageRatio * 1000) / 10,
    totalSamples,
    kAnonymityMet: kAnonymityPassed,
    trustLevel,
    commodities,
    storeComparison,
    generatedAt: new Date().toISOString(),
  };
}

/**
 * Callable function to query aggregated market basket and commodity trends.
 */
const getRegionalMarketBasket = onCall(async (request) => {
  const data = request.data || {};
  const basketId = normalizedIdPart(data.basketId || "sembako");
  const region = safeString(data.region, 80) || "Indonesia";
  const city = safeString(data.city, 80);

  const basketDef = BASKET_DEFINITIONS[basketId] || BASKET_DEFINITIONS.sembako;

  // Retrieve candidate index docs for all items in the basket
  const docIdsToFetch = [];
  for (const item of basketDef.items) {
    const targets = candidatePriceIndexDocTargets({
      ingredientId: item.ingredientId,
      region,
      city,
    });
    for (const t of targets) {
      docIdsToFetch.push(t.id);
    }
  }

  const uniqueIds = [...new Set(docIdsToFetch)].slice(0, 100);
  const fetchedDocs = [];

  if (uniqueIds.length > 0) {
    try {
      const indexCol = db.collection("ingredient_price_index");
      const refs = uniqueIds.map((id) => indexCol.doc(id));
      const snapshots = await db.getAll(...refs);
      for (const snap of snapshots) {
        if (snap.exists) {
          fetchedDocs.push(snap.data());
        }
      }
    } catch (err) {
      logger.warn("Failed fetching index docs batch", {
        count: uniqueIds.length,
        err: err.message,
      });
    }
  }

  const aggregate = computeMarketBasketAggregate(basketDef, fetchedDocs, {
    region,
    city,
    currency: basketDef.currency,
  });

  // Write anonymized snapshot to public market_trends_aggregated collection
  const trendDocId = [
    normalizedIdPart(region),
    normalizedIdPart(city),
    basketId,
  ].filter(Boolean).join("_");

  try {
    await db.collection("market_trends_aggregated").doc(trendDocId).set({
      ...aggregate,
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
  } catch (err) {
    logger.warn("Failed caching market_trends_aggregated", {
      trendDocId,
      err: err.message,
    });
  }

  return aggregate;
});

module.exports = {
  BASKET_DEFINITIONS,
  MIN_K_ANONYMITY,
  computePriceTrend,
  computeSavingsPercent,
  computeMarketBasketAggregate,
  getRegionalMarketBasket,
};
