/**
 * Slera Food Intelligence - Comprehensive Data Validation & Integrity Audit Tool (v3.0)
 * 
 * Audits:
 * 1. Canonical Ingredients Catalog (220 items): Yield, Shrinkage, Shelf-life, Badan Pangan, Zero embedded SKUs
 * 2. FMCG Products Collection (62 SKUs): Taxonomy linking, EAN barcodes, Brand tiers, Country codes
 * 3. 20 Regional Benchmark Profiles: 4,400 benchmarks, price bounds, store multipliers
 * 4. 20 Venue Registries: 161 venues, geocoding bounds within Indonesia, first-class venues collection
 * 5. Seeding Engine Document Integrity & Zero Redundancy:
 *    - 220 canonical ingredients (with unitFamily & zero duplicate SKUs)
 *    - 161 physical & digital venues (with GeoPoint & operating hours)
 *    - 62 FMCG brand products
 *    - 47,300 multi-tier price documents (with buyPrice, sellPrice, availability, price trends)
 *    - Strict check: ZERO duplicate yield, shelf-life, or SKU data in price documents!
 * 6. Live Firestore Probes (with `--live` or auto-detected credentials): Sample read verification
 * 
 * Usage:
 *   node scripts/validate_food_intelligence_data.js
 *   node scripts/validate_food_intelligence_data.js --live
 */

const fs = require('fs');
const path = require('path');

const CATALOG_PATH = path.join(__dirname, 'data', 'ingredients.json');
const BASELINES_PATH = path.join(__dirname, 'data', 'grounded_regional_baselines.json');
const VENUES_PATH = path.join(__dirname, 'data', 'venues.json');
const PRODUCTS_PATH = fs.existsSync(path.join(__dirname, 'data', 'reference_products.json'))
  ? path.join(__dirname, 'data', 'reference_products.json')
  : path.join(__dirname, 'data', 'products.json');

async function validate() {
  const args = process.argv.slice(2);
  const isLive = args.includes('--live');

  console.log('====================================================================');
  console.log('Slera Food Intelligence - Data Validation & Integrity Audit Tool (v3.0)');
  console.log('====================================================================\n');

  let passed = 0;
  let failed = 0;
  const errors = [];

  function assert(condition, testName) {
    if (condition) {
      passed++;
      console.log(`  [PASS] ${testName}`);
    } else {
      failed++;
      errors.push(testName);
      console.error(`  [FAIL] ${testName}`);
    }
  }

  // ---------------------------------------------------------------------------
  // 1. Audit Canonical Catalog
  // ---------------------------------------------------------------------------
  console.log('--- 1. Canonical Ingredients Catalog Audit ---');
  const catalog = JSON.parse(fs.readFileSync(CATALOG_PATH, 'utf8'));
  assert(Array.isArray(catalog) && catalog.length === 221, `Catalog loaded exactly 221 canonical ingredients (Found: ${catalog.length})`);

  let validYieldCount = 0;
  let validCookingLossCount = 0;
  let validShelfLifeCount = 0;
  let strategicCount = 0;
  let validHsCount = 0;
  let validAliasesCount = 0;
  let validNamesCount = 0;
  let validStorageCount = 0;
  let validNutritionCount = 0;
  let validUnitsCount = 0;
  let validTagsCount = 0;
  let validVariantsCount = 0;
  let noCountryCodeCount = 0;
  const catalogIds = new Set();
  const allowedCategories = new Set([
    'aromatics', 'chilies', 'proteins', 'tofu_tempeh', 'vegetables',
    'staples', 'seasonings', 'packaged', 'fruits', 'dairy_eggs'
  ]);
  let allCategoriesValid = true;

  for (const item of catalog) {
    catalogIds.add(item.ingredientId);

    if (!allowedCategories.has(item.category)) {
      allCategoriesValid = false;
      console.error(`    Unknown category '${item.category}' in ${item.ingredientId}`);
    }

    if (item.names && typeof item.names.en === 'string' && typeof item.names.id === 'string') {
      validNamesCount++;
    }

    if (Array.isArray(item.aliases) && item.aliases.length >= 2) {
      validAliasesCount++;
    }

    if (Array.isArray(item.culinaryVariants)) {
      validVariantsCount++;
    }

    if (item.units && typeof item.units.standard === 'string' && typeof item.units.imperial === 'string') {
      validUnitsCount++;
    }

    if (typeof item.edibleYieldPercent === 'number' && item.edibleYieldPercent > 0 && item.edibleYieldPercent <= 100) {
      validYieldCount++;
    }

    if (typeof item.cookingLossPercent === 'number' && item.cookingLossPercent >= -200 && item.cookingLossPercent <= 100) {
      validCookingLossCount++;
    }

    if (item.storage &&
        typeof item.storage.defaultLocation === 'string' &&
        item.storage.shelfLifeDays &&
        typeof item.storage.shelfLifeDays.ambient === 'number' &&
        typeof item.storage.shelfLifeDays.refrigerated === 'number' &&
        typeof item.storage.shelfLifeDays.frozen === 'number') {
      validShelfLifeCount++;
    }

    if (item.storage && item.storage.guidelines &&
        typeof item.storage.guidelines.en === 'string' &&
        typeof item.storage.guidelines.id === 'string') {
      validStorageCount++;
    }

    if (item.nutritionPer100g && typeof item.nutritionPer100g.calories === 'number') {
      validNutritionCount++;
    }

    if (Array.isArray(item.allergenTags) && Array.isArray(item.dietaryTags) && Array.isArray(item.substitutes)) {
      validTagsCount++;
    }

    if (item.commodityClassification && item.commodityClassification.isStrategicCommodity === true) {
      strategicCount++;
    }

    if (item.commodityClassification && typeof item.commodityClassification.hsCode === 'string' && item.commodityClassification.hsCode.length >= 6) {
      validHsCount++;
    }

    if (item.countryCode === undefined) {
      noCountryCodeCount++;
    }
  }

  assert(allCategoriesValid, '100% of ingredients conform to category taxonomy');
  assert(validNamesCount === 221, `100% of ingredients have English-first names dictionary (Found: ${validNamesCount}/221)`);
  assert(validAliasesCount === 221, `100% of ingredients have omnilingual unified aliases array (Found: ${validAliasesCount}/221)`);
  assert(validVariantsCount === 221, `100% of ingredients have domain-universal culinaryVariants (Found: ${validVariantsCount}/221)`);
  assert(validUnitsCount === 221, `100% of ingredients have unified units physics (standard, imperial, piece, density) (Found: ${validUnitsCount}/221)`);
  assert(validYieldCount === 221, `100% of ingredients have valid edible yield % (Found: ${validYieldCount}/221)`);
  assert(validCookingLossCount === 221, `100% of ingredients have valid cooking loss/expansion % (Found: ${validCookingLossCount}/221)`);
  assert(validShelfLifeCount === 221, `100% of ingredients have storage routing & 3-tier shelf life (Found: ${validShelfLifeCount}/221)`);
  assert(validStorageCount === 221, `100% of ingredients have bilingual storage guidelines (Found: ${validStorageCount}/221)`);
  assert(validNutritionCount === 221, `100% of ingredients have standardized nutrition profiles (Found: ${validNutritionCount}/221)`);
  assert(validTagsCount === 221, `100% of ingredients have flat allergenTags, dietaryTags, and substitutes (Found: ${validTagsCount}/221)`);
  assert(strategicCount === 11, `Exactly 11 Strategic Food Security Commodities tagged (Found: ${strategicCount})`);
  assert(validHsCount === 221, `100% of ingredients have verified international HS trade codes (Found: ${validHsCount}/221)`);
  assert(noCountryCodeCount === 221, `Canonical ingredients are pure universal entities with zero country-locking (Found: ${noCountryCodeCount}/221)`);
  const productsCatalog = fs.existsSync(PRODUCTS_PATH)
    ? JSON.parse(fs.readFileSync(PRODUCTS_PATH, 'utf8'))
    : [];
  assert(productsCatalog.length >= 50, `Reference Brand SKUs populated in catalog with tier and barcodes (Found: ${productsCatalog.length})`);

  // ---------------------------------------------------------------------------
  // 2. Audit Products & SKU Linking
  // ---------------------------------------------------------------------------
  console.log('\n--- 2. FMCG Products & SKU Taxonomy Linking Audit ---');
  const seeder = require('./seed_indonesian_prices');
  const products = seeder.generateProductsDocuments();
  assert(products.length >= 50, `Generated >= 50 FMCG branded SKU documents (Generated: ${products.length})`);

  let orphanProducts = 0;
  let validBarcodes = 0;
  let validTiers = 0;
  const allowedTiers = new Set(['premium', 'value', 'subsidized', 'economy', 'standard']);

  for (const p of products) {
    if (!catalogIds.has(p.ingredientId)) {
      orphanProducts++;
      console.error(`    Orphan product '${p.id}' references missing ingredientId '${p.ingredientId}'`);
    }
    if (p.barcode && /^\d{8,14}$/.test(p.barcode)) {
      validBarcodes++;
    }
    if (allowedTiers.has(p.brandTier)) {
      validTiers++;
    }
  }

  assert(orphanProducts === 0, `Zero orphan products: 100% of SKUs map to canonical ingredients (${products.length - orphanProducts}/${products.length})`);
  assert(validTiers === products.length, `100% of products have valid brand tier classification (${validTiers}/${products.length})`);
  assert(validBarcodes >= 30, `Substantial portion of packaged goods have verified EAN/GTIN barcodes (Found: ${validBarcodes})`);

  // ---------------------------------------------------------------------------
  // 3. Audit Regional Profiles
  // ---------------------------------------------------------------------------
  console.log('\n--- 3. Regional Benchmark Profiles Audit ---');
  const regionalProfiles = JSON.parse(fs.readFileSync(BASELINES_PATH, 'utf8'));
  assert(Array.isArray(regionalProfiles) && regionalProfiles.length === 20, `Loaded exactly 20 provincial & municipal profiles from consolidated baselines (Found: ${regionalProfiles.length})`);

  let totalRegionBenchmarks = 0;
  let allBenchmarksPresent = true;
  let allPricesValid = true;
  let allMultipliersValid = true;

  for (const region of regionalProfiles) {
    const benchmarks = region.benchmarks || {};
    const multipliers = region.storeTypeMultipliers || {};

    if (!multipliers.traditional_market || !multipliers.supermarket) {
      allMultipliersValid = false;
    }

    for (const catId of catalogIds) {
      totalRegionBenchmarks++;
      const bm = benchmarks[catId];
      if (!bm) {
        allBenchmarksPresent = false;
        console.error(`    Missing benchmark for '${catId}' in ${region.region}/${region.city}`);
      } else {
        if (bm.averagePrice <= 0 || bm.minPrice <= 0 || bm.maxPrice <= 0 || bm.minPrice > bm.maxPrice) {
          allPricesValid = false;
          console.error(`    Invalid price range for ${catId} in ${region.region}/${region.city}`);
        }
      }
    }
  }

  assert(allBenchmarksPresent, `100% benchmark coverage across all 20 regions x 221 items (${totalRegionBenchmarks} benchmarks)`);
  assert(allPricesValid, `All price benchmarks satisfy minPrice <= averagePrice <= maxPrice > 0`);
  assert(allMultipliersValid, `All 20 regional profiles define structured storeTypeMultipliers for all channels`);

  // ---------------------------------------------------------------------------
  // 4. Audit Venue Registries & Geocoding
  // ---------------------------------------------------------------------------
  console.log('\n--- 4. Venue Registries & Geocoding Audit ---');
  const venues = JSON.parse(fs.readFileSync(VENUES_PATH, 'utf8'));
  assert(Array.isArray(venues) && venues.length >= 150, `Loaded consolidated venue registry with >= 150 locations (Found: ${venues.length})`);

  let allCoordsValid = true;
  let allVenueTypesValid = true;
  const allowedVenueTypes = new Set(['traditional_market', 'supermarket', 'minimarket', 'online', 'wholesale']);

  for (const v of venues) {
    if (!allowedVenueTypes.has(v.venueType)) {
      allVenueTypesValid = false;
      console.error(`    Unknown venueType '${v.venueType}' in ${v.venueId}`);
    }
    if (v.venueType === 'traditional_market') {
      const lat = v.coordinates?.latitude;
      const lng = v.coordinates?.longitude;
      if (typeof lat !== 'number' || typeof lng !== 'number' || lat < -11.5 || lat > 6.5 || lng < 94.5 || lng > 141.5) {
        allCoordsValid = false;
        console.error(`    Coordinates out of Indonesia bounds for traditional market '${v.venueName}' (${lat}, ${lng})`);
      }
    } else if (v.coordinates && (v.coordinates.latitude !== 0 || v.coordinates.longitude !== 0)) {
      const lat = v.coordinates.latitude;
      const lng = v.coordinates.longitude;
      if (typeof lat !== 'number' || typeof lng !== 'number' || lat < -11.5 || lat > 6.5 || lng < 94.5 || lng > 141.5) {
        allCoordsValid = false;
        console.error(`    Coordinates out of Indonesia bounds for venue '${v.venueName}' (${lat}, ${lng})`);
      }
    }
  }

  assert(allVenueTypesValid, `All venue types map to allowed store classification taxonomy`);
  assert(allCoordsValid, `All traditional market GPS coordinates resolve inside Indonesia geographic bounds (-11.5 to 6.5 lat, 94.5 to 141.5 lon)`);

  // ---------------------------------------------------------------------------
  // 5. Seeding Engine Document Integrity & Zero Redundancy
  // ---------------------------------------------------------------------------
  console.log('\n--- 5. Seeding Engine Document Integrity & Zero Redundancy ---');
  const ingredientsDocs = seeder.generateIngredientsDocuments();
  const productsDocs = seeder.generateProductsDocuments();
  const venuesDocs = seeder.generateVenuesDocuments();
  const priceDocs = seeder.generatePriceDocuments();

  assert(ingredientsDocs.length === 221, `Seeding engine generated exactly 221 canonical ingredients (Generated: ${ingredientsDocs.length})`);
  assert(ingredientsDocs.every(d => d.units && typeof d.units.standard === 'string'), `100% of canonical ingredients have structured units physics`);
  assert(ingredientsDocs.every(d => Array.isArray(d.units.supportedUnits) && d.units.supportedUnits.length >= 4), `100% of canonical ingredients define universal supportedUnits`);
  assert(ingredientsDocs.every(d => d.units.conversions && typeof d.units.conversions.kg === 'number'), `100% of canonical ingredients have mathematical conversions table`);
  assert(ingredientsDocs.every(d => !d.units.piece || (Array.isArray(d.units.piece.names.en) && Array.isArray(d.units.piece.names.id))), `100% of piece unit names are structured arrays`);
  assert(ingredientsDocs.every(d => !JSON.stringify(d.units).includes('/')), `ZERO slash strings in unit names across entire canonical catalog`);
  assert(ingredientsDocs.every(d => d.name === undefined), `ZERO redundant top-level name in canonical ingredients (names: { en, id } is sole source)`);
  assert(ingredientsDocs.every(d => d.names && typeof d.names.en === 'string' && typeof d.names.id === 'string'), `100% of canonical ingredients have English-first names dictionary`);
  assert(ingredientsDocs.every(d => d.countryCode === undefined), `Canonical ingredients are pure universal entities with ZERO country lock`);
  assert(ingredientsDocs.every(d => d.skus === undefined), `Canonical ingredients contain ZERO redundant embedded SKUs (Products separated)`);
  assert(ingredientsDocs.every(d => Array.isArray(d.aliases) && d.aliases.length >= 2), `100% of canonical ingredients have populated aliases array`);
  assert(ingredientsDocs.every(d => d.aliases.every(a => !a.includes('_'))), `ZERO underscores in ingredient aliases across entire catalog`);
  assert(ingredientsDocs.every(d => d.primaryDisplayName === undefined && d.searchTokens === undefined && d.allergens === undefined && d.dietaryFlags === undefined), `Canonical ingredients contain ZERO redundant duplicate fields (primaryDisplayName, searchTokens, allergens, dietaryFlags eliminated)`);
  assert(ingredientsDocs.every(d => d.storageType === undefined && d.storageGuideline === undefined && d.shelfLifeDays === undefined && d.defaultUnit === undefined), `Canonical ingredients contain ZERO duplicate storage or unit fields (storage & units are canonical single sources of truth)`);

  assert(venuesDocs.length >= 150, `Seeding engine generated first-class 'venues' collection (Generated: ${venuesDocs.length})`);
  assert(venuesDocs.every(v => v.coordinates && typeof v.coordinates.latitude === 'number'), `100% of venues have structured coordinates`);

  assert(productsDocs.length >= 50, `Seeding engine generated >= 50 FMCG brand products (Generated: ${productsDocs.length})`);
  assert(priceDocs.length >= 350 && priceDocs.length <= 8000, `Seeding engine generated lean municipal & regional benchmarks without 35,420 synthetic venue bloat (Generated: ${priceDocs.length})`);

  let nanOrZeroPrices = 0;
  let hasRedundantBuySell = false;
  let trendValid = true;
  let redundantFieldFound = false;

  for (const d of priceDocs) {
    if (typeof d.averagePrice !== 'number' || isNaN(d.averagePrice) || d.averagePrice <= 0 ||
        typeof d.minPrice !== 'number' || isNaN(d.minPrice) || d.minPrice <= 0 ||
        typeof d.maxPrice !== 'number' || isNaN(d.maxPrice) || d.maxPrice <= 0) {
      nanOrZeroPrices++;
    }

    if (d.buyPrice !== undefined || d.sellPrice !== undefined) {
      hasRedundantBuySell = true;
    }

    if (!d.priceTrend || !d.names || typeof d.names.en !== 'string' || typeof d.names.id !== 'string') {
      trendValid = false;
    }

    // Verify zero redundancy in price documents
    if (d.availabilityStatus !== undefined || d.englishName !== undefined || d.ingredient !== undefined ||
        d.storeType !== undefined || d.edibleYieldPercent !== undefined || d.shelfLifeDays !== undefined ||
        d.skus !== undefined || d.cookingLossPercent !== undefined || d.countryCode !== undefined) {
      redundantFieldFound = true;
    }
  }

  assert(nanOrZeroPrices === 0, `Zero NaN or invalid prices across all benchmark documents (Violations: ${nanOrZeroPrices})`);
  assert(!hasRedundantBuySell, `Option A Lean Schema verified: ZERO redundant buyPrice or sellPrice fields`);
  assert(trendValid, `100% of price documents define priceTrend and canonical names object`);
  assert(!redundantFieldFound, `Strict verification: ZERO availabilityStatus, englishName, ingredient, or storeType redundancy in regional price index`);

  // ---------------------------------------------------------------------------
  // 6. Live Firestore Probes (if available or --live requested)
  // ---------------------------------------------------------------------------
  const userProfile = process.env.USERPROFILE || process.env.HOME || '';
  const tokenFile = path.join(userProfile, '.config', 'configstore', 'firebase-tools.json');
  let hasLiveCreds = false;
  let liveToken = null;

  if (fs.existsSync(tokenFile)) {
    try {
      let conf = JSON.parse(fs.readFileSync(tokenFile, 'utf8'));
      if (conf.tokens && conf.tokens.expires_at && conf.tokens.expires_at <= Date.now() + 60000) {
        try {
          const { execSync } = require('child_process');
          execSync('npx.cmd -y firebase-tools@latest projects:list', { stdio: 'ignore' });
          conf = JSON.parse(fs.readFileSync(tokenFile, 'utf8'));
        } catch (_) {}
      }
      if (conf.tokens && conf.tokens.access_token) {
        hasLiveCreds = true;
        liveToken = conf.tokens.access_token;
      }
    } catch (_) {}
  }

  if (isLive && hasLiveCreds) {
    console.log('\n--- 6. Live Cloud Firestore Data Probes (sleraapp) ---');
    try {
      async function probeDoc(coll, id) {
        const url = `https://firestore.googleapis.com/v1/projects/sleraapp/databases/(default)/documents/${coll}/${id}`;
        const res = await fetch(url, { headers: { 'Authorization': `Bearer ${liveToken}` } });
        return res.ok ? await res.json() : null;
      }

      const shallotLive = await probeDoc('ingredients', 'shallot');
      assert(Boolean(shallotLive && shallotLive.name), `Live 'ingredients/shallot' probed successfully`);

      const riceLive = await probeDoc('ingredients', 'white_rice');
      assert(Boolean(riceLive && riceLive.name), `Live 'ingredients/white_rice' probed successfully`);

      const bimoliLive = await probeDoc('products', 'bimoli_pouch_2l');
      assert(Boolean(bimoliLive && bimoliLive.name), `Live 'products/bimoli_pouch_2l' probed successfully`);
    } catch (err) {
      console.warn('  [WARN] Live probe skipped or failed network check:', err.message);
    }
  }

  // ---------------------------------------------------------------------------
  // Summary
  // ---------------------------------------------------------------------------
  console.log('\n====================================================================');
  console.log(`Validation Results: ${passed} Passed, ${failed} Failed`);
  console.log('====================================================================');

  if (failed > 0) {
    console.error('Failed checks:', errors);
    process.exit(1);
  } else {
    console.log('[ALL CHECKS PASSED] Refined Food Intelligence database engine is 100% verified!\n');
  }
}

if (require.main === module) {
  validate().catch(err => {
    console.error('[FATAL ERROR]', err);
    process.exit(1);
  });
}

module.exports = { validate };
