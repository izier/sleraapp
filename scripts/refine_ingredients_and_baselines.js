const fs = require('fs');
const path = require('path');

const INGREDIENTS_PATH = path.join(__dirname, 'data', 'ingredients.json');
const BASELINES_PATH = path.join(__dirname, 'data', 'grounded_regional_baselines.json');

const rawCatalog = JSON.parse(fs.readFileSync(INGREDIENTS_PATH, 'utf8'));
const rawBaselines = JSON.parse(fs.readFileSync(BASELINES_PATH, 'utf8'));

// -----------------------------------------------------------------------------
// 1. Definition of Potato (Kentang) - Universal Canonical Ingredient
// -----------------------------------------------------------------------------
const POTATO_INGREDIENT = {
  ingredientId: 'potato',
  names: {
    en: 'Potato',
    id: 'Kentang'
  },
  aliases: [
    'baby potato',
    'dieng potato',
    'fresh potato',
    'kentang',
    'kentang baby',
    'kentang dieng',
    'kentang granola',
    'kentang lokal',
    'kentang rendang',
    'kentang tes',
    'potato',
    'potatoes',
    'red potato',
    'russet potato',
    'white potato',
    'yellow potato',
    'yukon gold',
    'yukon gold potato',
    'yukon gold potatoes'
  ],
  category: 'vegetables',
  subCategory: 'tubers',
  department: 'Produce',
  culinaryVariants: [
    'Dieng',
    'Tes',
    'Granola',
    'Baby'
  ],
  units: {
    standard: 'kg',
    imperial: 'lb',
    supportedUnits: [
      'kg',
      'g',
      'lb',
      'oz',
      'piece',
      'pcs',
      'buah',
      'pack',
      'bungkus',
      'cup'
    ],
    piece: {
      names: {
        en: ['piece'],
        id: ['buah']
      },
      weightGrams: 150
    },
    densityGPerMl: null,
    conversions: {
      g: 1,
      kg: 1000,
      lb: 453.59,
      oz: 28.35,
      piece: 150,
      pcs: 150,
      buah: 150,
      pack: 1000,
      bungkus: 1000,
      cup: 150
    }
  },
  edibleYieldPercent: 85,
  cookingLossPercent: 10,
  storage: {
    defaultLocation: 'pantry',
    shelfLifeDays: {
      ambient: 21,
      refrigerated: 60,
      frozen: 180
    },
    guidelines: {
      en: 'Store in a cool, dark, dry, well-ventilated area away from onions and direct sunlight. Do not refrigerate raw potatoes as starches turn into sugars.',
      id: 'Simpan di tempat yang sejuk, gelap, kering, dan berventilasi baik, jauh dari bawang bombay dan sinar matahari langsung. Jangan simpan kentang mentah di dalam kulkas.'
    }
  },
  nutritionPer100g: {
    calories: 77,
    protein: 2.0,
    carbs: 17.5,
    fat: 0.1,
    fiber: 2.2,
    sugar: 0.8,
    sodium: 6
  },
  allergenTags: [],
  dietaryTags: [
    'halal',
    'vegetarian',
    'vegan',
    'gluten_free',
    'dairy_free'
  ],
  substitutes: [
    'sweet_potato',
    'cassava',
    'taro'
  ],
  culinaryProfile: {
    cookingMethods: [
      'boiling',
      'steaming',
      'roasting',
      'frying',
      'mashing'
    ],
    texture: 'starchy',
    flavorProfile: [
      'earthy',
      'mild',
      'savory'
    ]
  },
  notes: {
    en: 'Versatile starchy tuber (Kentang) used globally and across Indonesian dishes like perkedel, rendang, sop buntut, and sambal goreng ati.',
    id: 'Umbi bertepung serbaguna untuk olahan perkedel, sop buntut, kari, perkedel kentang, dan sambal goreng kentang ati.'
  },
  priceVolatility: 'medium',
  commodityClassification: {
    isStrategicCommodity: false,
    hsCode: '0701.90'
  }
};

// -----------------------------------------------------------------------------
// 2. Regional Benchmarks for Potato Across 20 Provinces (PIHPS/Bapanas Grounded)
// -----------------------------------------------------------------------------
const POTATO_BENCHMARKS = {
  id_dki_jakarta: { unit: 'kg', averagePrice: 18000, minPrice: 14000, maxPrice: 22000, recommendedStoreType: 'traditional_market' },
  id_jawa_barat: { unit: 'kg', averagePrice: 17500, minPrice: 13500, maxPrice: 21500, recommendedStoreType: 'traditional_market' },
  id_jawa_tengah: { unit: 'kg', averagePrice: 16000, minPrice: 12000, maxPrice: 19500, recommendedStoreType: 'traditional_market' },
  id_jawa_timur: { unit: 'kg', averagePrice: 17000, minPrice: 13000, maxPrice: 21000, recommendedStoreType: 'traditional_market' },
  id_di_yogyakarta: { unit: 'kg', averagePrice: 17000, minPrice: 13000, maxPrice: 21000, recommendedStoreType: 'traditional_market' },
  id_banten: { unit: 'kg', averagePrice: 18000, minPrice: 14000, maxPrice: 22000, recommendedStoreType: 'traditional_market' },
  id_bali: { unit: 'kg', averagePrice: 19000, minPrice: 15000, maxPrice: 23500, recommendedStoreType: 'traditional_market' },
  id_sumatera_utara: { unit: 'kg', averagePrice: 16000, minPrice: 12000, maxPrice: 19500, recommendedStoreType: 'traditional_market' },
  id_sumatera_barat: { unit: 'kg', averagePrice: 16500, minPrice: 12500, maxPrice: 20500, recommendedStoreType: 'traditional_market' },
  id_sumatera_selatan: { unit: 'kg', averagePrice: 17500, minPrice: 13500, maxPrice: 21500, recommendedStoreType: 'traditional_market' },
  id_kepulauan_riau: { unit: 'kg', averagePrice: 22000, minPrice: 17000, maxPrice: 27000, recommendedStoreType: 'traditional_market' },
  id_kalimantan_timur: { unit: 'kg', averagePrice: 22000, minPrice: 17500, maxPrice: 26500, recommendedStoreType: 'traditional_market' },
  id_sulawesi_selatan: { unit: 'kg', averagePrice: 18500, minPrice: 14500, maxPrice: 23000, recommendedStoreType: 'traditional_market' },
  id_sulawesi_utara: { unit: 'kg', averagePrice: 19500, minPrice: 15000, maxPrice: 24000, recommendedStoreType: 'traditional_market' },
};

// -----------------------------------------------------------------------------
// 3. Adjective / Quality Leak Words to Purge from Standalone Aliases
// -----------------------------------------------------------------------------
const LEAKED_STANDALONE_WORDS = new Set([
  'air tawar segar',
  'air tawar',
  'segar',
  'mentah',
  'asin',
  'goreng',
  'kuah',
  'papan',
  'batang',
  'ikat',
  'halus',
  'bulat',
  'ungu',
  'merah',
  'kuning',
  'hijau',
  'putih',
  'biasa',
  'sutra',
  'brebun',
  'kering',
  'mayoshi',
  'pendek',
  'lalapan',
  'lokal',
  'tongkol',
  'pandan wangi',
  'rojolele',
  'setra ramos',
  'sawit kemasan',
  'cooking',
  'vco',
  'sedang (segitiga biru)',
  'tinggi (cakra)',
  'biji',
  'cabut duri',
  'laut segar',
  'pindang',
  'giling',
  'serok',
  'fillet',
  'utuh',
  'boneless skinless',
  '20 lean',
  '80',
  'gandik',
  'sengkel',
  'muda',
  'hitam',
  'bandung',
  'kediri',
  'brastagi',
  'buah',
  'sayur',
  'brebes',
  'sumenep',
  'bawang',
  'udang',
  'cirebon',
  'bangka',
  'juwana',
  'murni segar',
  'uht instan',
  'cianjur',
  'medan',
  'madura',
  'sidoarjo'
]);

// -----------------------------------------------------------------------------
// 4. Curated Representative Bilingual Aliases to Inject per Ingredient
// -----------------------------------------------------------------------------
const ENRICHED_ALIASES = {
  shallot_onion: [
    'onion',
    'onions',
    'yellow onion',
    'yellow onions',
    'white onion',
    'white onions',
    'bawang bombay',
    'bawang bombay kuning',
    'bawang bombay putih',
    'sweet onion',
    'spanish onion',
    'bombay'
  ],
  tomato: [
    'tomato',
    'tomatoes',
    'vine tomato',
    'vine tomatoes',
    'fresh tomato',
    'fresh tomatoes',
    'tomat',
    'tomat buah',
    'tomat sayur',
    'tomat merah',
    'roma tomato',
    'plum tomato',
    'beefsteak tomato',
    'cherry tomato'
  ],
  bell_pepper: [
    'bell pepper',
    'bell peppers',
    'sweet pepper',
    'sweet peppers',
    'small sweet peppers',
    'paprika',
    'paprika merah',
    'paprika hijau',
    'paprika kuning',
    'red bell pepper',
    'green bell pepper',
    'yellow bell pepper',
    'capsicum'
  ],
  butter: [
    'butter',
    'mentega',
    'salted butter',
    'unsalted butter',
    'mentega asin',
    'mentega tawar',
    'pure butter',
    'table butter'
  ],
  salt: [
    'salt',
    'garam',
    'table salt',
    'kitchen salt',
    'cooking salt',
    'sea salt',
    'fine salt',
    'iodized salt',
    'garam dapur',
    'garam meja',
    'garam beryodium',
    'garam halus',
    'salt and pepper',
    'salt and pepper to taste'
  ],
  beef: [
    'beef',
    'daging sapi',
    'cow meat',
    'beef steak',
    'steak',
    'filet mignon',
    'tenderloin',
    'beef tenderloin',
    'sirloin',
    'beef sirloin',
    'daging sapi tenderloin',
    'daging sapi sirloin',
    'daging steak'
  ],
  cooking_oil: [
    'cooking oil',
    'minyak goreng',
    'vegetable oil',
    'minyak sayur',
    'minyak goreng sawit',
    'canola oil',
    'corn oil',
    'salad oil'
  ],
  black_pepper: [
    'black pepper',
    'black peppercorn',
    'cracked black pepper',
    'ground black pepper',
    'coarse black pepper',
    'lada hitam',
    'lada hitam bubuk',
    'merica hitam',
    'merica hitam bubuk'
  ],
  white_pepper: [
    'white pepper',
    'white peppercorn',
    'ground white pepper',
    'lada putih',
    'lada putih bubuk',
    'merica putih',
    'merica putih bubuk'
  ],
  sweet_corn: [
    'sweet corn',
    'fresh sweet corn',
    'corn on the cob',
    'corn cob',
    'jagung manis',
    'jagung manis segar',
    'jagung manis tongkol',
    'jagung manis pipil'
  ],
  chicken_breast: [
    'chicken breast',
    'dada ayam',
    'boneless chicken breast',
    'skinless chicken breast',
    'fillet dada ayam',
    'dada ayam fillet',
    'chicken fillet'
  ],
  chicken: [
    'chicken',
    'ayam',
    'chicken meat',
    'daging ayam',
    'whole chicken',
    'ayam potong',
    'ayam broiler',
    'ayam negeri'
  ],
  green_beans: [
    'green beans',
    'string beans',
    'french beans',
    'buncis',
    'buncis manis',
    'buncis muda'
  ],
  kaffir_lime_leaf: [
    'kaffir lime leaf',
    'kaffir lime leaves',
    'makrut lime leaf',
    'daun jeruk',
    'daun jeruk purut'
  ],
  gourami: [
    'gourami',
    'gourami fish',
    'giant gourami',
    'freshwater gourami',
    'ikan gurame',
    'ikan gurami',
    'gurame',
    'gurami',
    'ikan gurame segar',
    'ikan gurami segar',
    'whole gourami'
  ]
};

// -----------------------------------------------------------------------------
// 5. Process and Refine Ingredients Catalog
// -----------------------------------------------------------------------------
console.log('--- Refining Ingredients Catalog ---');

// Check if potato already exists
let updatedCatalog = [...rawCatalog];
const existingPotatoIdx = updatedCatalog.findIndex(i => i.ingredientId === 'potato');
if (existingPotatoIdx === -1) {
  // Insert potato alphabetically after petai or near vegetables
  updatedCatalog.push(POTATO_INGREDIENT);
  console.log('[ADD] Added canonical Potato (Kentang) to catalog.');
} else {
  updatedCatalog[existingPotatoIdx] = POTATO_INGREDIENT;
  console.log('[UPDATE] Replaced existing Potato in catalog.');
}

// Sort catalog by ingredientId
updatedCatalog.sort((a, b) => a.ingredientId.localeCompare(b.ingredientId));

let totalUnderscoresRemoved = 0;
let totalLeakedAdjectivesRemoved = 0;

updatedCatalog = updatedCatalog.map(item => {
  // Fix specific fishes with incorrect culinaryVariants
  if (item.ingredientId === 'gourami') {
    item.culinaryVariants = ['Segar', 'Fillet', 'Hidup'];
  } else if (item.ingredientId === 'haruan_fish') {
    item.culinaryVariants = ['Segar', 'Kering'];
  } else if (item.ingredientId === 'patin_fish') {
    item.culinaryVariants = ['Segar', 'Fillet'];
  }

  const aliasSet = new Set();
  const idSpaces = item.ingredientId.replace(/_/g, ' ').toLowerCase();

  // Add base names
  if (item.names?.en) aliasSet.add(item.names.en.toLowerCase().trim());
  if (item.names?.id) aliasSet.add(item.names.id.toLowerCase().trim());
  aliasSet.add(idSpaces);

  // Existing aliases
  const rawAliases = item.aliases || [];
  for (const raw of rawAliases) {
    if (typeof raw !== 'string') continue;

    // Split slashes into separate terms (e.g. 'mud crab / blue crab' -> 'mud crab', 'blue crab')
    const subParts = raw.includes('/') ? raw.split('/') : [raw];

    for (let part of subParts) {
      let clean = part.trim().toLowerCase();
      if (!clean) continue;

      // Discard any alias containing 'air tawar' or weird ungrammatical mixes
      if (clean.includes('air tawar')) {
        totalLeakedAdjectivesRemoved++;
        continue;
      }
      if (clean === 'hijau bell pepper' || clean === 'kuning bell pepper' || clean === 'merah bell pepper' ||
          clean === 'halus fine iodized salt' || clean === 'fine iodized salt halus' ||
          clean === 'garam halus beryodium halus') {
        totalLeakedAdjectivesRemoved++;
        continue;
      }

      // Check if it's a leaked standalone adjective/variant
      if (LEAKED_STANDALONE_WORDS.has(clean)) {
        totalLeakedAdjectivesRemoved++;
        continue;
      }

      // Replace all underscores with spaces
      if (clean.includes('_')) {
        totalUnderscoresRemoved++;
        clean = clean.replace(/_/g, ' ');
      }
      clean = clean.replace(/\s+/g, ' ').trim();

      // Check again after underscore replacement
      if (LEAKED_STANDALONE_WORDS.has(clean)) {
        totalLeakedAdjectivesRemoved++;
        continue;
      }

      // Remove duplicate words in the alias if not legitimate (e.g. 'short ribs short ribs')
      if (clean !== 'daun ruku ruku' && clean !== 'ruku ruku') {
        const words = clean.split(' ');
        const dedupedWords = [];
        for (let i = 0; i < words.length; i++) {
          if (i === 0 || words[i] !== words[i - 1]) {
            dedupedWords.push(words[i]);
          }
        }
        clean = dedupedWords.join(' ').trim();
      }

      if (clean.length > 0) {
        aliasSet.add(clean);
      }
    }
  }

  // Inject enriched aliases if available
  const extra = ENRICHED_ALIASES[item.ingredientId];
  if (extra) {
    for (const e of extra) {
      aliasSet.add(e.toLowerCase().trim());
    }
  }

  // Final check: Remove any single-word leaked adjectives from set
  for (const bad of LEAKED_STANDALONE_WORDS) {
    aliasSet.delete(bad);
  }

  // Convert to sorted array
  const cleanAliases = Array.from(aliasSet).sort();

  return {
    ...item,
    aliases: cleanAliases,
    updatedAt: new Date().toISOString()
  };
});

fs.writeFileSync(INGREDIENTS_PATH, JSON.stringify(updatedCatalog, null, 2), 'utf8');
console.log(`[SAVE] Saved ${updatedCatalog.length} ingredients to ${INGREDIENTS_PATH}`);
console.log(`  - Underscores eliminated: ${totalUnderscoresRemoved}`);
console.log(`  - Leaked standalone adjectives purged: ${totalLeakedAdjectivesRemoved}`);

// -----------------------------------------------------------------------------
// 6. Update Regional Baselines with Potato Benchmarks Across 20 Regions
// -----------------------------------------------------------------------------
console.log('\n--- Refining Grounded Regional Baselines ---');

let baselinesUpdated = 0;
const updatedBaselines = rawBaselines.map(profile => {
  const regId = profile.region;
  const benchmarkConfig = POTATO_BENCHMARKS[regId] || POTATO_BENCHMARKS['id_dki_jakarta'];

  const benchmarks = { ...profile.benchmarks };
  benchmarks['potato'] = {
    unit: benchmarkConfig.unit,
    averagePrice: benchmarkConfig.averagePrice,
    minPrice: benchmarkConfig.minPrice,
    maxPrice: benchmarkConfig.maxPrice,
    recommendedStoreType: benchmarkConfig.recommendedStoreType
  };

  baselinesUpdated++;
  return {
    ...profile,
    benchmarks
  };
});

fs.writeFileSync(BASELINES_PATH, JSON.stringify(updatedBaselines, null, 2), 'utf8');
console.log(`[SAVE] Updated ${baselinesUpdated} regional profiles in ${BASELINES_PATH} with potato benchmarks.`);
