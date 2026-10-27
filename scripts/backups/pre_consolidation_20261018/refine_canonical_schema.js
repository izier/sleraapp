/**
 * Slera Food Intelligence - Canonical Ingredients Refinement Engine
 * 
 * Transforms canonical_100_ingredients.json into the international-ready,
 * fully decoupled schema fulfilling all 16 architectural specifications:
 * 1. ingredientId: Universal biological/culinary entity identifier
 * 2. name: Multilingual dictionary { en, id }
 * 3. botanicalVariants: Array of variant strings
 * 4. category: Top-level food category
 * 5. subCategory: Granular culinary classification
 * 6. defaultUnit, supportedUnits, allowedUnitFamilies: Multi-unit metric & imperial
 * 7. pieceWeightGrams & priceVolatility: Bridge count/mass & economic volatility
 * 8. searchTokens: Flat, unified deduplicated lowercase search tokens
 * 9. edibleYieldPercent, cookingLossPercent, shelfLifeDays: Professional culinary metrics
 * 10. storageGuideline: Multilingual map { en, id }
 * 11. nutritionPer100g: Standardized nutritional profile (calories, protein, carbs, fat, fiber, sugar, sodium)
 * 12. allergens: FDA/EU major allergen codes
 * 13. dietaryFlags: Boolean dietary profile (isHalal, isVegetarian, isVegan, isGlutenFree, isDairyFree)
 * 14. seasonalPeakMonths: Removed from canonical (belongs in regional layer)
 * 15. commodityClassification: International HS Code + strategic commodity flag
 * 16. countryCode: Removed from canonical (universal biological food entities)
 */

const fs = require('fs');
const path = require('path');

const CATALOG_PATH = path.join(__dirname, 'data', 'canonical_100_ingredients.json');
const rawCatalog = JSON.parse(fs.readFileSync(CATALOG_PATH, 'utf8'));

// ---------------------------------------------------------------------------
// 1. Bilingual Storage Guidelines Taxonomy
// ---------------------------------------------------------------------------
const STORAGE_MAP = {
  alliums: {
    en: "Store in a cool, dry, dark, well-ventilated basket. Do not store in sealed plastic bags or directly next to potatoes.",
    id: "Simpan di wadah berventilasi yang sejuk, kering, dan gelap. Jangan simpan dalam kantong plastik tertutup atau bersebelahan langsung dengan kentang."
  },
  rhizomes: {
    en: "Store unpeeled in a cool, dry pantry for 1-2 weeks, or wrap in dry paper towel and refrigerate up to 4 weeks.",
    id: "Simpan tanpa dikupas di tempat sejuk dan kering selama 1-2 minggu, atau bungkus dengan tisu kertas kering dan simpan di kulkas hingga 4 minggu."
  },
  fresh_herbs: {
    en: "Trim stem ends and place in a jar with 1 inch of water, or wrap loosely in damp paper towels inside a sealed container in the fridge.",
    id: "Potong ujung batang dan letakkan di toples berisi sedikit air, atau bungkus longgar dengan tisu kertas lembap di wadah tertutup di dalam kulkas."
  },
  dry_spices: {
    en: "Store in airtight glass or metal containers in a cool, dark cupboard away from stove heat and steam.",
    id: "Simpan dalam wadah kaca atau logam kedap udara di lemari yang sejuk dan gelap, jauh dari panas kompor dan uap air."
  },
  fresh_chilies: {
    en: "Remove green stems and store in an airtight container lined with dry paper towels in the refrigerator crisper drawer.",
    id: "Buang tangkai hijau dan simpan dalam wadah kedap udara yang dialasi tisu kertas kering di laci sayuran kulkas."
  },
  meat: {
    en: "Keep in the coldest compartment of the refrigerator (0-4°C) for 1-3 days, or freeze at -18°C in airtight vacuum packaging.",
    id: "Simpan di bagian terdingin kulkas (0-4°C) selama 1-3 hari, atau bekukan pada suhu -18°C dalam kemasan vakum kedap udara."
  },
  seafood: {
    en: "Store on shaved ice in refrigerator and prepare within 24-48 hours, or vacuum seal and freeze immediately.",
    id: "Simpan di atas es serut di kulkas dan olah dalam 24-48 jam, atau segel vakum dan bekukan segera."
  },
  tofu_tempeh: {
    en: "Keep tempeh refrigerated in breathable wrap. Store tofu submerged in clean cold water in refrigerator, changing water daily.",
    id: "Simpan tempe di kulkas dengan pembungkus yang bernapas. Simpan tahu terendam dalam air dingin bersih di kulkas, ganti air setiap hari."
  },
  eggs: {
    en: "Store pointed end down in original carton in main refrigerator body (not door) to maintain steady temperature.",
    id: "Simpan dengan ujung runcing menghadap ke bawah di dalam karton di rak utama kulkas (bukan di pintu) agar suhu stabil."
  },
  leafy_greens: {
    en: "Wrap in absorbent paper towel inside a perforated container in the vegetable crisper. Avoid washing until immediately before cooking.",
    id: "Bungkus dengan tisu dapur penyerap di dalam wadah berlubang di laci sayuran. Hindari mencuci sayuran sampai sesaat sebelum dimasak."
  },
  roots_tubers: {
    en: "Store in a cool, dry, dark, well-ventilated pantry away from onions. Never refrigerate raw potatoes.",
    id: "Simpan di tempat sejuk, kering, gelap, dan berventilasi baik, jauh dari bawang. Jangan simpan kentang mentah di dalam kulkas."
  },
  fruits: {
    en: "Keep at room temperature until ripe, then refrigerate to prolong freshness. Store citrus in refrigerator crisper.",
    id: "Simpan pada suhu ruang hingga matang, lalu masukkan ke kulkas untuk memperpanjang kesegaran. Simpan jeruk di laci buah kulkas."
  },
  dry_staples: {
    en: "Store in airtight food-grade containers in a cool, dark, dry pantry away from moisture, heat, and pantry pests.",
    id: "Simpan dalam wadah food-grade kedap udara di tempat sejuk, gelap, dan kering, jauh dari kelembapan, panas, dan kutu beras."
  },
  fats_oils: {
    en: "Store tightly sealed in a dark cupboard away from direct sunlight and stove heat to prevent oxidation and rancidity.",
    id: "Simpan tertutup rapat di lemari gelap, jauh dari sinar matahari langsung dan panas kompor untuk mencegah oksidasi dan bau tengik."
  },
  default: {
    en: "Store in a cool, dry, well-ventilated pantry away from direct sunlight.",
    id: "Simpan di tempat sejuk, kering, dan berventilasi baik, jauh dari sinar matahari langsung."
  }
};

// ---------------------------------------------------------------------------
// 2. Harmonized System (HS) Codes Classification
// ---------------------------------------------------------------------------
const HS_CODE_MAP = {
  shallot: '0703.10',
  garlic: '0703.20',
  bird_eye_chili: '0709.60',
  curly_red_chili: '0709.60',
  large_red_chili: '0709.60',
  green_chili: '0709.60',
  chicken_egg: '0407.21',
  duck_egg: '0407.29',
  quail_egg: '0407.29',
  salted_duck_egg: '0407.90',
  omega_egg: '0407.21',
  chicken: '0207.11',
  chicken_breast: '0207.13',
  chicken_thigh: '0207.13',
  chicken_fillet: '0207.13',
  whole_chicken: '0207.11',
  beef: '0201.30',
  beef_sirloin: '0201.30',
  beef_tenderloin: '0201.30',
  beef_ribs: '0201.20',
  ground_beef: '0201.30',
  white_rice: '1006.30',
  brown_rice: '1006.20',
  glutinous_rice: '1006.30',
  cooking_oil: '1511.90',
  palm_oil: '1511.90',
  coconut_oil: '1513.19',
  wheat_flour: '1101.00',
  rice_flour: '1102.90',
  sugar: '1701.99',
  brown_sugar: '1701.13',
  palm_sugar: '1702.90',
  onion: '0703.10',
  bombay_onion: '0703.10',
  scallion: '0703.90',
  leek: '0703.90',
  chives: '0703.90',
  potato: '0701.90',
  sweet_potato: '0714.20',
  cassava: '0714.10',
  carrot: '0706.10',
  tomato: '0702.00',
  cucumber: '0707.00',
  eggplant: '0709.30',
  cabbage: '0704.90',
  chinese_cabbage: '0704.90',
  cauliflower: '0704.10',
  broccoli: '0704.10',
  spinach: '0709.70',
  water_spinach: '0709.99',
  mustard_greens: '0704.90',
  bok_choy: '0704.90',
  lettuce: '0705.11',
  long_beans: '0708.20',
  french_beans: '0708.20',
  bean_sprouts: '0708.90',
  corn: '1005.90',
  sweet_corn: '0709.99',
  mushroom: '0709.51',
  oyster_mushroom: '0709.59',
  button_mushroom: '0709.51',
  ginger: '0910.11',
  turmeric: '0910.30',
  galangal: '0910.99',
  aromatic_ginger: '0910.99',
  lemongrass: '1211.90',
  kaffir_lime_leaves: '1211.90',
  bay_leaves: '0910.99',
  coriander_seed: '0909.21',
  white_pepper: '0904.11',
  black_pepper: '0904.11',
  nutmeg: '0908.11',
  clove: '0907.10',
  cinnamon: '0906.11',
  star_anise: '0909.61',
  cardamom: '0908.31',
  candlenut: '0802.99',
  tamarind: '0813.40',
  salt: '2501.00',
  shrimp: '0306.17',
  prawn: '0306.17',
  squid: '0307.43',
  milkfish: '0302.89',
  catfish: '0302.72',
  tilapia: '0302.71',
  snapper: '0302.89',
  tuna: '0302.31',
  mackerel: '0302.44',
  salmon: '0302.14',
  tofu: '2106.90',
  tempeh: '2106.90',
  yellow_tofu: '2106.90',
  white_tofu: '2106.90',
  soybeans: '1201.90',
  peanuts: '1202.42',
  mung_beans: '0713.31',
  fresh_milk: '0401.20',
  condensed_milk: '0402.99',
  butter: '0405.10',
  cheddar_cheese: '0406.90',
  mozzarella_cheese: '0406.10',
  coconut_milk: '2008.19',
  soy_sauce: '2103.10',
  sweet_soy_sauce: '2103.10',
  fish_sauce: '2103.90',
  oyster_sauce: '2103.90',
  instant_noodles: '1902.30',
  vermicelli: '1902.19',
  glass_noodles: '1902.19',
  tea: '0902.10',
  ground_coffee: '0901.21'
};

function getCategoryHsFallback(category) {
  switch (category) {
    case 'produce':
    case 'vegetables':
    case 'aromatics':
      return '0709.99';
    case 'chilies':
      return '0709.60';
    case 'fruits':
      return '0810.90';
    case 'spices':
    case 'seasonings':
      return '0910.99';
    case 'staples':
      return '1008.90';
    case 'proteins':
      return '0208.90';
    case 'tofu_tempeh':
      return '2106.90';
    case 'dairy_eggs':
      return '0406.90';
    case 'packaged':
      return '2106.90';
    default:
      return '2106.90';
  }
}

// ---------------------------------------------------------------------------
// 3. SubCategory Taxonomy Classifier
// ---------------------------------------------------------------------------
function resolveSubCategory(category, id, existing) {
  if (existing) return existing;
  if (category === 'aromatics') {
    if (id.includes('shallot') || id.includes('garlic') || id.includes('onion') || id.includes('scallion') || id.includes('leek') || id.includes('chive')) return 'alliums';
    if (id.includes('ginger') || id.includes('galangal') || id.includes('turmeric') || id.includes('kencur') || id.includes('temulawak') || id.includes('fingerroot')) return 'rhizomes';
    if (id.includes('leaf') || id.includes('salam') || id.includes('pandan') || id.includes('lemongrass') || id.includes('basil') || id.includes('celery')) return 'fresh_herbs';
    return 'dry_spices';
  }
  if (category === 'chilies') {
    if (id.includes('powder') || id.includes('flake') || id.includes('dry')) return 'processed_chilies';
    return 'fresh_chilies';
  }
  if (category === 'proteins') {
    if (id.includes('egg') && id !== 'eggplant') return 'eggs';
    if (id.includes('beef') || id.includes('oxtail') || id.includes('goat') || id.includes('lamb') || id.includes('mutton')) return 'red_meat';
    if (id.includes('chicken') || id.includes('duck') || id.includes('quail')) return 'poultry';
    if (id.includes('fish') || id.includes('tuna') || id.includes('mackerel') || id.includes('snapper') || id.includes('catfish') || id.includes('gourami') || id.includes('anchovy')) return 'finfish';
    if (id.includes('shrimp') || id.includes('prawn') || id.includes('crab') || id.includes('lobster')) return 'crustaceans';
    if (id.includes('squid') || id.includes('cuttlefish') || id.includes('octopus') || id.includes('clam') || id.includes('mussel')) return 'molluscs';
    return 'meat';
  }
  if (category === 'tofu_tempeh') return 'fermented_soy';
  if (category === 'dairy_eggs') {
    if (id.includes('egg')) return 'eggs';
    if (id.includes('cheese')) return 'cheese';
    return 'dairy';
  }
  if (category === 'vegetables') {
    if (id.includes('spinach') || id.includes('kangkung') || id.includes('kale') || id.includes('cabbage') || id.includes('mustard') || id.includes('lettuce') || id.includes('cassava_leaf')) return 'leafy_greens';
    if (id.includes('bean') || id.includes('pea') || id.includes('edamame') || id.includes('sprout')) return 'legumes_pods';
    if (id.includes('eggplant') || id.includes('tomato') || id.includes('cucumber') || id.includes('chayote') || id.includes('pumpkin') || id.includes('gourd') || id.includes('okra') || id.includes('corn')) return 'fruiting_vegetables';
    if (id.includes('carrot') || id.includes('radish') || id.includes('potato') || id.includes('cassava') || id.includes('sweet_potato') || id.includes('yam') || id.includes('taro')) return 'roots_tubers';
    if (id.includes('mushroom')) return 'fungi';
    return 'vegetables';
  }
  if (category === 'fruits') {
    if (id.includes('lime') || id.includes('lemon') || id.includes('orange') || id.includes('calamansi')) return 'citrus';
    return 'tropical_fruits';
  }
  if (category === 'staples') {
    if (id.includes('rice') && !id.includes('flour')) return 'grains';
    if (id.includes('flour') || id.includes('starch')) return 'flours_starches';
    if (id.includes('noodle') || id.includes('vermicelli') || id.includes('pasta')) return 'noodles_pasta';
    if (id.includes('oil') || id.includes('butter') || id.includes('margarine')) return 'fats_oils';
    if (id.includes('sugar')) return 'sweeteners';
    if (id.includes('salt')) return 'salts';
    return 'staples';
  }
  if (category === 'seasonings') {
    if (id.includes('soy_sauce') || id.includes('kecap') || id.includes('sauce') || id.includes('paste')) return 'sauces_pastes';
    if (id.includes('bouillon') || id.includes('stock') || id.includes('msg')) return 'enhancers';
    if (id.includes('vinegar')) return 'acidulants';
    return 'condiments';
  }
  return 'packaged_goods';
}

// ---------------------------------------------------------------------------
// 4. Piece Weight in Grams (Count <-> Mass Bridge)
// ---------------------------------------------------------------------------
function resolvePieceWeightGrams(id, baseUnit, existingGrams) {
  if (typeof existingGrams === 'number' && existingGrams > 0) return existingGrams;

  if (id === 'shallot') return 15;
  if (id === 'garlic') return 5;
  if (id === 'chicken_egg' || id === 'omega_egg') return 60;
  if (id === 'duck_egg' || id === 'salted_duck_egg') return 70;
  if (id === 'quail_egg') return 10;
  if (id.includes('lime') || id.includes('lemon')) return 45;
  if (id.includes('tomato')) return 80;
  if (id === 'onion' || id.includes('bombay') || id.includes('red_onion')) return 120;
  if (id.includes('potato')) return 150;
  if (id.includes('carrot')) return 100;
  if (id.includes('cucumber')) return 150;
  if (id.includes('eggplant')) return 200;
  if (id.includes('tofu')) return 150;
  if (id.includes('tempeh')) return 200;
  if (id.includes('corn')) return 250;
  if (id.includes('coconut')) return 400;
  if (id === 'whole_chicken') return 1000;
  if (id.includes('chili') && !id.includes('powder')) return 5;

  if (baseUnit === 'pcs') return 100;
  return null;
}

// ---------------------------------------------------------------------------
// 5. Units & Unit Families (Metric + Imperial)
// ---------------------------------------------------------------------------
function resolveUnits(baseUnit, defaultUnit, unitFamily, pieceWeightGrams, id) {
  const primaryUnit = defaultUnit || baseUnit || 'kg';

  if (unitFamily === 'volume' || primaryUnit === 'l') {
    return {
      defaultUnit: 'l',
      supportedUnits: ['l', 'ml', 'fl_oz', 'cup', 'tbsp', 'tsp'],
      allowedUnitFamilies: ['volume', 'mass']
    };
  }

  if (unitFamily === 'count' || primaryUnit === 'pcs' || primaryUnit === 'pack') {
    if (primaryUnit === 'pack') {
      return {
        defaultUnit: 'pack',
        supportedUnits: ['pack', 'pcs', 'box'],
        allowedUnitFamilies: ['count']
      };
    }
    const supported = ['pcs', 'pack'];
    if (id.includes('egg')) supported.push('dozen');
    if (pieceWeightGrams) supported.push('kg', 'g', 'lb', 'oz');
    return {
      defaultUnit: 'pcs',
      supportedUnits: supported,
      allowedUnitFamilies: pieceWeightGrams ? ['count', 'mass'] : ['count']
    };
  }

  // mass (kg, etc.)
  if (pieceWeightGrams) {
    const supported = ['kg', 'g', 'lb', 'oz', 'pcs'];
    if (id.includes('egg')) supported.push('dozen');
    return {
      defaultUnit: 'kg',
      supportedUnits: supported,
      allowedUnitFamilies: ['mass', 'count']
    };
  }

  return {
    defaultUnit: 'kg',
    supportedUnits: ['kg', 'g', 'lb', 'oz'],
    allowedUnitFamilies: ['mass']
  };
}

// ---------------------------------------------------------------------------
// 6. Botanical Variants Parser
// ---------------------------------------------------------------------------
function parseVariants(rawVariant, existingVariants) {
  if (Array.isArray(existingVariants) && existingVariants.length > 0) {
    return existingVariants;
  }
  if (!rawVariant) return [];
  if (Array.isArray(rawVariant)) {
    return rawVariant.map(v => String(v).trim()).filter(Boolean);
  }
  const parts = String(rawVariant)
    .split(/[\/,]/)
    .map(p => p.trim())
    .filter(p => p.length > 0 && !['-', 'N/A', 'None', 'null', 'undefined'].includes(p));
  return Array.from(new Set(parts));
}

// ---------------------------------------------------------------------------
// 7. Allergens & Dietary Flags
// ---------------------------------------------------------------------------
function resolveAllergensAndDietary(category, subCategory, id, rawAllergens, rawDietary) {
  const allergens = Array.isArray(rawAllergens) ? [...rawAllergens] : [];

  if (subCategory === 'finfish') allergens.push('fish');
  if (subCategory === 'crustaceans') allergens.push('crustaceans');
  if (subCategory === 'molluscs') allergens.push('molluscs');
  if (subCategory === 'eggs' || (id.includes('egg') && id !== 'eggplant')) allergens.push('egg');
  if (subCategory === 'dairy' || subCategory === 'cheese') allergens.push('dairy');
  if (id.includes('milk') && id !== 'coconut_milk' && id !== 'milkfish') allergens.push('dairy');
  if (id.includes('cheese') || id === 'butter') allergens.push('dairy');
  if (category === 'tofu_tempeh' || id.includes('soy') || id.includes('edamame')) allergens.push('soybeans');
  if ((id.includes('wheat') || id.includes('flour') || id.includes('noodle') || id.includes('pasta') || id.includes('bread')) &&
      !id.includes('rice') && !id.includes('tapioca') && !id.includes('corn')) {
    allergens.push('wheat_gluten');
  }
  if (id.includes('peanut')) allergens.push('peanuts');
  if (id.includes('sesame')) allergens.push('sesame');
  if (id.includes('candlenut') || id.includes('cashew') || id.includes('almond') || id.includes('walnut')) allergens.push('tree_nuts');
  if (id.includes('shrimp_paste') || id.includes('terasi') || id.includes('petis')) allergens.push('crustaceans');
  if (id.includes('oyster_sauce')) allergens.push('molluscs');

  const uniqueAllergens = Array.from(new Set(allergens));

  const isMeat = category === 'proteins' || id.includes('bouillon') || id.includes('shrimp_paste') || id.includes('oyster');
  const isHalal = !id.includes('pork') && !id.includes('lard') && !id.includes('alcohol') && !id.includes('wine') && !id.includes('mirin');
  const isVegetarian = !isMeat;
  const isVegan = !isMeat && subCategory !== 'eggs' && !id.includes('egg') && !uniqueAllergens.includes('dairy') && !id.includes('honey');
  const isGlutenFree = !uniqueAllergens.includes('wheat_gluten');
  const isDairyFree = !uniqueAllergens.includes('dairy') && !uniqueAllergens.includes('milk');

  return {
    allergens: uniqueAllergens,
    dietaryFlags: {
      isHalal: rawDietary?.isHalal !== undefined ? rawDietary.isHalal : isHalal,
      isVegetarian: rawDietary?.isVegetarian !== undefined ? rawDietary.isVegetarian : isVegetarian,
      isVegan: isVegan,
      isGlutenFree: isGlutenFree,
      isDairyFree: isDairyFree,
    }
  };
}

// ---------------------------------------------------------------------------
// 8. Storage Guidelines Resolution
// ---------------------------------------------------------------------------
function resolveStorageGuideline(category, subCategory, id) {
  if (subCategory === 'alliums') return STORAGE_MAP.alliums;
  if (subCategory === 'rhizomes') return STORAGE_MAP.rhizomes;
  if (subCategory === 'fresh_herbs') return STORAGE_MAP.fresh_herbs;
  if (subCategory === 'dry_spices') return STORAGE_MAP.dry_spices;
  if (subCategory === 'fresh_chilies' || category === 'chilies') return STORAGE_MAP.fresh_chilies;
  if (subCategory === 'eggs' || (id.includes('egg') && id !== 'eggplant')) return STORAGE_MAP.eggs;
  if (subCategory === 'red_meat' || subCategory === 'poultry') return STORAGE_MAP.meat;
  if (subCategory === 'finfish' || subCategory === 'crustaceans' || subCategory === 'molluscs') return STORAGE_MAP.seafood;
  if (category === 'tofu_tempeh') return STORAGE_MAP.tofu_tempeh;
  if (subCategory === 'leafy_greens') return STORAGE_MAP.leafy_greens;
  if (subCategory === 'roots_tubers') return STORAGE_MAP.roots_tubers;
  if (category === 'fruits') return STORAGE_MAP.fruits;
  if (['grains', 'flours_starches', 'noodles_pasta'].includes(subCategory) || category === 'staples') return STORAGE_MAP.dry_staples;
  if (subCategory === 'fats_oils') return STORAGE_MAP.fats_oils;
  return STORAGE_MAP.default;
}

// ---------------------------------------------------------------------------
// 9. Detailed Nutrition per 100g
// ---------------------------------------------------------------------------
function resolveNutritionDetailed(category, subCategory, id, existing) {
  if (existing && typeof existing === 'object' && typeof existing.calories === 'number') {
    return {
      calories: existing.calories,
      protein: existing.protein ?? 0,
      carbs: existing.carbs ?? 0,
      fat: existing.fat ?? 0,
      fiber: existing.fiber ?? 0,
      sugar: existing.sugar ?? 0,
      sodium: existing.sodium ?? 0,
    };
  }

  if (subCategory === 'red_meat') return { calories: 250, protein: 26.0, carbs: 0.0, fat: 15.0, fiber: 0.0, sugar: 0.0, sodium: 72 };
  if (subCategory === 'poultry') return { calories: 165, protein: 31.0, carbs: 0.0, fat: 3.6, fiber: 0.0, sugar: 0.0, sodium: 74 };
  if (subCategory === 'finfish') return { calories: 110, protein: 22.0, carbs: 0.0, fat: 2.0, fiber: 0.0, sugar: 0.0, sodium: 60 };
  if (subCategory === 'crustaceans') return { calories: 99, protein: 24.0, carbs: 0.2, fat: 0.3, fiber: 0.0, sugar: 0.0, sodium: 111 };
  if (subCategory === 'molluscs') return { calories: 92, protein: 15.6, carbs: 3.1, fat: 1.4, fiber: 0.0, sugar: 0.0, sodium: 44 };
  if (id.includes('tempeh')) return { calories: 192, protein: 20.3, carbs: 7.6, fat: 10.8, fiber: 4.8, sugar: 0.5, sodium: 9 };
  if (id.includes('tofu')) return { calories: 76, protein: 8.1, carbs: 1.9, fat: 4.8, fiber: 0.3, sugar: 0.5, sodium: 7 };
  if (subCategory === 'eggs' || id.includes('egg')) return { calories: 143, protein: 12.6, carbs: 0.7, fat: 9.5, fiber: 0.0, sugar: 0.4, sodium: 142 };
  if (subCategory === 'cheese') return { calories: 402, protein: 25.0, carbs: 1.3, fat: 33.0, fiber: 0.0, sugar: 0.5, sodium: 621 };
  if (subCategory === 'dairy') return { calories: 64, protein: 3.3, carbs: 4.8, fat: 3.6, fiber: 0.0, sugar: 4.8, sodium: 43 };
  if (subCategory === 'leafy_greens') return { calories: 23, protein: 2.9, carbs: 3.6, fat: 0.4, fiber: 2.2, sugar: 0.4, sodium: 24 };
  if (subCategory === 'roots_tubers') return { calories: 77, protein: 2.0, carbs: 17.5, fat: 0.1, fiber: 2.1, sugar: 0.8, sodium: 6 };
  if (category === 'vegetables') return { calories: 30, protein: 1.8, carbs: 6.0, fat: 0.2, fiber: 2.5, sugar: 2.5, sodium: 15 };
  if (category === 'fruits') return { calories: 52, protein: 0.5, carbs: 13.8, fat: 0.2, fiber: 2.4, sugar: 10.4, sodium: 1 };
  if (id.includes('shallot')) return { calories: 72, protein: 2.5, carbs: 16.8, fat: 0.1, fiber: 3.2, sugar: 7.9, sodium: 12 };
  if (id.includes('garlic')) return { calories: 149, protein: 6.4, carbs: 33.1, fat: 0.5, fiber: 2.1, sugar: 1.0, sodium: 17 };
  if (category === 'aromatics' || category === 'chilies') return { calories: 45, protein: 1.9, carbs: 9.0, fat: 0.5, fiber: 2.8, sugar: 4.0, sodium: 8 };
  if (id.includes('rice')) return { calories: 360, protein: 6.8, carbs: 79.0, fat: 0.6, fiber: 0.6, sugar: 0.1, sodium: 1 };
  if (id.includes('flour') || id.includes('wheat')) return { calories: 364, protein: 10.3, carbs: 76.0, fat: 1.0, fiber: 2.7, sugar: 0.3, sodium: 2 };
  if (id.includes('noodle')) return { calories: 450, protein: 9.0, carbs: 62.0, fat: 18.0, fiber: 3.0, sugar: 2.0, sodium: 1200 };
  if (id.includes('oil')) return { calories: 884, protein: 0.0, carbs: 0.0, fat: 100.0, fiber: 0.0, sugar: 0.0, sodium: 0 };
  if (id.includes('sugar')) return { calories: 387, protein: 0.0, carbs: 100.0, fat: 0.0, fiber: 0.0, sugar: 100.0, sodium: 1 };
  if (id.includes('salt')) return { calories: 0, protein: 0.0, carbs: 0.0, fat: 0.0, fiber: 0.0, sugar: 0.0, sodium: 38758 };
  return { calories: 120, protein: 3.0, carbs: 18.0, fat: 3.5, fiber: 1.5, sugar: 2.0, sodium: 200 };
}

// ---------------------------------------------------------------------------
// 10. Search Tokens Aggregator
// ---------------------------------------------------------------------------
function buildSearchTokens(item, variants) {
  const tokens = new Set();
  if (item.ingredientId) {
    tokens.add(item.ingredientId.toLowerCase().replace(/_/g, ' '));
    tokens.add(item.ingredientId.toLowerCase());
  }
  if (item.name?.id) tokens.add(item.name.id.toLowerCase().trim());
  if (item.name?.en) tokens.add(item.name.en.toLowerCase().trim());

  if (item.synonyms) {
    if (Array.isArray(item.synonyms.id)) {
      item.synonyms.id.forEach(s => {
        if (s && typeof s === 'string') tokens.add(s.toLowerCase().trim());
      });
    }
    if (Array.isArray(item.synonyms.en)) {
      item.synonyms.en.forEach(s => {
        if (s && typeof s === 'string') tokens.add(s.toLowerCase().trim());
      });
    }
  }

  if (Array.isArray(item.searchTokens)) {
    item.searchTokens.forEach(t => {
      if (t && typeof t === 'string') tokens.add(t.toLowerCase().trim());
    });
  }

  if (Array.isArray(variants)) {
    variants.forEach(v => {
      if (v && typeof v === 'string') {
        const vClean = v.toLowerCase().trim();
        tokens.add(vClean);
        if (item.name?.id) tokens.add(`${item.name.id.toLowerCase().trim()} ${vClean}`);
        if (item.name?.en) tokens.add(`${vClean} ${item.name.en.toLowerCase().trim()}`);
      }
    });
  }

  return Array.from(tokens).filter(t => t.length > 0);
}

// ---------------------------------------------------------------------------
// 11. Refinement Core Transformation
// ---------------------------------------------------------------------------
function refineCanonicalIngredient(item) {
  const subCategory = resolveSubCategory(item.category, item.ingredientId, item.subCategory);
  const pieceWeightGrams = resolvePieceWeightGrams(item.ingredientId, item.baseUnit, item.referenceGrams || item.pieceWeightGrams);
  const unitConfig = resolveUnits(item.baseUnit, item.defaultUnit, item.unitFamily, pieceWeightGrams, item.ingredientId);
  const variants = parseVariants(item.botanicalVariant, item.botanicalVariants);
  const searchTokens = buildSearchTokens(item, variants);
  const { allergens, dietaryFlags } = resolveAllergensAndDietary(item.category, subCategory, item.ingredientId, item.allergens, item.dietaryFlags);
  const storageGuideline = resolveStorageGuideline(item.category, subCategory, item.ingredientId, item.storageGuideline);
  const nutrition = resolveNutritionDetailed(item.category, subCategory, item.ingredientId, item.nutritionPer100g);

  const isStrategic = item.commodityClassification
    ? Boolean(item.commodityClassification.isStrategicCommodity)
    : Boolean(item.badanPangan?.isStrategic);

  const hsCode = item.commodityClassification?.hsCode || HS_CODE_MAP[item.ingredientId] || getCategoryHsFallback(item.category);

  return {
    ingredientId: item.ingredientId,
    name: {
      en: item.name?.en || item.ingredientId,
      id: item.name?.id || item.ingredientId
    },
    botanicalVariants: variants,
    category: item.category,
    subCategory: subCategory,
    defaultUnit: unitConfig.defaultUnit,
    supportedUnits: unitConfig.supportedUnits,
    allowedUnitFamilies: unitConfig.allowedUnitFamilies,
    pieceWeightGrams: pieceWeightGrams,
    priceVolatility: item.priceVolatility || item.volatilityTier || 'medium',
    searchTokens: searchTokens,
    edibleYieldPercent: item.edibleYieldPercent || 100,
    cookingLossPercent: item.cookingLossPercent ?? 0,
    shelfLifeDays: {
      ambient: item.shelfLifeDays?.ambient ?? 7,
      refrigerated: item.shelfLifeDays?.refrigerated ?? 14,
      frozen: item.shelfLifeDays?.frozen ?? 90
    },
    storageGuideline: storageGuideline,
    nutritionPer100g: nutrition,
    allergens: allergens,
    dietaryFlags: dietaryFlags,
    commodityClassification: {
      isStrategicCommodity: isStrategic,
      hsCode: hsCode
    }
  };
}

console.log(`Processing ${rawCatalog.length} canonical ingredients...`);
const refinedCatalog = rawCatalog.map(refineCanonicalIngredient);

// Write formatted JSON with 2 spaces indent
fs.writeFileSync(CATALOG_PATH, JSON.stringify(refinedCatalog, null, 2) + '\n', 'utf8');
console.log(`Successfully refined ${refinedCatalog.length} ingredients to ${CATALOG_PATH}`);
