const MAX_PRICE = 1000000000;
const DAILY_CONTRIBUTION_LIMIT = 20;
const OUTLIER_MIN_RATIO = 0.25;
const OUTLIER_MAX_RATIO = 4;

/**
 * @param {*} value Raw value.
 * @param {number} maxSize Maximum returned string length.
 * @return {string}
 */
function safeString(value, maxSize = 200) {
  return String(value || "").trim().substring(0, maxSize);
}

/**
 * @param {*} value Raw id part.
 * @return {string}
 */
function normalizedIdPart(value) {
  return safeString(value, 120)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "_")
      .replace(/^_+|_+$/g, "");
}

/**
 * @param {Date} date Date.
 * @return {string}
 */
function dayId(date) {
  return date.toISOString().substring(0, 10);
}

/**
 * @param {string} value Store label.
 * @return {string}
 */
function normalizeStoreType(value) {
  const normalized = normalizedIdPart(value);
  if ([
    "traditional_market",
    "supermarket",
    "specialty",
    "online",
    "wholesale",
    "unknown",
  ].includes(normalized)) {
    return normalized;
  }

  if (
    normalized.includes("market") ||
    normalized.includes("pasar") ||
    normalized.includes("farmer")
  ) {
    return "traditional_market";
  }
  if (
    normalized.includes("supermarket") ||
    normalized.includes("grocery") ||
    normalized.includes("mart") ||
    normalized.includes("hyper")
  ) {
    return "supermarket";
  }
  if (
    normalized.includes("butcher") ||
    normalized.includes("fish") ||
    normalized.includes("bakery") ||
    normalized.includes("special")
  ) {
    return "specialty";
  }
  if (normalized.includes("online") || normalized.includes("delivery")) {
    return "online";
  }
  if (normalized.includes("wholesale") || normalized.includes("bulk")) {
    return "wholesale";
  }

  return "unknown";
}

/**
 * @param {Object} params Location fields.
 * @return {string}
 */
function locationKey({region, city, storeType}) {
  return [
    normalizedIdPart(region) || "global",
    normalizedIdPart(city),
    normalizeStoreType(storeType) === "unknown" ? "" : normalizeStoreType(storeType),
  ].filter(Boolean).join("_");
}

/**
 * @param {Object} params Price index parts.
 * @return {string}
 */
function priceIndexDocId({ingredientId, region, city, storeType}) {
  return [
    normalizedIdPart(ingredientId),
    locationKey({region, city, storeType}),
  ].filter(Boolean).join("_");
}

/**
 * @param {Object} params Price index parts.
 * @return {Array<Object>}
 */
function candidatePriceIndexDocTargets({ingredientId, region, city, storeType}) {
  const hasCity = Boolean(normalizedIdPart(city));
  const normalizedStoreType = normalizeStoreType(storeType);
  const hasStoreType = normalizedStoreType !== "unknown";
  const targets = [
    {
      id: priceIndexDocId({ingredientId, region, city, storeType}),
      includeCity: hasCity,
      includeStoreType: hasStoreType,
    },
    {
      id: priceIndexDocId({ingredientId, region, city}),
      includeCity: hasCity,
      includeStoreType: false,
    },
    {
      id: priceIndexDocId({ingredientId, region, storeType}),
      includeCity: false,
      includeStoreType: hasStoreType,
    },
    {
      id: priceIndexDocId({ingredientId, region}),
      includeCity: false,
      includeStoreType: false,
    },
  ].filter((target) => target.id);

  const seen = new Set();
  return targets.filter((target) => {
    if (seen.has(target.id)) return false;
    seen.add(target.id);
    return true;
  });
}

/**
 * @param {Object} params Price index parts.
 * @return {Array<string>}
 */
function candidatePriceIndexDocIds({ingredientId, region, city, storeType}) {
  return candidatePriceIndexDocTargets({
    ingredientId,
    region,
    city,
    storeType,
  }).map((target) => target.id);
}

/**
 * @param {*} rawPrice Raw price.
 * @return {number}
 */
function normalizedPrice(rawPrice) {
  const price = Number(rawPrice);
  if (!Number.isFinite(price)) return 0;
  return Math.round(price * 100) / 100;
}

/**
 * @param {Object} data Contribution data.
 * @param {Date=} now Clock.
 * @return {Object}
 */
function normalizePriceContribution(data, now = new Date()) {
  const ingredientId = normalizedIdPart(data.ingredientId);
  const ingredient = safeString(data.ingredient, 160);
  const region = safeString(data.region, 80) || "Indonesia";
  const city = safeString(data.city, 80);
  const district = safeString(data.district, 80);
  const subdistrict = safeString(data.subdistrict, 80);
  const unit = safeString(data.unit, 40) || "pcs";
  const currency = safeString(data.currency, 10) || "IDR";
  const storeName = safeString(data.storeName, 160);
  const storeType = normalizeStoreType(data.storeType || storeName);
  const userId = safeString(data.userId, 128);
  const price = normalizedPrice(data.price);
  const currentDayId = dayId(now);
  const regionKey = normalizedIdPart(region) || "global";
  const cityKey = normalizedIdPart(city);
  const unitKey = normalizedIdPart(unit) || "pcs";
  const storeKey = normalizedIdPart(storeName || storeType || "unknown");
  const fingerprint = [
    currentDayId,
    userId,
    ingredientId,
    regionKey,
    cityKey,
    storeKey,
    unitKey,
    Math.round(price * 100),
  ].filter(Boolean).join("_").substring(0, 500);

  const indexTargets = candidatePriceIndexDocTargets({
    ingredientId,
    region,
    city,
    storeType,
  });

  return {
    ingredientId,
    ingredient,
    region,
    city,
    district,
    subdistrict,
    unit,
    currency,
    storeName,
    storeType,
    userId,
    price,
    dayId: currentDayId,
    regionKey,
    cityKey,
    unitKey,
    fingerprint,
    indexDocIds: indexTargets.map((target) => target.id),
    indexTargets,
  };
}

/**
 * @param {Object} contribution Normalized contribution.
 * @param {Object} options Moderation inputs.
 * @return {Object}
 */
function moderatePriceContribution(
    contribution,
    {dailyCount = 0, duplicate = false, existingIndex = null} = {},
) {
  if (
    !contribution.ingredientId ||
    !contribution.ingredient ||
    !contribution.userId ||
    !Number.isFinite(contribution.price) ||
    contribution.price <= 0 ||
    contribution.price > MAX_PRICE
  ) {
    return {
      status: "rejected",
      reason: "invalid_payload",
      indexable: false,
    };
  }

  if (duplicate) {
    return {
      status: "rejected",
      reason: "duplicate_submission",
      indexable: false,
    };
  }

  if (dailyCount >= DAILY_CONTRIBUTION_LIMIT) {
    return {
      status: "rejected",
      reason: "contributor_daily_limit",
      indexable: false,
    };
  }

  const sampleCount = Number(existingIndex && existingIndex.sampleCount || 0);
  const averagePrice = Number(
      existingIndex && (existingIndex.averagePrice || existingIndex.price) || 0,
  );

  if (
    sampleCount >= 3 &&
    averagePrice > 0 &&
    (
      contribution.price < averagePrice * OUTLIER_MIN_RATIO ||
      contribution.price > averagePrice * OUTLIER_MAX_RATIO
    )
  ) {
    return {
      status: "pending",
      reason: "outlier_review",
      indexable: false,
    };
  }

  return {
    status: "accepted",
    reason: "accepted",
    indexable: true,
  };
}

/**
 * @param {Object} current Current aggregate.
 * @param {Object} contribution Normalized contribution.
 * @param {Object=} target Public index scope.
 * @return {Object}
 */
function nextPriceAggregate(current, contribution, target = {}) {
  const sampleCount = Number(current && current.sampleCount || 0);
  const averagePrice = Number(
      current && (current.averagePrice || current.price) || 0,
  );
  const nextSampleCount = sampleCount + 1;
  const nextAverage =
    ((averagePrice * sampleCount) + contribution.price) / nextSampleCount;
  const currentMin = Number(current && current.minPrice || contribution.price);
  const currentMax = Number(current && current.maxPrice || contribution.price);
  const confidence = nextSampleCount >= 8 ?
    "high" :
    (nextSampleCount >= 3 ? "medium" : "low");
  const trustLevel = nextSampleCount >= 8 ?
    "trusted" :
    (nextSampleCount >= 3 ? "growing" : "new");
  const scopedCity = target.includeCity ? contribution.city : "";
  const scopedCityKey = target.includeCity ? contribution.cityKey : "";
  const scopedStoreType = target.includeStoreType ?
    contribution.storeType :
    "unknown";

  return {
    ingredientId: contribution.ingredientId,
    ingredient: contribution.ingredient,
    region: contribution.region,
    city: scopedCity,
    district: "",
    subdistrict: "",
    regionKey: contribution.regionKey,
    cityKey: scopedCityKey,
    locationKey: locationKey({
      region: contribution.region,
      city: scopedCity,
      storeType: scopedStoreType,
    }),
    storeType: scopedStoreType,
    price: nextAverage,
    averagePrice: nextAverage,
    minPrice: Math.min(currentMin, contribution.price),
    maxPrice: Math.max(currentMax, contribution.price),
    lastPrice: contribution.price,
    unit: contribution.unit,
    unitKey: contribution.unitKey,
    currency: contribution.currency,
    sampleCount: nextSampleCount,
    confidence,
    provenanceSource: "community_price_contribution",
    provenanceKind: "user_confirmed",
    trustLevel,
    generated: false,
  };
}

module.exports = {
  DAILY_CONTRIBUTION_LIMIT,
  MAX_PRICE,
  candidatePriceIndexDocIds,
  candidatePriceIndexDocTargets,
  dayId,
  locationKey,
  moderatePriceContribution,
  nextPriceAggregate,
  normalizePriceContribution,
  normalizeStoreType,
  normalizedIdPart,
  priceIndexDocId,
  safeString,
};
