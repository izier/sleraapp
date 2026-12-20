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
    "minimarket",
    "supermarket",
    "specialty",
    "online",
    "wholesale",
    "unknown",
  ].includes(normalized)) {
    return normalized;
  }

  if (
    normalized.includes("minimarket") ||
    normalized.includes("indomaret") ||
    normalized.includes("alfamart") ||
    normalized.includes("alfamidi") ||
    normalized.includes("convenience")
  ) {
    return "minimarket";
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
 * Maps any common kitchen unit to its broad unit family ('mass', 'volume', or 'count').
 * @param {string} rawUnit Unit label.
 * @return {string}
 */
function normalizeUnitFamily(rawUnit) {
  const u = normalizedIdPart(rawUnit);
  if (u === "mass" || u === "volume" || u === "count") return u;
  const massUnits = [
    "g", "gr", "gram", "grams", "kg", "kilo", "kilogram", "kilograms",
    "ons", "ounce", "oz", "lb", "lbs", "pound", "pounds",
  ];
  const volumeUnits = [
    "ml", "milliliter", "milliliters", "l", "liter", "liters", "litre",
    "cup", "cups", "tbsp", "sdm", "tsp", "sdt", "fl_oz", "floz",
  ];
  if (massUnits.includes(u)) return "mass";
  if (volumeUnits.includes(u)) return "volume";
  return "count";
}

/**
 * Returns canonical scaling factor to base unit (kg for mass, l for volume, pcs for count).
 * @param {string} rawUnit Unit label.
 * @return {number}
 */
function toBaseUnitFactor(rawUnit) {
  const u = normalizedIdPart(rawUnit);
  // Mass -> Base: kg
  if (u === "kg" || u === "kilo" || u === "kilogram" || u === "kilograms") return 1.0;
  if (u === "g" || u === "gr" || u === "gram" || u === "grams") return 0.001;
  if (u === "ons") return 0.1;
  if (u === "oz" || u === "ounce") return 0.02835;
  if (u === "lb" || u === "pound" || u === "lbs" || u === "pounds") return 0.4536;

  // Volume -> Base: l
  if (u === "l" || u === "liter" || u === "liters" || u === "litre") return 1.0;
  if (u === "ml" || u === "milliliter" || u === "milliliters") return 0.001;
  if (u === "fl_oz" || u === "floz") return 0.0295735;
  if (u === "cup" || u === "cups") return 0.24;
  if (u === "tbsp" || u === "sdm") return 0.015;
  if (u === "tsp" || u === "sdt") return 0.005;

  // Count -> Base: pcs
  if (u === "dozen" || u === "lusin") return 12.0;
  return 1.0;
}

/**
 * Returns the canonical base unit name for a given family.
 * @param {string} family Unit family ('mass', 'volume', 'count').
 * @return {string}
 */
function canonicalBaseUnit(family) {
  if (family === "mass") return "kg";
  if (family === "volume") return "l";
  return "pcs";
}

/**
 * @param {Object} params Location fields.
 * @return {string}
 */
function locationKey({region, city, venueId, storeType}) {
  return [
    normalizedIdPart(region) || "global",
    normalizedIdPart(city),
    normalizedIdPart(venueId),
    normalizeStoreType(storeType) === "unknown" ? "" : normalizeStoreType(storeType),
  ].filter(Boolean).join("_");
}

/**
 * @param {Object} params Price index parts.
 * @return {string}
 */
function priceIndexDocId({ingredientId, region, city, venueId, storeType, regionFirst = false}) {
  const normIngredient = normalizedIdPart(ingredientId);
  const locKey = locationKey({region, city, venueId, storeType});
  if (regionFirst) {
    return [locKey, normIngredient].filter(Boolean).join("_");
  }
  return [normIngredient, locKey].filter(Boolean).join("_");
}

/**
 * Returns candidate Firestore document targets in priority order:
 * 1. Region-First Venue (e.g. id_dki_jakarta_south_jakarta_pasar_minggu_shallot)
 * 2. Region-First City + StoreType (e.g. id_dki_jakarta_south_jakarta_traditional_market_shallot)
 * 3. Region-First City Benchmark (e.g. id_dki_jakarta_south_jakarta_shallot)
 * 4. Region-First Provincial/Regional Baseline (e.g. id_dki_jakarta_shallot)
 * 5. Legacy Item-First fallbacks (shallot_id_dki_jakarta_...)
 * @param {Object} params Price index parts.
 * @return {Array<Object>}
 */
function candidatePriceIndexDocTargets({ingredientId, region, city, venueId, storeType}) {
  const normIngredient = normalizedIdPart(ingredientId);
  const normRegion = normalizedIdPart(region) || "global";
  const normCity = normalizedIdPart(city);
  const normVenue = normalizedIdPart(venueId);
  const normalizedStoreType = normalizeStoreType(storeType);
  const storePart = normalizedStoreType === "unknown" ? "" : normalizedStoreType;

  const targets = [
    // 1. Region-First: Venue-specific
    ...(normCity && normVenue ? [{
      id: `${normRegion}_${normCity}_${normVenue}_${normIngredient}`,
      includeCity: true,
      includeVenue: true,
      includeStoreType: Boolean(storePart),
      tier: "venue",
    }] : []),

    // 2. Region-First: City + StoreType
    ...(normCity && storePart ? [{
      id: `${normRegion}_${normCity}_${storePart}_${normIngredient}`,
      includeCity: true,
      includeVenue: false,
      includeStoreType: true,
      tier: "city_store_type",
    }] : []),

    // 3. Region-First: City Benchmark
    ...(normCity ? [{
      id: `${normRegion}_${normCity}_${normIngredient}`,
      includeCity: true,
      includeVenue: false,
      includeStoreType: false,
      tier: "city",
    }] : []),

    // 4. Region-First: Provincial Baseline
    {
      id: `${normRegion}_${normIngredient}`,
      includeCity: false,
      includeVenue: false,
      includeStoreType: false,
      tier: "region",
    },

    // 5. Legacy Item-First: Fallback compatibility
    ...(normCity && storePart ? [{
      id: `${normIngredient}_${normRegion}_${normCity}_${storePart}`,
      includeCity: true,
      includeVenue: false,
      includeStoreType: true,
      isLegacy: true,
      tier: "legacy_city_store_type",
    }] : []),
    ...(normCity ? [{
      id: `${normIngredient}_${normRegion}_${normCity}`,
      includeCity: true,
      includeVenue: false,
      includeStoreType: false,
      isLegacy: true,
      tier: "legacy_city",
    }] : []),
    ...(storePart ? [{
      id: `${normIngredient}_${normRegion}_${storePart}`,
      includeCity: false,
      includeVenue: false,
      includeStoreType: true,
      isLegacy: true,
      tier: "legacy_store_type",
    }] : []),
    {
      id: `${normIngredient}_${normRegion}`,
      includeCity: false,
      includeVenue: false,
      includeStoreType: false,
      isLegacy: true,
      tier: "legacy_region",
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
function candidatePriceIndexDocIds({ingredientId, region, city, venueId, storeType}) {
  return candidatePriceIndexDocTargets({
    ingredientId,
    region,
    city,
    venueId,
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
 * Normalizes an incoming raw contribution, converting arbitrary quantities & units to canonical base unit values.
 * @param {Object} data Contribution data.
 * @param {Date=} now Clock.
 * @return {Object}
 */
function normalizePriceContribution(data, now = new Date()) {
  const ingredientId = normalizedIdPart(data.ingredientId);
  const ingredient = safeString(data.ingredient, 160);
  const category = safeString(data.category, 60);
  const region = safeString(data.region, 80) || "Indonesia";
  const city = safeString(data.city, 80);
  const district = safeString(data.district, 80);
  const subdistrict = safeString(data.subdistrict, 80);
  const venueId = normalizedIdPart(data.venueId);
  const venueName = safeString(data.venueName, 160);
  const rawUnit = safeString(data.unit, 40) || "pcs";
  const currency = safeString(data.currency, 10) || "IDR";
  const storeName = safeString(data.storeName, 160);
  const storeType = normalizeStoreType(data.storeType || storeName);
  const userId = safeString(data.userId, 128);
  const rawPrice = normalizedPrice(data.price);
  const rawQuantity = Number(data.quantity) > 0 ? Number(data.quantity) : 1.0;

  const contributionType = safeString(
      data.contributionType || data.sourceKind || (data.isVerifiedReceipt ? "receipt_ocr" : "manual_edit"),
      40,
  );
  const isVerifiedReceipt = Boolean(
      data.isVerifiedReceipt ||
      contributionType === "receipt_ocr" ||
      data.sourceKind === "receipt",
  );
  const volatilityTier = safeString(data.volatilityTier, 20) || "medium";
  const referenceGrams = Number(data.referenceGrams) > 0 ? Number(data.referenceGrams) : null;

  // Canonical base unit normalization
  const unitFamily = normalizeUnitFamily(data.unitFamily || rawUnit);
  const baseUnit = canonicalBaseUnit(unitFamily);
  const factor = toBaseUnitFactor(rawUnit);
  const clientBaseUnit = normalizedIdPart(data.baseUnit);
  const clientMatchesCanonical = clientBaseUnit === baseUnit;
  const baseQuantity = clientMatchesCanonical && Number(data.baseQuantity) > 0 ?
    Number(data.baseQuantity) :
    (rawQuantity * factor);
  const baseUnitPrice = clientMatchesCanonical && Number(data.baseUnitPrice) > 0 ?
    normalizedPrice(data.baseUnitPrice) :
    (baseQuantity > 0 ? normalizedPrice(rawPrice / baseQuantity) : rawPrice);

  const currentDayId = dayId(now);
  const regionKey = normalizedIdPart(region) || "global";
  const cityKey = normalizedIdPart(city);
  const unitKey = normalizedIdPart(rawUnit) || "pcs";
  const baseUnitKey = normalizedIdPart(baseUnit);
  const storeKey = normalizedIdPart(storeName || storeType || "unknown");

  const fingerprint = [
    currentDayId,
    userId,
    ingredientId,
    regionKey,
    cityKey,
    venueId || storeKey,
    baseUnitKey,
    currency.toUpperCase(),
    Math.round(baseUnitPrice * 100),
  ].filter(Boolean).join("_").substring(0, 500);

  const indexTargets = candidatePriceIndexDocTargets({
    ingredientId,
    region,
    city,
    venueId,
    storeType,
  });

  return {
    ingredientId,
    ingredient,
    category,
    region,
    city,
    district,
    subdistrict,
    venueId,
    venueName,
    contributionType,
    isVerifiedReceipt,
    volatilityTier,
    referenceGrams,
    unit: rawUnit,
    quantity: rawQuantity,
    baseUnit,
    baseQuantity,
    baseUnitPrice,
    unitFamily,
    currency,
    storeName,
    storeType,
    userId,
    price: rawPrice,
    dayId: currentDayId,
    regionKey,
    cityKey,
    venueKey: venueId,
    unitKey,
    baseUnitKey,
    fingerprint,
    indexDocIds: indexTargets.map((target) => target.id),
    indexTargets,
  };
}

/**
 * Evaluates contribution quality, enforcing anti-poisoning cold start bounds, currency consistency, and outlier ratios.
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
    contribution.price > MAX_PRICE ||
    !Number.isFinite(contribution.baseUnitPrice) ||
    contribution.baseUnitPrice <= 0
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

  // Currency consistency with existing index
  if (existingIndex && existingIndex.currency && contribution.currency) {
    if (existingIndex.currency.toUpperCase() !== contribution.currency.toUpperCase()) {
      return {
        status: "pending",
        reason: "currency_mismatch",
        indexable: false,
      };
    }
  }

  // Cold-start sanity bounding to prevent poisoning early indexes (sampleCount < 3)
  const currencyUpper = (contribution.currency || "IDR").toUpperCase();
  if (currencyUpper === "IDR") {
    if (contribution.baseUnitPrice < 50 || contribution.baseUnitPrice > 5000000) {
      return {
        status: "pending",
        reason: "cold_start_outlier_review",
        indexable: false,
      };
    }
  } else if (currencyUpper === "USD" || currencyUpper === "EUR" || currencyUpper === "SGD") {
    if (contribution.baseUnitPrice < 0.01 || contribution.baseUnitPrice > 500) {
      return {
        status: "pending",
        reason: "cold_start_outlier_review",
        indexable: false,
      };
    }
  }

  // Statistical outlier rejection against established index (sampleCount >= 3)
  const sampleCount = Number(existingIndex && existingIndex.sampleCount || 0);
  const averagePrice = Number(
      existingIndex && (existingIndex.averagePrice || existingIndex.price) || 0,
  );

  if (
    sampleCount >= 3 &&
    averagePrice > 0 &&
    (
      contribution.baseUnitPrice < averagePrice * OUTLIER_MIN_RATIO ||
      contribution.baseUnitPrice > averagePrice * OUTLIER_MAX_RATIO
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
 * Calculates next aggregate incorporating base-unit normalized price into the public price index.
 * Uses Bayesian / EMA source-weighted recalibration (alpha = 0.40 for verified receipt, 0.15 for manual edit).
 * @param {Object} current Current aggregate.
 * @param {Object} contribution Normalized contribution.
 * @param {Object=} target Public index scope.
 * @return {Object}
 */
function nextPriceAggregate(current, contribution, target = {}) {
  const sampleCount = Number(current && current.sampleCount || 0);
  const effectivePrice = contribution.baseUnitPrice || contribution.price;
  const averagePrice = Number(
      current && (current.averagePrice || current.price) || 0,
  );
  const nextSampleCount = sampleCount + 1;

  // Source-weighted Bayesian/EMA update:
  // Verified receipt OCR carries alpha = 0.40 (proof of purchase & merchant),
  // while 1-tap manual edit carries alpha = 0.15.
  const isReceipt = Boolean(
      contribution.isVerifiedReceipt ||
      contribution.contributionType === "receipt_ocr" ||
      contribution.sourceKind === "receipt",
  );
  const alpha = isReceipt ? 0.40 : 0.15;

  let nextAverage;
  if (averagePrice > 0 && sampleCount > 0) {
    nextAverage = Math.round(
        ((alpha * effectivePrice) + ((1 - alpha) * averagePrice)) * 100,
    ) / 100;
  } else {
    nextAverage = effectivePrice;
  }

  const currentMin = Number(current && current.minPrice || effectivePrice);
  const currentMax = Number(current && current.maxPrice || effectivePrice);
  const confidence = (current && current.confidence === "high") || nextSampleCount >= 8 ?
    "high" :
    (nextSampleCount >= 3 ? "medium" : "low");
  const trustLevel = (current && current.trustLevel === "trusted") || nextSampleCount >= 8 ?
    "trusted" :
    (nextSampleCount >= 3 ? "growing" : "new");

  const scopedCity = target.includeCity ? contribution.city : "";
  const scopedCityKey = target.includeCity ? contribution.cityKey : "";
  const scopedVenueId = target.includeVenue ? contribution.venueId : "";
  const scopedVenueName = target.includeVenue ? contribution.venueName : "";
  const scopedDistrict = target.includeVenue ? contribution.district : "";
  const scopedStoreType = target.includeStoreType ?
    contribution.storeType :
    "unknown";
  const canonicalUnit = contribution.baseUnit || contribution.unit;
  const category = contribution.category || (current && current.category) || "";
  const volatilityTier = contribution.volatilityTier || (current && current.volatilityTier) || "medium";
  const referenceGrams = contribution.referenceGrams || (current && current.referenceGrams) || null;

  return {
    id: target.id || (current && current.id) || "",
    ingredientId: contribution.ingredientId,
    ingredient: contribution.ingredient,
    category,
    region: contribution.region,
    city: scopedCity,
    district: scopedDistrict,
    subdistrict: "",
    venueId: scopedVenueId,
    venueName: scopedVenueName,
    volatilityTier,
    referenceGrams,
    regionKey: contribution.regionKey,
    cityKey: scopedCityKey,
    locationKey: locationKey({
      region: contribution.region,
      city: scopedCity,
      venueId: scopedVenueId,
      storeType: scopedStoreType,
    }),
    storeType: scopedStoreType,
    price: nextAverage,
    averagePrice: nextAverage,
    minPrice: Math.min(currentMin, effectivePrice),
    maxPrice: Math.max(currentMax, effectivePrice),
    lastPrice: effectivePrice,
    unit: canonicalUnit,
    unitKey: normalizedIdPart(canonicalUnit),
    unitFamily: contribution.unitFamily,
    currency: contribution.currency,
    sampleCount: nextSampleCount,
    confidence,
    provenanceSource: isReceipt ? "verified_receipt_scan" : "community_price_contribution",
    provenanceKind: isReceipt ? "receipt_verified" : "user_confirmed",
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
  normalizeUnitFamily,
  canonicalBaseUnit,
  toBaseUnitFactor,
  normalizedIdPart,
  priceIndexDocId,
  safeString,
};
