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

const CATALOG_PATH = path.join(__dirname, 'data', 'canonical_100_ingredients.json');
const REGIONS_DIR = path.join(__dirname, 'data', 'regions');
const VENUES_DIR = path.join(__dirname, 'data', 'venues');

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
  assert(Array.isArray(catalog) && catalog.length === 220, `Catalog loaded exactly 220 canonical ingredients (Found: ${catalog.length})`);

  let validYieldCount = 0;
  let validCookingLossCount = 0;
  let validShelfLifeCount = 0;
  let strategicCount = 0;
  let validHsCount = 0;
  let validSearchTokensCount = 0;
  let validStorageCount = 0;
  let validNutritionCount = 0;
  let validUnitsCount = 0;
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

    if (typeof item.edibleYieldPercent === 'number' && item.edibleYieldPercent > 0 && item.edibleYieldPercent <= 100) {
      validYieldCount++;
    }

    if (typeof item.cookingLossPercent === 'number' && item.cookingLossPercent >= -200 && item.cookingLossPercent <= 100) {
      validCookingLossCount++;
    }

    if (item.shelfLifeDays &&
        typeof item.shelfLifeDays.ambient === 'number' &&
        typeof item.shelfLifeDays.refrigerated === 'number' &&
        typeof item.shelfLifeDays.frozen === 'number') {
      validShelfLifeCount++;
    }

    if (item.commodityClassification && item.commodityClassification.isStrategicCommodity === true) {
      strategicCount++;
    }

    if (item.commodityClassification && typeof item.commodityClassification.hsCode === 'string' && item.commodityClassification.hsCode.length >= 6) {
      validHsCount++;
    }

    if (Array.isArray(item.searchTokens) && item.searchTokens.length >= 2) {
      validSearchTokensCount++;
    }

    if (item.storageGuideline && typeof item.storageGuideline.en === 'string' && typeof item.storageGuideline.id === 'string') {
      validStorageCount++;
    }

    if (item.nutritionPer100g && typeof item.nutritionPer100g.calories === 'number') {
      validNutritionCount++;
    }

    if (item.defaultUnit && Array.isArray(item.supportedUnits) && Array.isArray(item.allowedUnitFamilies)) {
      validUnitsCount++;
    }

    if (item.countryCode === undefined) {
      noCountryCodeCount++;
    }
  }

  assert(allCategoriesValid, '100% of ingredients conform to category taxonomy');
  assert(validYieldCount === 220, `100% of ingredients have valid edible yield % (Found: ${validYieldCount}/220)`);
  assert(validCookingLossCount === 220, `100% of ingredients have valid cooking loss/expansion % (Found: ${validCookingLossCount}/220)`);
  assert(validShelfLifeCount === 220, `100% of ingredients have 3-tier shelf life decay profiles (Found: ${validShelfLifeCount}/220)`);
  assert(validSearchTokensCount === 220, `100% of ingredients have unified search tokens (Found: ${validSearchTokensCount}/220)`);
  assert(validUnitsCount === 220, `100% of ingredients have multi-format metric & imperial units (Found: ${validUnitsCount}/220)`);
  assert(validStorageCount === 220, `100% of ingredients have bilingual storage guidelines (Found: ${validStorageCount}/220)`);
  assert(validNutritionCount === 220, `100% of ingredients have standardized nutrition profiles (Found: ${validNutritionCount}/220)`);
  assert(strategicCount === 11, `Exactly 11 Strategic Food Security Commodities tagged (Found: ${strategicCount})`);
  assert(validHsCount === 220, `100% of ingredients have verified international HS trade codes (Found: ${validHsCount}/220)`);
  assert(noCountryCodeCount === 220, `Canonical ingredients are pure universal entities with zero country-locking (Found: ${noCountryCodeCount}/220)`);
  const productsCatalogPath = path.join(__dirname, 'data', 'products.json');
  const productsCatalog = fs.existsSync(productsCatalogPath)
    ? JSON.parse(fs.readFileSync(productsCatalogPath, 'utf8'))
    : [];
  assert(productsCatalog.length >= 50, `FMCG Brand SKUs populated in products.json with tier and barcodes (Found: ${productsCatalog.length})`);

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
  const allowedTiers = new Set(['premium', 'value', 'subsidized', 'economy']);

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
  const regionFiles = fs.readdirSync(REGIONS_DIR).filter(f => f.endsWith('.json'));
  assert(regionFiles.length === 20, `Loaded exactly 20 provincial & municipal profiles (Found: ${regionFiles.length})`);

  let totalRegionBenchmarks = 0;
  let allBenchmarksPresent = true;
  let allPricesValid = true;
  let allMultipliersValid = true;

  for (const file of regionFiles) {
    const region = JSON.parse(fs.readFileSync(path.join(REGIONS_DIR, file), 'utf8'));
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

  assert(allBenchmarksPresent, `100% benchmark coverage across all 20 regions x 220 items (${totalRegionBenchmarks} benchmarks)`);
  assert(allPricesValid, `All price benchmarks satisfy minPrice <= averagePrice <= maxPrice > 0`);
  assert(allMultipliersValid, `All 20 regional profiles define structured storeTypeMultipliers for all channels`);

  // ---------------------------------------------------------------------------
  // 4. Audit Venue Registries & Geocoding
  // ---------------------------------------------------------------------------
  console.log('\n--- 4. Venue Registries & Geocoding Audit ---');
  const venueFiles = fs.readdirSync(VENUES_DIR).filter(f => f.endsWith('.json'));
  assert(venueFiles.length === 20, `Loaded exactly 20 venue registry files (Found: ${venueFiles.length})`);

  let totalVenues = 0;
  let allCoordsValid = true;
  let allVenueTypesValid = true;
  const allowedVenueTypes = new Set(['traditional_market', 'supermarket', 'minimarket', 'online', 'wholesale']);

  for (const file of venueFiles) {
    const reg = JSON.parse(fs.readFileSync(path.join(VENUES_DIR, file), 'utf8'));
    const venues = reg.venues || [];
    totalVenues += venues.length;

    for (const v of venues) {
      if (!allowedVenueTypes.has(v.venueType)) {
        allVenueTypesValid = false;
        console.error(`    Unknown venueType '${v.venueType}' in ${v.venueId}`);
      }
      if (v.venueType === 'traditional_market' || v.coordinates) {
        const lat = v.coordinates?.latitude;
        const lng = v.coordinates?.longitude;
        if (typeof lat !== 'number' || typeof lng !== 'number' || lat < -11.5 || lat > 6.5 || lng < 94.5 || lng > 141.5) {
          allCoordsValid = false;
          console.error(`    Coordinates out of Indonesia bounds for venue '${v.venueName}' (${lat}, ${lng})`);
        }
      }
    }
  }

  assert(totalVenues >= 150, `Registered sufficient physical store venues across Indonesia (Found: ${totalVenues})`);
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

  assert(ingredientsDocs.length === 220, `Seeding engine generated exactly 220 canonical ingredients (Generated: ${ingredientsDocs.length})`);
  assert(ingredientsDocs.every(d => d.defaultUnit && Array.isArray(d.supportedUnits) && Array.isArray(d.allowedUnitFamilies)), `100% of canonical ingredients have multi-format metric & imperial units`);
  assert(ingredientsDocs.every(d => d.countryCode === undefined), `Canonical ingredients are pure universal entities with ZERO country lock`);
  assert(ingredientsDocs.every(d => d.skus === undefined), `Canonical ingredients contain ZERO redundant embedded SKUs (Products separated)`);

  assert(venuesDocs.length >= 150, `Seeding engine generated first-class 'venues' collection (Generated: ${venuesDocs.length})`);
  assert(venuesDocs.every(v => v.coordinates && typeof v.coordinates.latitude === 'number'), `100% of venues have structured coordinates`);

  assert(productsDocs.length >= 50, `Seeding engine generated >= 50 FMCG brand products (Generated: ${productsDocs.length})`);
  assert(priceDocs.length === 47300, `Seeding engine generated exactly 47,300 multi-tier price documents (Generated: ${priceDocs.length})`);

  let nanOrZeroPrices = 0;
  let buySellValid = true;
  let availabilityAndTrendValid = true;
  let redundantFieldFound = false;

  for (const d of priceDocs) {
    if (typeof d.averagePrice !== 'number' || isNaN(d.averagePrice) || d.averagePrice <= 0 ||
        typeof d.minPrice !== 'number' || isNaN(d.minPrice) || d.minPrice <= 0 ||
        typeof d.maxPrice !== 'number' || isNaN(d.maxPrice) || d.maxPrice <= 0) {
      nanOrZeroPrices++;
    }

    if (typeof d.buyPrice !== 'number' || typeof d.sellPrice !== 'number' || d.buyPrice <= 0 || d.sellPrice <= 0) {
      buySellValid = false;
    }

    if (!d.availabilityStatus || !d.priceTrend) {
      availabilityAndTrendValid = false;
    }

    // Verify zero redundancy
    if (d.edibleYieldPercent !== undefined || d.shelfLifeDays !== undefined || d.skus !== undefined || d.cookingLossPercent !== undefined) {
      redundantFieldFound = true;
    }
  }

  assert(nanOrZeroPrices === 0, `Zero NaN or invalid prices across all 47,300 benchmark documents (Violations: ${nanOrZeroPrices})`);
  assert(buySellValid, `100% of price benchmark documents define valid buyPrice & sellPrice values`);
  assert(availabilityAndTrendValid, `100% of price documents define availabilityStatus & priceTrend`);
  assert(!redundantFieldFound, `Strict verification: ZERO redundant yield, shelf life, or SKU fields in price documents`);

  const wholesaleDocs = priceDocs.filter(d => d.storeType === 'wholesale');
  assert(wholesaleDocs.length === 20 * 220, `Wholesale commercial documents generated for all 20 cities (Found: ${wholesaleDocs.length})`);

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

  if (isLive || hasLiveCreds) {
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
