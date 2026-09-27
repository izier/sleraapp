/**
 * Slera Food Intelligence - Unified Grounded Ingredients & Prices Engine (v3.0)
 * 
 * Unified Architecture:
 * 1. Canonical Ingredients Catalog (`scripts/data/canonical_100_ingredients.json`)
 * 2. Regional Benchmark Profiles (`scripts/data/regions/*.json`)
 * 3. Physical Venue Registries (`scripts/data/venues/*.json`)
 * 
 * Manages 3 Core Firestore Collections:
 * - `ingredients`: Canonical ingredients knowledge graph (Yield, Shrinkage, Shelf-life, Badan Pangan)
 * - `products`: FMCG branded SKUs with EAN-13 barcodes & brand tiering
 * - `ingredient_price_index`: 4-tier benchmark documents (Venue, City, City Wholesale, Provincial)
 * 
 * Supports:
 * - Direct Firestore REST API batch writer (uses active Firebase CLI login token or service account)
 * - Built-in Dart pantry alias synchronization (`--sync-dart`)
 * - In-memory generation with zero disk clutter (no 129MB bloat)
 * 
 * Usage:
 *   node scripts/seed_indonesian_prices.js --dry-run
 *   node scripts/seed_indonesian_prices.js --commit
 *   node scripts/seed_indonesian_prices.js --commit --collection=ingredients
 *   node scripts/seed_indonesian_prices.js --commit --collection=products
 *   node scripts/seed_indonesian_prices.js --commit --collection=prices
 *   node scripts/seed_indonesian_prices.js --sync-dart
 */

const fs = require('fs');
const path = require('path');

// -----------------------------------------------------------------------------
// 1. Data Ingestion
// -----------------------------------------------------------------------------
const CATALOG_PATH = path.join(__dirname, 'data', 'canonical_100_ingredients.json');
const CANONICAL_CATALOG = JSON.parse(fs.readFileSync(CATALOG_PATH, 'utf8'));

const REGIONS_DIR = path.join(__dirname, 'data', 'regions');
const REGIONAL_PROFILES = fs.readdirSync(REGIONS_DIR)
  .filter(file => file.endsWith('.json'))
  .map(file => JSON.parse(fs.readFileSync(path.join(REGIONS_DIR, file), 'utf8')));

const VENUES_DIR = path.join(__dirname, 'data', 'venues');
const VENUE_REGISTRIES = fs.readdirSync(VENUES_DIR)
  .filter(file => file.endsWith('.json'))
  .map(file => JSON.parse(fs.readFileSync(path.join(VENUES_DIR, file), 'utf8')));

const PLACE_TAG_DESCRIPTIONS = {
  BEST_BULK: 'Paling Murah / Grosir',
  DAILY_FRESH: 'Segar / Panen Harian',
  CONSISTENT_QUALITY: 'Kualitas Bersih Terjamin',
  CONVENIENCE: 'Dekat / Buka 24 Jam',
  QUICK_DELIVERY: 'Antar Cepat / Online',
};

// -----------------------------------------------------------------------------
// 2. Helpers & Normalizers
// -----------------------------------------------------------------------------
function resolveVenueMultiplier(storeTypeMultipliers, venueType, itemCategory) {
  if (!storeTypeMultipliers || !storeTypeMultipliers[venueType]) return 1.0;
  const config = storeTypeMultipliers[venueType];
  if (typeof config === 'number') return config;

  let group = 'packaged';
  if (['proteins', 'dairy_eggs'].includes(itemCategory)) {
    group = 'meat';
  } else if (['aromatics', 'chilies', 'vegetables', 'fruits'].includes(itemCategory)) {
    group = 'produce';
  }
  return config[group] || config.packaged || 1.0;
}

function resolveConfidence(volatilityTier) {
  switch (volatilityTier) {
    case 'high':
      return 'provisional_seed';
    case 'medium':
      return 'medium';
    case 'low':
      return 'verified_seed';
    default:
      return 'medium';
  }
}

function buildSearchTokens(item) {
  const tokens = new Set();
  if (item.ingredientId) tokens.add(item.ingredientId.toLowerCase().replace(/_/g, ' '));
  if (item.name?.id) tokens.add(item.name.id.toLowerCase());
  if (item.name?.en) tokens.add(item.name.en.toLowerCase());

  if (item.synonyms) {
    if (Array.isArray(item.synonyms.id)) {
      item.synonyms.id.forEach(s => tokens.add(s.toLowerCase()));
    }
    if (Array.isArray(item.synonyms.en)) {
      item.synonyms.en.forEach(s => tokens.add(s.toLowerCase()));
    }
  }

  return Array.from(tokens);
}

function buildPlaceRecommendations(item, benchmark, venues) {
  const recs = [];
  const category = item.category;

  // Traditional Market (produce, meat, aromatics)
  if (['aromatics', 'chilies', 'proteins', 'tofu_tempeh', 'vegetables'].includes(category)) {
    const tradVenues = venues.filter(v => v.venueType === 'traditional_market');
    if (tradVenues.length > 0) {
      recs.push({
        storeType: 'traditional_market',
        typicalPrice: Math.round(benchmark.minPrice * 1.03),
        tagCode: 'BEST_BULK',
        tag: PLACE_TAG_DESCRIPTIONS.BEST_BULK,
        examples: tradVenues.map(v => v.venueName),
      });
    }
  }

  // Supermarket
  const superVenues = venues.filter(v => v.venueType === 'supermarket');
  if (superVenues.length > 0) {
    recs.push({
      storeType: 'supermarket',
      typicalPrice: benchmark.averagePrice,
      tagCode: 'CONSISTENT_QUALITY',
      tag: PLACE_TAG_DESCRIPTIONS.CONSISTENT_QUALITY,
      examples: superVenues.map(v => v.venueName),
    });
  }

  // Minimarket (staples, seasonings, packaged)
  if (['staples', 'seasonings', 'packaged'].includes(category)) {
    const miniVenues = venues.filter(v => v.venueType === 'minimarket');
    if (miniVenues.length > 0) {
      recs.push({
        storeType: 'minimarket',
        typicalPrice: Math.round(benchmark.averagePrice * 1.03),
        tagCode: 'CONVENIENCE',
        tag: PLACE_TAG_DESCRIPTIONS.CONVENIENCE,
        examples: miniVenues.map(v => v.venueName),
      });
    }
  }

  // Online Quick-Commerce
  const onlineVenues = venues.filter(v => v.venueType === 'online');
  if (onlineVenues.length > 0) {
    recs.push({
      storeType: 'online',
      typicalPrice: Math.round(benchmark.averagePrice * 1.06),
      tagCode: 'QUICK_DELIVERY',
      tag: PLACE_TAG_DESCRIPTIONS.QUICK_DELIVERY,
      examples: onlineVenues.map(v => v.venueName),
    });
  }

  return recs;
}

// -----------------------------------------------------------------------------
// 3. Document Generators
// -----------------------------------------------------------------------------

/**
 * Generates documents for the 'ingredients' collection (220 canonical items).
 */
function generateIngredientsDocuments() {
  const now = new Date().toISOString();
  return CANONICAL_CATALOG.map(item => {
    const aliasSet = new Set();
    aliasSet.add(item.ingredientId.toLowerCase());
    if (item.name?.id) aliasSet.add(item.name.id.toLowerCase());
    if (item.name?.en) aliasSet.add(item.name.en.toLowerCase());
    if (item.synonyms?.id) item.synonyms.id.forEach(s => aliasSet.add(s.toLowerCase()));
    if (item.synonyms?.en) item.synonyms.en.forEach(s => aliasSet.add(s.toLowerCase()));

    return {
      id: item.ingredientId,
      ingredientId: item.ingredientId,
      name: item.name.id,
      englishName: item.name.en,
      botanicalVariant: item.botanicalVariant || null,
      category: item.category,
      baseUnit: item.baseUnit,
      referenceGrams: item.referenceGrams || null,
      volatilityTier: item.volatilityTier,
      synonyms: item.synonyms || { id: [], en: [] },
      aliases: Array.from(aliasSet),
      searchTokens: buildSearchTokens(item),
      edibleYieldPercent: item.edibleYieldPercent || null,
      cookingLossPercent: item.cookingLossPercent ?? null,
      shelfLifeDays: item.shelfLifeDays || null,
      isBadanPanganStrategic: Boolean(item.badanPangan?.isStrategic),
      badanPangan: item.badanPangan || null,
      skus: item.skus || [],
      provenanceSource: 'canonical_catalog_v3',
      trustLevel: 'verified_canonical',
      updatedAt: now,
    };
  });
}

/**
 * Generates documents for the 'products' collection (FMCG Branded SKUs).
 */
function generateProductsDocuments() {
  const now = new Date().toISOString();
  const products = [];

  for (const item of CANONICAL_CATALOG) {
    if (!Array.isArray(item.skus)) continue;

    for (const sku of item.skus) {
      const displayName = sku.productName || sku.skuName;
      if (!displayName) continue;

      const packageSize = sku.packageKg ? `${sku.packageKg}kg`
        : (sku.packageMl ? `${sku.packageMl}ml`
        : (sku.packageGrams ? `${sku.packageGrams}g`
        : (sku.packageG ? `${sku.packageG}g` : null)));

      const packageGrams = sku.packageGrams
        || sku.packageG
        || (sku.packageKg ? sku.packageKg * 1000 : null);

      products.push({
        id: sku.skuId,
        productId: sku.skuId,
        name: displayName.toLowerCase().trim(),
        displayName: displayName,
        brand: sku.brand,
        brandTier: sku.tier || sku.brandTier || 'value',
        ingredientId: item.ingredientId,
        barcode: sku.ean13 || sku.barcode || null,
        packageSize: packageSize,
        packageGrams: packageGrams,
        storePosAliases: sku.storePosAliases || {},
        pricingMatrix: sku.pricingMatrix || {},
        moderationStatus: 'accepted',
        generated: false,
        updatedAt: now,
      });
    }
  }

  return products;
}

/**
 * Generates 4-tier benchmark documents for 'ingredient_price_index' (51,700 items).
 */
function generatePriceDocuments() {
  const documents = [];
  const provincialDocIds = new Set();
  const now = new Date().toISOString();

  for (const regionProfile of REGIONAL_PROFILES) {
    const { region, regionName, city, cityName, currency, benchmarks, storeTypeMultipliers } = regionProfile;

    const matchingVenueReg = VENUE_REGISTRIES.find(
      vr => vr.region === region && vr.city === city
    );
    const venues = matchingVenueReg ? matchingVenueReg.venues : [];

    for (const item of CANONICAL_CATALOG) {
      const benchmark = benchmarks[item.ingredientId];
      if (!benchmark) continue;

      const confidence = resolveConfidence(item.volatilityTier);
      const placeRecs = buildPlaceRecommendations(item, benchmark, venues);
      const synonyms = item.synonyms || { id: [], en: [] };
      const searchTokens = buildSearchTokens(item);

      // Tier 3: Provincial Baseline Document (deduplicated across cities)
      const provincialDocId = `${region}_${item.ingredientId}`;
      if (!provincialDocIds.has(provincialDocId)) {
        provincialDocIds.add(provincialDocId);
        documents.push({
          id: provincialDocId,
          ingredientId: item.ingredientId,
          ingredient: item.name.id,
          englishName: item.name.en,
          botanicalVariant: item.botanicalVariant || null,
          category: item.category,
          region: region,
          regionName: regionName || null,
          storeType: benchmark.recommendedStoreType || 'unknown',
          averagePrice: benchmark.averagePrice,
          minPrice: benchmark.minPrice,
          maxPrice: benchmark.maxPrice,
          unit: item.baseUnit,
          referenceGrams: item.referenceGrams || null,
          currency: currency,
          sampleCount: 1,
          confidence: confidence,
          volatilityTier: item.volatilityTier,
          edibleYieldPercent: item.edibleYieldPercent || null,
          cookingLossPercent: item.cookingLossPercent ?? null,
          shelfLifeDays: item.shelfLifeDays || null,
          isBadanPanganStrategic: Boolean(item.badanPangan?.isStrategic),
          commodityCode: item.badanPangan?.commodityCode || null,
          hetPrice: item.badanPangan?.hetPriceEstimate || null,
          provenanceSource: 'grounded_ai_seed_v2',
          provenanceKind: 'ai_grounded_benchmark',
          trustLevel: 'verified_seed',
          generated: false,
          updatedAt: now,
          synonyms: synonyms,
          searchTokens: searchTokens,
          placeRecommendations: placeRecs,
          skus: item.skus || [],
        });
      }

      // Tier 2: City General Benchmark Document
      const cityDocId = `${region}_${city}_${item.ingredientId}`;
      documents.push({
        id: cityDocId,
        ingredientId: item.ingredientId,
        ingredient: item.name.id,
        englishName: item.name.en,
        botanicalVariant: item.botanicalVariant || null,
        category: item.category,
        region: region,
        regionName: regionName || null,
        city: city,
        cityName: cityName || null,
        storeType: benchmark.recommendedStoreType || 'unknown',
        averagePrice: benchmark.averagePrice,
        minPrice: benchmark.minPrice,
        maxPrice: benchmark.maxPrice,
        unit: item.baseUnit,
        referenceGrams: item.referenceGrams || null,
        currency: currency,
        sampleCount: 1,
        confidence: confidence,
        volatilityTier: item.volatilityTier,
        edibleYieldPercent: item.edibleYieldPercent || null,
        cookingLossPercent: item.cookingLossPercent ?? null,
        shelfLifeDays: item.shelfLifeDays || null,
        isBadanPanganStrategic: Boolean(item.badanPangan?.isStrategic),
        commodityCode: item.badanPangan?.commodityCode || null,
        hetPrice: item.badanPangan?.hetPriceEstimate || null,
        provenanceSource: 'grounded_ai_seed_v2',
        provenanceKind: 'ai_grounded_benchmark',
        trustLevel: 'verified_seed',
        generated: false,
        updatedAt: now,
        synonyms: synonyms,
        searchTokens: searchTokens,
        placeRecommendations: placeRecs,
        skus: item.skus || [],
      });

      // Tier 2c: City Wholesale Price Benchmark Document
      const wholesaleDocId = `${region}_${city}_wholesale_${item.ingredientId}`;
      const wholesaleAvg = Math.round(benchmark.minPrice * 0.94);
      const wholesaleMin = Math.round(benchmark.minPrice * 0.88);
      const wholesaleMax = Math.round(benchmark.minPrice * 0.98);

      documents.push({
        id: wholesaleDocId,
        ingredientId: item.ingredientId,
        ingredient: item.name.id,
        englishName: item.name.en,
        botanicalVariant: item.botanicalVariant || null,
        category: item.category,
        region: region,
        regionName: regionName || null,
        city: city,
        cityName: cityName || null,
        venueName: `Pasar Induk & Grosir ${cityName || city}`,
        venueType: 'wholesale_market',
        storeType: 'wholesale',
        averagePrice: wholesaleAvg,
        minPrice: wholesaleMin,
        maxPrice: wholesaleMax,
        unit: item.baseUnit,
        referenceGrams: item.referenceGrams || null,
        currency: currency,
        sampleCount: 1,
        confidence: confidence,
        volatilityTier: item.volatilityTier,
        edibleYieldPercent: item.edibleYieldPercent || null,
        cookingLossPercent: item.cookingLossPercent ?? null,
        shelfLifeDays: item.shelfLifeDays || null,
        isBadanPanganStrategic: Boolean(item.badanPangan?.isStrategic),
        commodityCode: item.badanPangan?.commodityCode || null,
        hetPrice: item.badanPangan?.hetPriceEstimate || null,
        provenanceSource: 'grounded_ai_seed_v2',
        provenanceKind: 'wholesale_benchmark',
        trustLevel: 'verified_seed',
        generated: false,
        updatedAt: now,
        synonyms: synonyms,
        searchTokens: searchTokens,
        skus: item.skus || [],
      });

      // Tier 1: Venue-Specific Documents
      for (const venue of venues) {
        const venueSlug = venue.venueName.toLowerCase().replace(/[^a-z0-9]/g, '_').replace(/_+/g, '_').replace(/^_|_$/g, '');
        const venueDocId = `${region}_${city}_${venueSlug}_${item.ingredientId}`;
        const multiplier = resolveVenueMultiplier(storeTypeMultipliers, venue.venueType, item.category);
        const venueAvgPrice = Math.round(benchmark.averagePrice * multiplier);
        const venueMinPrice = Math.round(benchmark.minPrice * multiplier);
        const venueMaxPrice = Math.round(benchmark.maxPrice * multiplier);

        documents.push({
          id: venueDocId,
          ingredientId: item.ingredientId,
          ingredient: item.name.id,
          englishName: item.name.en,
          botanicalVariant: item.botanicalVariant || null,
          category: item.category,
          region: region,
          regionName: regionName || null,
          city: city,
          cityName: cityName || null,
          venueName: venue.venueName,
          venueType: venue.venueType,
          storeType: venue.venueType,
          averagePrice: venueAvgPrice,
          minPrice: venueMinPrice,
          maxPrice: venueMaxPrice,
          unit: item.baseUnit,
          referenceGrams: item.referenceGrams || null,
          currency: currency,
          sampleCount: 1,
          confidence: confidence,
          volatilityTier: item.volatilityTier,
          edibleYieldPercent: item.edibleYieldPercent || null,
          cookingLossPercent: item.cookingLossPercent ?? null,
          shelfLifeDays: item.shelfLifeDays || null,
          isBadanPanganStrategic: Boolean(item.badanPangan?.isStrategic),
          commodityCode: item.badanPangan?.commodityCode || null,
          hetPrice: item.badanPangan?.hetPriceEstimate || null,
          provenanceSource: 'grounded_ai_seed_v2',
          provenanceKind: 'ai_grounded_benchmark',
          trustLevel: 'verified_seed',
          generated: false,
          updatedAt: now,
          synonyms: synonyms,
          searchTokens: searchTokens,
          skus: item.skus || [],
        });
      }
    }
  }

  return documents;
}

// Backwards compatibility alias
const generateFirestoreDocuments = generatePriceDocuments;

// -----------------------------------------------------------------------------
// 4. Pantry Dart Synchronizer
// -----------------------------------------------------------------------------
function syncPantryAliasesToDart() {
  const pantryPath = path.join(__dirname, '..', 'lib', 'features', 'pantry', 'domain', 'services', 'pantry_ingredient.dart');
  if (!fs.existsSync(pantryPath)) {
    console.warn(`[WARN] pantry_ingredient.dart not found at ${pantryPath}`);
    return;
  }

  const content = fs.readFileSync(pantryPath, 'utf8');
  const startMarker = '  static const Map<String, String> _aliases = {';
  const startIdx = content.indexOf(startMarker);
  const endIdx = content.lastIndexOf('  };');

  if (startIdx === -1 || endIdx === -1) {
    console.error('[ERROR] _aliases marker not found in pantry_ingredient.dart!');
    return;
  }

  const before = content.substring(0, startIdx + startMarker.length);
  const existingBlock = content.substring(startIdx + startMarker.length, endIdx);
  const after = content.substring(endIdx);

  const regex = /'([^']+)':\s*'([^']+)'/g;
  let match;
  const existingKeys = new Set();
  while ((match = regex.exec(existingBlock)) !== null) {
    existingKeys.add(match[1].toLowerCase().trim());
  }

  const newEntries = [];
  let newCount = 0;

  for (const item of CANONICAL_CATALOG) {
    const targetId = item.ingredientId;
    const syns = [
      ...(item.synonyms?.en || []),
      ...(item.synonyms?.id || [])
    ];
    for (const s of syns) {
      const clean = s.toLowerCase().trim();
      if (clean && !existingKeys.has(clean)) {
        existingKeys.add(clean);
        const escaped = clean.replace(/'/g, "\\'");
        newEntries.push(`    '${escaped}': '${targetId}',`);
        newCount++;
      }
    }
  }

  if (newCount > 0) {
    const newBlock = existingBlock.trimEnd() + '\n\n    // --- Catalog Multilingual Synonyms (Auto-Synchronized) ---\n' + newEntries.join('\n') + '\n';
    fs.writeFileSync(pantryPath, before + newBlock + after, 'utf8');
    console.log(`[SYNC] Added ${newCount} new aliases to pantry_ingredient.dart! Total: ${existingKeys.size}`);
  } else {
    console.log(`[SYNC] pantry_ingredient.dart is already 100% up to date with catalog (${existingKeys.size} aliases).`);
  }
}

// -----------------------------------------------------------------------------
// 5. Direct Firestore REST Client
// -----------------------------------------------------------------------------
function getFirebaseCredentials() {
  if (process.env.FIRESTORE_ACCESS_TOKEN) {
    return {
      token: process.env.FIRESTORE_ACCESS_TOKEN,
      projectId: process.env.FIREBASE_PROJECT_ID || 'sleraapp',
    };
  }

  const userProfile = process.env.USERPROFILE || process.env.HOME || '';
  const candidates = [
    path.join(userProfile, '.config', 'configstore', 'firebase-tools.json'),
    path.join(process.env.APPDATA || '', 'configstore', 'firebase-tools.json'),
  ];

  for (const p of candidates) {
    if (fs.existsSync(p)) {
      try {
        let conf = JSON.parse(fs.readFileSync(p, 'utf8'));
        if (conf.tokens && conf.tokens.expires_at && conf.tokens.expires_at <= Date.now() + 60000) {
          try {
            const { execSync } = require('child_process');
            execSync('npx.cmd -y firebase-tools@latest projects:list', { stdio: 'ignore' });
            conf = JSON.parse(fs.readFileSync(p, 'utf8'));
          } catch (_) {}
        }
        if (conf.tokens && conf.tokens.access_token) {
          return {
            token: conf.tokens.access_token,
            projectId: 'sleraapp',
          };
        }
      } catch (_) {}
    }
  }

  return null;
}

function toFirestoreValue(val) {
  if (val === null || val === undefined) return { nullValue: null };
  if (typeof val === 'boolean') return { booleanValue: val };
  if (typeof val === 'number') {
    if (isNaN(val) || !isFinite(val)) return { nullValue: null };
    if (Number.isInteger(val)) return { integerValue: String(val) };
    return { doubleValue: val };
  }
  if (typeof val === 'string') return { stringValue: val };
  if (Array.isArray(val)) {
    return { arrayValue: { values: val.map(toFirestoreValue) } };
  }
  if (typeof val === 'object') {
    const fields = {};
    for (const [k, v] of Object.entries(val)) {
      if (v !== undefined) fields[k] = toFirestoreValue(v);
    }
    return { mapValue: { fields } };
  }
  return { stringValue: String(val) };
}

async function commitBatchWithRetry(writes, projectId, token, maxRetries = 3) {
  const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:commit`;

  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      const res = await fetch(url, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ writes }),
      });

      if (res.ok) {
        return true;
      }

      const errText = await res.text();
      if (attempt === maxRetries) {
        throw new Error(`Batch commit failed (HTTP ${res.status}): ${errText}`);
      }

      // Exponential backoff
      await new Promise(r => setTimeout(r, attempt * 1200));
    } catch (err) {
      if (attempt === maxRetries) throw err;
      await new Promise(r => setTimeout(r, attempt * 1200));
    }
  }
}

async function uploadCollectionViaRest({ collectionName, documents, projectId, token, batchSize = 350, concurrency = 4 }) {
  console.log(`\n[UPLOAD] Seeding collection '${collectionName}' (${documents.length} documents)...`);
  const startTime = Date.now();

  const batches = [];
  for (let i = 0; i < documents.length; i += batchSize) {
    const chunk = documents.slice(i, i + batchSize);
    const writes = chunk.map(doc => {
      const docFields = {};
      for (const [key, val] of Object.entries(doc)) {
        if (key !== 'id') {
          docFields[key] = toFirestoreValue(val);
        }
      }
      return {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/${collectionName}/${doc.id}`,
          fields: docFields,
        },
      };
    });
    batches.push(writes);
  }

  let completedBatches = 0;
  let totalDocsWritten = 0;

  // Process batches with controlled concurrency
  for (let i = 0; i < batches.length; i += concurrency) {
    const currentQueue = batches.slice(i, i + concurrency);
    await Promise.all(
      currentQueue.map(async (writes) => {
        await commitBatchWithRetry(writes, projectId, token);
        completedBatches++;
        totalDocsWritten += writes.length;
        const pct = ((totalDocsWritten / documents.length) * 100).toFixed(1);
        const elapsedSec = ((Date.now() - startTime) / 1000).toFixed(1);
        process.stdout.write(`\r  Progress: ${totalDocsWritten}/${documents.length} docs (${pct}%) [Batch ${completedBatches}/${batches.length}] [${elapsedSec}s]`);
      })
    );
  }

  const totalTime = ((Date.now() - startTime) / 1000).toFixed(2);
  console.log(`\n  [SUCCESS] Finished '${collectionName}': ${documents.length} docs committed in ${totalTime}s.`);
}

// -----------------------------------------------------------------------------
// 6. Master Entry Point
// -----------------------------------------------------------------------------
async function main() {
  const args = process.argv.slice(2);
  const isCommit = args.includes('--commit');
  const isDryRun = !isCommit || args.includes('--dry-run');
  const isSyncDart = args.includes('--sync-dart');
  const isExportJson = args.includes('--export-json');

  const collArg = args.find(a => a.startsWith('--collection='));
  const targetColl = collArg ? collArg.split('=')[1].toLowerCase() : 'all';

  console.log('====================================================================');
  console.log('Slera Food Intelligence - Grounded Data & Price Engine (v3.0)');
  console.log('====================================================================');
  console.log(`Canonical Catalog Loaded : ${CANONICAL_CATALOG.length} ingredients`);
  console.log(`Regional Profiles Loaded : ${REGIONAL_PROFILES.length} regions`);
  const totalVenues = VENUE_REGISTRIES.reduce((acc, vr) => acc + vr.venues.length, 0);
  console.log(`Venues Registered Total  : ${totalVenues} venues`);
  console.log(`Target Collection        : ${targetColl.toUpperCase()}`);
  console.log(`Execution Mode           : ${isCommit ? 'LIVE COMMIT TO FIRESTORE' : 'DRY RUN (Inspection Only)'}`);

  // 1. Generate Documents
  const ingredientsDocs = generateIngredientsDocuments();
  const productsDocs = generateProductsDocuments();
  const priceDocs = generatePriceDocuments();

  console.log('\n--- Documents Generated in Memory ---');
  console.log(`  1. 'ingredients'           : ${ingredientsDocs.length} canonical documents`);
  console.log(`  2. 'products'              : ${productsDocs.length} FMCG branded SKU documents`);
  console.log(`  3. 'ingredient_price_index': ${priceDocs.length} multi-tier pricing documents`);
  console.log(`  TOTAL DATASET              : ${ingredientsDocs.length + productsDocs.length + priceDocs.length} documents`);

  // 2. Perform Dart Alias Sync if requested
  if (isSyncDart) {
    console.log('\n--- Syncing Pantry Aliases to Dart ---');
    syncPantryAliasesToDart();
  }

  // 3. Export JSON if explicitly requested (prevents accidental 129MB bloat)
  if (isExportJson) {
    const exportPath = path.join(__dirname, 'seed_indonesian_prices.json');
    fs.writeFileSync(exportPath, JSON.stringify(priceDocs, null, 2), 'utf8');
    console.log(`\n[EXPORT] Saved price index documents to: ${exportPath}`);
  }

  // 4. Inspect Sample Documents
  console.log('\n--- Sample 1: Canonical Ingredient Document (Shallot) ---');
  const shallotDoc = ingredientsDocs.find(d => d.id === 'shallot');
  console.log(JSON.stringify({
    id: shallotDoc.id,
    name: shallotDoc.name,
    category: shallotDoc.category,
    edibleYieldPercent: shallotDoc.edibleYieldPercent,
    shelfLifeDays: shallotDoc.shelfLifeDays,
    badanPangan: shallotDoc.badanPangan,
    aliasesCount: shallotDoc.aliases.length,
  }, null, 2));

  console.log('\n--- Sample 2: FMCG Branded SKU Document (Bimoli) ---');
  const bimoliDoc = productsDocs.find(d => d.brand === 'Bimoli') || productsDocs[0];
  console.log(JSON.stringify(bimoliDoc, null, 2));

  console.log('\n--- Sample 3: Surabaya Wholesale Benchmark (Chicken Egg) ---');
  const wholesaleSample = priceDocs.find(d => d.id === 'id_jawa_timur_surabaya_wholesale_chicken_egg');
  if (wholesaleSample) {
    console.log(JSON.stringify({
      id: wholesaleSample.id,
      venueName: wholesaleSample.venueName,
      averagePrice: wholesaleSample.averagePrice,
      storeType: wholesaleSample.storeType,
    }, null, 2));
  }

  if (isDryRun) {
    console.log('\n====================================================================');
    console.log('[INFO] Dry-run complete. No writes committed to Firestore.');
    console.log('To upload ALL food data to live Firestore, run:');
    console.log('  node scripts/seed_indonesian_prices.js --commit');
    console.log('\nTo upload selectively:');
    console.log('  node scripts/seed_indonesian_prices.js --commit --collection=ingredients');
    console.log('  node scripts/seed_indonesian_prices.js --commit --collection=products');
    console.log('  node scripts/seed_indonesian_prices.js --commit --collection=prices');
    console.log('====================================================================\n');
    return;
  }

  // 5. Commit to Live Firestore via REST API
  const creds = getFirebaseCredentials();
  if (!creds || !creds.token) {
    console.error('\n[FATAL ERROR] No Firebase credentials found!');
    console.error('Please run `npx firebase-tools login` or set FIRESTORE_ACCESS_TOKEN.');
    process.exit(1);
  }

  console.log(`\n[AUTH] Authenticated via Firebase CLI credentials for project '${creds.projectId}'.`);

  if (targetColl === 'all' || targetColl === 'ingredients') {
    await uploadCollectionViaRest({
      collectionName: 'ingredients',
      documents: ingredientsDocs,
      projectId: creds.projectId,
      token: creds.token,
    });
  }

  if (targetColl === 'all' || targetColl === 'products') {
    await uploadCollectionViaRest({
      collectionName: 'products',
      documents: productsDocs,
      projectId: creds.projectId,
      token: creds.token,
    });
  }

  if (targetColl === 'all' || targetColl === 'prices') {
    await uploadCollectionViaRest({
      collectionName: 'ingredient_price_index',
      documents: priceDocs,
      projectId: creds.projectId,
      token: creds.token,
    });
  }

  console.log('\n====================================================================');
  console.log('[SUCCESS] All requested food data collections uploaded to Firestore!');
  console.log('====================================================================\n');
}

if (require.main === module) {
  main().catch(err => {
    console.error('\n[FATAL ERROR]', err);
    process.exit(1);
  });
}

module.exports = {
  CANONICAL_CATALOG,
  REGIONAL_PROFILES,
  VENUE_REGISTRIES,
  generateIngredientsDocuments,
  generateProductsDocuments,
  generatePriceDocuments,
  generateFirestoreDocuments,
  syncPantryAliasesToDart,
  uploadCollectionViaRest,
};
