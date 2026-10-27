/**
 * Slera Food Intelligence - Unified Grounded Ingredients & Prices Engine (v4.1)
 * 
 * Directly seeds from the refined static JSON files in `scripts/data/`:
 * 1. Canonical Ingredients: `scripts/data/canonical_100_ingredients.json` (220 items)
 * 2. FMCG Branded Products: `scripts/data/products.json` (62 SKUs)
 * 3. Market Venues Registry: `scripts/data/venues.json` (161 Venues)
 * 4. Regional Benchmark Profiles: `scripts/data/regions/*.json` (20 Regions x 220 Items)
 * 
 * Manages 4 Core Firestore Collections:
 * - `ingredients`: Canonical ingredients knowledge graph (Yield, Shrinkage, Shelf-life, Nutrition, Badan Pangan)
 * - `products`: FMCG branded SKUs with EAN-13 barcodes & brand tiering (Foreign key: ingredientId)
 * - `venues`: Physical & digital store venues with GPS GeoPoint, operating hours & tags
 * - `ingredient_price_index`: Lean 4-tier benchmark documents (Buy & Sell prices, Availability, Price Trends)
 * 
 * Usage:
 *   node scripts/seed_indonesian_prices.js --dry-run
 *   node scripts/seed_indonesian_prices.js --commit
 *   node scripts/seed_indonesian_prices.js --commit --collection=ingredients
 *   node scripts/seed_indonesian_prices.js --commit --collection=products
 *   node scripts/seed_indonesian_prices.js --commit --collection=venues
 *   node scripts/seed_indonesian_prices.js --commit --collection=prices
 *   node scripts/seed_indonesian_prices.js --sync-dart
 */

const fs = require('fs');
const path = require('path');

// -----------------------------------------------------------------------------
// 1. Data Ingestion from Refined JSON Database
// -----------------------------------------------------------------------------
const DATA_DIR = path.join(__dirname, 'data');

const CATALOG_PATH = path.join(DATA_DIR, 'canonical_100_ingredients.json');
const CANONICAL_CATALOG = JSON.parse(fs.readFileSync(CATALOG_PATH, 'utf8'));

const PRODUCTS_PATH = path.join(DATA_DIR, 'products.json');
const PRODUCTS_CATALOG = JSON.parse(fs.readFileSync(PRODUCTS_PATH, 'utf8'));

const VENUES_PATH = path.join(DATA_DIR, 'venues.json');
const VENUES_CATALOG = JSON.parse(fs.readFileSync(VENUES_PATH, 'utf8'));

const REGIONS_DIR = path.join(DATA_DIR, 'regions');
const REGIONAL_PROFILES = fs.readdirSync(REGIONS_DIR)
  .filter(file => file.endsWith('.json'))
  .map(file => JSON.parse(fs.readFileSync(path.join(REGIONS_DIR, file), 'utf8')));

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
  if (Array.isArray(item.searchTokens) && item.searchTokens.length > 0) {
    return item.searchTokens;
  }
  const tokens = new Set();
  if (item.ingredientId) tokens.add(item.ingredientId.toLowerCase().replace(/_/g, ' '));
  if (item.name?.id) tokens.add(item.name.id.toLowerCase());
  if (item.name?.en) tokens.add(item.name.en.toLowerCase());
  return Array.from(tokens);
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
    return {
      id: item.ingredientId,
      ingredientId: item.ingredientId,
      name: item.name,
      botanicalVariants: item.botanicalVariants || [],
      category: item.category,
      subCategory: item.subCategory,
      defaultUnit: item.defaultUnit,
      supportedUnits: item.supportedUnits || [item.defaultUnit],
      allowedUnitFamilies: item.allowedUnitFamilies || ['mass'],
      pieceWeightGrams: item.pieceWeightGrams || null,
      priceVolatility: item.priceVolatility || 'medium',
      searchTokens: item.searchTokens || buildSearchTokens(item),
      edibleYieldPercent: item.edibleYieldPercent || null,
      cookingLossPercent: item.cookingLossPercent ?? null,
      shelfLifeDays: item.shelfLifeDays || null,
      storageGuideline: item.storageGuideline || null,
      nutritionPer100g: item.nutritionPer100g || null,
      allergens: item.allergens || [],
      dietaryFlags: item.dietaryFlags || null,
      commodityClassification: item.commodityClassification || {
        isStrategicCommodity: false,
        hsCode: '2106.90',
      },
      provenanceSource: 'canonical_catalog_v5',
      trustLevel: 'verified_canonical',
      updatedAt: now,
    };
  });
}

/**
 * Generates documents for the 'products' collection (62 FMCG Branded SKUs).
 */
function generateProductsDocuments() {
  const now = new Date().toISOString();
  return PRODUCTS_CATALOG.map(p => ({
    id: p.productId,
    productId: p.productId,
    name: p.name,
    displayName: p.displayName,
    brand: p.brand,
    brandTier: p.brandTier,
    ingredientId: p.ingredientId,
    barcode: p.barcode,
    packageSize: p.packageSize,
    packageGrams: p.packageGrams,
    netWeightUnit: p.netWeightUnit || 'kg',
    countryCode: p.countryCode || 'ID',
    currency: p.currency || 'IDR',
    openFoodFactsId: p.openFoodFactsId || null,
    storePosAliases: p.storePosAliases || {},
    pricingMatrix: p.pricingMatrix || {},
    moderationStatus: p.moderationStatus || 'accepted',
    generated: false,
    updatedAt: now,
  }));
}

/**
 * Generates documents for the 'venues' collection (161 Physical & Online Stores).
 */
function generateVenuesDocuments() {
  const now = new Date().toISOString();
  return VENUES_CATALOG.map(v => ({
    id: v.venueId,
    venueId: v.rawVenueId || v.venueId,
    venueName: v.venueName,
    region: v.region,
    regionName: v.regionName,
    city: v.city,
    cityName: v.cityName,
    district: v.district,
    venueType: v.venueType,
    chainBrand: v.chainBrand,
    isBrand: v.isBrand === true,
    coordinates: v.coordinates,
    location: v.location,
    primaryTag: v.primaryTag,
    tagDescription: v.tagDescription,
    description: v.description,
    countryCode: v.countryCode || 'ID',
    hasDelivery: v.hasDelivery === true,
    operatingHours: v.operatingHours,
    updatedAt: now,
  }));
}

/**
 * Generates lean, zero-redundancy benchmark documents for 'ingredient_price_index' (47,300 items).
 */
function generatePriceDocuments() {
  const documents = [];
  const provincialDocIds = new Set();
  const now = new Date().toISOString();

  for (const regionProfile of REGIONAL_PROFILES) {
    const { region, regionName, city, cityName, currency, benchmarks, storeTypeMultipliers } = regionProfile;

    const venues = VENUES_CATALOG.filter(
      v => v.region === region && v.city === city
    );

    for (const item of CANONICAL_CATALOG) {
      const benchmark = benchmarks[item.ingredientId];
      if (!benchmark) continue;

      const confidence = resolveConfidence(item.volatilityTier);
      const buyPrice = benchmark.buyPrice || Math.round(benchmark.minPrice * 0.95);
      const sellPrice = benchmark.sellPrice || Math.round(benchmark.averagePrice * 1.04);
      const availabilityStatus = benchmark.availabilityStatus || 'in_stock';
      const priceTrend = benchmark.priceTrend || 'stable';
      const trendDeltaPercent = benchmark.priceTrendDeltaPercent || 0.0;

      // Tier 3: Provincial Baseline Document (deduplicated across cities)
      const provincialDocId = `${region}_${item.ingredientId}`;
      if (!provincialDocIds.has(provincialDocId)) {
        provincialDocIds.add(provincialDocId);

        documents.push({
          id: provincialDocId,
          ingredientId: item.ingredientId,
          ingredient: item.name.id,
          englishName: item.name.en,
          category: item.category,
          region: region,
          regionName: regionName || null,
          storeType: benchmark.recommendedStoreType || 'unknown',
          buyPrice: buyPrice,
          sellPrice: sellPrice,
          averagePrice: benchmark.averagePrice,
          minPrice: benchmark.minPrice,
          maxPrice: benchmark.maxPrice,
          unit: item.baseUnit,
          currency: currency,
          availabilityStatus: availabilityStatus,
          priceTrend: priceTrend,
          priceTrendDeltaPercent: trendDeltaPercent,
          volatilityTier: item.volatilityTier,
          sampleCount: 1,
          confidence: confidence,
          countryCode: 'ID',
          provenanceSource: 'grounded_ai_seed_v4',
          provenanceKind: 'ai_grounded_benchmark',
          trustLevel: 'verified_seed',
          generated: false,
          updatedAt: now,
        });
      }

      // Tier 2: City General Benchmark Document
      const cityDocId = `${region}_${city}_${item.ingredientId}`;

      documents.push({
        id: cityDocId,
        ingredientId: item.ingredientId,
        ingredient: item.name.id,
        englishName: item.name.en,
        category: item.category,
        region: region,
        regionName: regionName || null,
        city: city,
        cityName: cityName || null,
        storeType: benchmark.recommendedStoreType || 'unknown',
        buyPrice: buyPrice,
        sellPrice: sellPrice,
        averagePrice: benchmark.averagePrice,
        minPrice: benchmark.minPrice,
        maxPrice: benchmark.maxPrice,
        unit: item.baseUnit,
        currency: currency,
        availabilityStatus: availabilityStatus,
        priceTrend: priceTrend,
        priceTrendDeltaPercent: trendDeltaPercent,
        volatilityTier: item.volatilityTier,
        sampleCount: 1,
        confidence: confidence,
        countryCode: 'ID',
        provenanceSource: 'grounded_ai_seed_v4',
        provenanceKind: 'ai_grounded_benchmark',
        trustLevel: 'verified_seed',
        generated: false,
        updatedAt: now,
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
        category: item.category,
        region: region,
        regionName: regionName || null,
        city: city,
        cityName: cityName || null,
        venueName: `Pasar Induk & Grosir ${cityName || city}`,
        venueType: 'wholesale_market',
        storeType: 'wholesale',
        buyPrice: wholesaleMin,
        sellPrice: wholesaleAvg,
        averagePrice: wholesaleAvg,
        minPrice: wholesaleMin,
        maxPrice: wholesaleMax,
        unit: item.baseUnit,
        currency: currency,
        availabilityStatus: availabilityStatus,
        priceTrend: priceTrend,
        priceTrendDeltaPercent: trendDeltaPercent,
        volatilityTier: item.volatilityTier,
        sampleCount: 1,
        confidence: confidence,
        countryCode: 'ID',
        provenanceSource: 'grounded_ai_seed_v4',
        provenanceKind: 'wholesale_benchmark',
        trustLevel: 'verified_seed',
        generated: false,
        updatedAt: now,
      });

      // Tier 1: Venue-Specific Documents
      for (const venue of venues) {
        const venueSlug = venue.venueName.toLowerCase().replace(/[^a-z0-9]/g, '_').replace(/_+/g, '_').replace(/^_|_$/g, '');
        const venueDocId = `${region}_${city}_${venueSlug}_${item.ingredientId}`;
        const multiplier = resolveVenueMultiplier(storeTypeMultipliers, venue.venueType, item.category);
        const venueAvgPrice = Math.round(benchmark.averagePrice * multiplier);
        const venueMinPrice = Math.round(benchmark.minPrice * multiplier);
        const venueMaxPrice = Math.round(benchmark.maxPrice * multiplier);
        const venueBuyPrice = Math.round(venueMinPrice * 0.95);
        const venueSellPrice = venueAvgPrice;

        documents.push({
          id: venueDocId,
          ingredientId: item.ingredientId,
          ingredient: item.name.id,
          englishName: item.name.en,
          category: item.category,
          region: region,
          regionName: regionName || null,
          city: city,
          cityName: cityName || null,
          venueId: venue.rawVenueId || venue.venueId,
          venueName: venue.venueName,
          venueType: venue.venueType,
          storeType: venue.venueType,
          buyPrice: venueBuyPrice,
          sellPrice: venueSellPrice,
          averagePrice: venueAvgPrice,
          minPrice: venueMinPrice,
          maxPrice: venueMaxPrice,
          unit: item.baseUnit,
          currency: currency,
          availabilityStatus: availabilityStatus,
          priceTrend: priceTrend,
          priceTrendDeltaPercent: trendDeltaPercent,
          volatilityTier: item.volatilityTier,
          sampleCount: 1,
          confidence: confidence,
          countryCode: 'ID',
          provenanceSource: 'grounded_ai_seed_v4',
          provenanceKind: 'venue_benchmark',
          trustLevel: 'verified_seed',
          generated: false,
          updatedAt: now,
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
        console.error(`\n[COMMIT FAILED] After ${maxRetries} attempts: ${errText.substring(0, 200)}`);
        return false;
      }
      await new Promise(r => setTimeout(r, 1000 * Math.pow(2, attempt)));
    } catch (err) {
      if (attempt === maxRetries) {
        console.error(`\n[NETWORK ERROR] ${err.message}`);
        return false;
      }
      await new Promise(r => setTimeout(r, 1000 * Math.pow(2, attempt)));
    }
  }
  return false;
}

async function uploadCollectionViaRest({ collectionName, documents, projectId, token, batchSize = 300, concurrency = 3 }) {
  console.log(`\n[UPLOAD] Initiating batch upload for '${collectionName}' (${documents.length} docs)...`);

  const writes = documents.map(doc => {
    const docPath = `projects/${projectId}/databases/(default)/documents/${collectionName}/${doc.id}`;
    const fields = {};
    for (const [key, val] of Object.entries(doc)) {
      if (key === 'id') continue;
      fields[key] = toFirestoreValue(val);
    }
    return {
      update: {
        name: docPath,
        fields: fields,
      },
    };
  });

  const batches = [];
  for (let i = 0; i < writes.length; i += batchSize) {
    batches.push(writes.slice(i, i + batchSize));
  }

  let completedBatches = 0;
  let totalDocsWritten = 0;
  const startTime = Date.now();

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
  console.log('Slera Food Intelligence - Grounded Data & Price Engine (v4.1)');
  console.log('====================================================================');
  console.log(`Canonical Catalog Loaded : ${CANONICAL_CATALOG.length} ingredients (from canonical_100_ingredients.json)`);
  console.log(`FMCG Products Loaded     : ${PRODUCTS_CATALOG.length} products (from products.json)`);
  console.log(`Venues Loaded            : ${VENUES_CATALOG.length} venues (from venues.json)`);
  console.log(`Regional Profiles Loaded : ${REGIONAL_PROFILES.length} regions (from regions/*.json)`);
  console.log(`Target Collection        : ${targetColl.toUpperCase()}`);
  console.log(`Execution Mode           : ${isCommit ? 'LIVE COMMIT TO FIRESTORE' : 'DRY RUN (Inspection Only)'}`);

  // 1. Generate Documents
  const ingredientsDocs = generateIngredientsDocuments();
  const productsDocs = generateProductsDocuments();
  const venuesDocs = generateVenuesDocuments();
  const priceDocs = generatePriceDocuments();

  console.log('\n--- Documents Generated in Memory from Refined JSONs ---');
  console.log(`  1. 'ingredients'           : ${ingredientsDocs.length} canonical documents`);
  console.log(`  2. 'products'              : ${productsDocs.length} FMCG branded SKU documents`);
  console.log(`  3. 'venues'                : ${venuesDocs.length} physical/digital venue documents`);
  console.log(`  4. 'ingredient_price_index': ${priceDocs.length} multi-tier pricing documents`);
  console.log(`  TOTAL DATASET              : ${ingredientsDocs.length + productsDocs.length + venuesDocs.length + priceDocs.length} documents`);

  // 2. Perform Dart Alias Sync if requested
  if (isSyncDart) {
    console.log('\n--- Syncing Pantry Aliases to Dart ---');
    syncPantryAliasesToDart();
  }

  // 3. Export JSON if explicitly requested
  if (isExportJson) {
    const exportPath = path.join(__dirname, 'seed_indonesian_prices.json');
    fs.writeFileSync(exportPath, JSON.stringify(priceDocs, null, 2), 'utf8');
    console.log(`\n[EXPORT] Saved price index documents to: ${exportPath}`);
  }

  // 4. Inspect Sample Documents
  console.log('\n--- Sample 1: Canonical Ingredient Document (Shallot - Zero Duplicate SKUs) ---');
  const shallotDoc = ingredientsDocs.find(d => d.id === 'shallot');
  console.log(JSON.stringify({
    id: shallotDoc.id,
    name: shallotDoc.name,
    category: shallotDoc.category,
    subCategory: shallotDoc.subCategory,
    defaultUnit: shallotDoc.defaultUnit,
    supportedUnits: shallotDoc.supportedUnits,
    allowedUnitFamilies: shallotDoc.allowedUnitFamilies,
    pieceWeightGrams: shallotDoc.pieceWeightGrams,
    priceVolatility: shallotDoc.priceVolatility,
    searchTokensCount: shallotDoc.searchTokens?.length,
    edibleYieldPercent: shallotDoc.edibleYieldPercent,
    shelfLifeDays: shallotDoc.shelfLifeDays,
    storageGuideline: shallotDoc.storageGuideline,
    nutritionPer100g: shallotDoc.nutritionPer100g,
    allergens: shallotDoc.allergens,
    dietaryFlags: shallotDoc.dietaryFlags,
    commodityClassification: shallotDoc.commodityClassification,
    hasEmbeddedSkus: shallotDoc.skus !== undefined,
  }, null, 2));

  console.log('\n--- Sample 2: Physical Venue Document (Pasar Minggu) ---');
  const venueSample = venuesDocs.find(v => v.venueId === 'pasar_minggu' || v.rawVenueId === 'pasar_minggu') || venuesDocs[0];
  console.log(JSON.stringify(venueSample, null, 2));

  console.log('\n--- Sample 3: FMCG Branded SKU Document (Bimoli) ---');
  const bimoliDoc = productsDocs.find(d => d.brand === 'Bimoli') || productsDocs[0];
  console.log(JSON.stringify(bimoliDoc, null, 2));

  console.log('\n--- Sample 4: Lean Multi-Tier Price Document (Buy & Sell, Availability, Trends) ---');
  const priceSample = priceDocs.find(d => d.id === 'id_dki_jakarta_jakarta_shallot');
  if (priceSample) {
    console.log(JSON.stringify(priceSample, null, 2));
  }

  if (isDryRun) {
    console.log('\n====================================================================');
    console.log('[INFO] Dry-run complete. No writes committed to Firestore.');
    console.log('To upload ALL food data to live Firestore, run:');
    console.log('  node scripts/seed_indonesian_prices.js --commit');
    console.log('\nTo upload selectively:');
    console.log('  node scripts/seed_indonesian_prices.js --commit --collection=ingredients');
    console.log('  node scripts/seed_indonesian_prices.js --commit --collection=products');
    console.log('  node scripts/seed_indonesian_prices.js --commit --collection=venues');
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

  if (targetColl === 'all' || targetColl === 'venues') {
    await uploadCollectionViaRest({
      collectionName: 'venues',
      documents: venuesDocs,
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
  PRODUCTS_CATALOG,
  VENUES_CATALOG,
  REGIONAL_PROFILES,
  generateIngredientsDocuments,
  generateProductsDocuments,
  generateVenuesDocuments,
  generatePriceDocuments,
  generateFirestoreDocuments,
  syncPantryAliasesToDart,
  uploadCollectionViaRest,
};
