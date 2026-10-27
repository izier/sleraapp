const fs = require('fs');
const path = require('path');

const INGREDIENTS_PATH = path.join(__dirname, 'data', 'ingredients.json');

const COMMON_SUBSTITUTES = {
  shallot: ['red_onion', 'yellow_onion'],
  garlic: ['shallot', 'garlic_powder'],
  ginger: ['galangal', 'ginger_powder'],
  galangal: ['ginger'],
  turmeric: ['curry_powder', 'ginger'],
  bird_eye_chili: ['curly_red_chili', 'cayenne_pepper'],
  curly_red_chili: ['bird_eye_chili', 'large_red_chili'],
  large_red_chili: ['bell_pepper', 'curly_red_chili'],
  chicken: ['beef', 'tofu', 'tempeh'],
  chicken_breast: ['chicken_thigh', 'tofu'],
  chicken_thigh: ['chicken_breast', 'pork'],
  whole_chicken: ['chicken'],
  beef: ['lamb', 'chicken'],
  lamb: ['beef', 'goat'],
  pork: ['beef', 'chicken'],
  duck_egg: ['chicken_egg'],
  chicken_egg: ['duck_egg', 'quail_egg'],
  quail_egg: ['chicken_egg'],
  cooking_oil: ['coconut_oil', 'palm_cooking_oil', 'corn_oil'],
  coconut_oil: ['cooking_oil', 'olive_oil'],
  butter: ['margarine', 'coconut_oil'],
  sugar: ['palm_sugar', 'brown_sugar', 'honey'],
  palm_sugar: ['sugar', 'brown_sugar'],
  candlenut: ['macadamia', 'cashew'],
  coconut_milk: ['heavy_cream', 'evaporated_milk', 'yogurt'],
  lime: ['lemon', 'calamansi'],
  lemon: ['lime', 'apple_cider_vinegar'],
  soy_sauce: ['tamari', 'fish_sauce'],
  sweet_soy_sauce: ['soy_sauce', 'palm_sugar'],
  fish_sauce: ['soy_sauce', 'shrimp_paste'],
  shrimp_paste: ['fish_sauce', 'miso'],
  white_rice: ['brown_rice', 'quinoa', 'cauliflower_rice'],
  wheat_flour: ['rice_flour', 'all_purpose_flour'],
  tapioca_starch: ['cornstarch', 'potato_starch'],
  cornstarch: ['tapioca_starch', 'potato_starch'],
  yellow_tofu: ['white_tofu', 'tempeh'],
  white_tofu: ['yellow_tofu', 'tempeh'],
  tempeh: ['white_tofu', 'yellow_tofu', 'edamame'],
  spinach: ['water_spinach', 'bok_choy'],
  water_spinach: ['spinach', 'bok_choy'],
  bok_choy: ['mustard_greens', 'napa_cabbage'],
  mustard_greens: ['bok_choy', 'cabbage'],
  napa_cabbage: ['cabbage', 'bok_choy'],
  cabbage: ['napa_cabbage', 'lettuce'],
  carrot: ['pumpkin', 'sweet_potato'],
  potato: ['cassava', 'sweet_potato'],
  sweet_potato: ['potato', 'pumpkin'],
  tomato: ['cherry_tomato', 'tamarind'],
};

function main() {
  console.log('Reading raw ingredients from:', INGREDIENTS_PATH);
  const rawData = JSON.parse(fs.readFileSync(INGREDIENTS_PATH, 'utf8'));

  const refinedCatalog = rawData.map(item => {
    // 1. English-First Localization
    const enName = item.name?.en || item.ingredientId.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase());
    const idName = item.name?.id || item.primaryDisplayName || enName;
    const names = {
      en: enName,
      id: idName,
    };

    // 2. Variants
    const culinaryVariants = item.culinaryVariants || item.botanicalVariants || [];

    // 3. Combined Omnilingual Aliases
    const aliasSet = new Set();
    const candidateTerms = [
      ...(item.aliases || []),
      ...(item.searchTokens || []),
      enName,
      idName,
      item.ingredientId.replace(/_/g, ' '),
    ];

    for (const v of culinaryVariants) {
      candidateTerms.push(`${enName} ${v}`);
      candidateTerms.push(`${idName} ${v}`);
      candidateTerms.push(v);
    }

    for (const term of candidateTerms) {
      if (typeof term === 'string') {
        const cleaned = term.trim().toLowerCase();
        if (cleaned.length > 0) {
          aliasSet.add(cleaned);
        }
      }
    }
    const aliases = Array.from(aliasSet).sort();

    // 4. Units & Conversions
    const std = item.defaultUnit || 'kg';
    let imp = 'lb';
    if (std === 'l' || std === 'ml') imp = 'fl oz';
    else if (std === 'pcs') imp = 'pcs';

    let pieceUnitNames = { en: 'piece', id: 'buah' };
    if (['alliums'].includes(item.subCategory)) {
      pieceUnitNames = { en: 'clove', id: 'siung' };
    } else if (['poultry', 'finfish'].includes(item.subCategory) || item.category === 'proteins') {
      pieceUnitNames = { en: 'piece', id: 'ekor' };
    } else if (item.ingredientId.includes('egg')) {
      pieceUnitNames = { en: 'egg', id: 'butir' };
    } else if (['leafy_greens'].includes(item.subCategory)) {
      pieceUnitNames = { en: 'bunch', id: 'ikat' };
    } else if (item.ingredientId.includes('corn')) {
      pieceUnitNames = { en: 'ear', id: 'tongkol' };
    } else if (['fermented_soy'].includes(item.subCategory)) {
      pieceUnitNames = { en: 'block', id: 'potong' };
    }

    const pieceObj = item.pieceWeightGrams ? {
      weightGrams: item.pieceWeightGrams,
      names: pieceUnitNames,
    } : null;

    let density = null;
    if (item.category === 'staples' && item.subCategory === 'fats_oils') density = 0.92;
    else if (item.category === 'staples' && item.subCategory === 'flours_starches') density = 0.55;
    else if (item.category === 'staples' && item.subCategory === 'sweeteners') density = 0.85;
    else if (item.ingredientId.includes('milk') || item.subCategory === 'dairy') density = 1.03;
    else if (item.category === 'seasonings' && item.subCategory === 'sauces_pastes') density = 1.15;
    else if (item.ingredientId.includes('water') || item.ingredientId.includes('vinegar') || item.ingredientId.includes('broth')) density = 1.00;

    const units = {
      standard: std,
      imperial: imp,
      piece: pieceObj,
      densityGPerMl: density,
    };

    // 5. Storage
    let defLoc = 'pantry';
    if (['proteins', 'dairy_eggs'].includes(item.category) || ['fermented_soy'].includes(item.subCategory)) {
      defLoc = 'fridge';
    } else if (['leafy_greens', 'fungi', 'fresh_herbs'].includes(item.subCategory)) {
      defLoc = 'fridge';
    } else if (item.ingredientId.includes('frozen') || item.ingredientId.includes('ice_cream')) {
      defLoc = 'freezer';
    }

    const storage = {
      defaultLocation: defLoc,
      shelfLifeDays: item.shelfLifeDays || { ambient: 30, refrigerated: 60, frozen: 180 },
      guidelines: {
        en: item.storageGuideline?.en || `Store in a cool, dry ${defLoc}.`,
        id: item.storageGuideline?.id || `Simpan di tempat yang sejuk dan kering (${defLoc === 'fridge' ? 'kulkas' : defLoc === 'freezer' ? 'freezer' : 'suhu ruang'}).`,
      },
    };

    // 6. Nutrition
    const nutritionPer100g = item.nutritionPer100g || {
      calories: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
      fiber: 0,
      sugar: 0,
      sodium: 0,
    };

    // 7. Standardized Tags
    const allergenTags = item.allergenTags || item.allergens || [];
    const dietaryTags = [];
    if (item.dietaryFlags) {
      if (item.dietaryFlags.isHalal) dietaryTags.push('halal');
      if (item.dietaryFlags.isVegetarian) dietaryTags.push('vegetarian');
      if (item.dietaryFlags.isVegan) dietaryTags.push('vegan');
      if (item.dietaryFlags.isGlutenFree) dietaryTags.push('gluten_free');
      if (item.dietaryFlags.isDairyFree) dietaryTags.push('dairy_free');
    } else if (Array.isArray(item.dietaryTags)) {
      dietaryTags.push(...item.dietaryTags);
    }

    // 8. Substitutes
    const substitutes = COMMON_SUBSTITUTES[item.ingredientId] || item.substitutes || [];

    return {
      ingredientId: item.ingredientId,
      names: names,
      aliases: aliases,
      category: item.category,
      subCategory: item.subCategory,
      culinaryVariants: culinaryVariants,
      units: units,
      edibleYieldPercent: item.edibleYieldPercent ?? 100,
      cookingLossPercent: item.cookingLossPercent ?? 0,
      storage: storage,
      nutritionPer100g: nutritionPer100g,
      allergenTags: allergenTags,
      dietaryTags: dietaryTags,
      substitutes: substitutes,
      priceVolatility: item.priceVolatility || 'medium',
      commodityClassification: item.commodityClassification || {
        isStrategicCommodity: false,
        hsCode: '2106.90',
      },
    };
  });

  fs.writeFileSync(INGREDIENTS_PATH, JSON.stringify(refinedCatalog, null, 2), 'utf8');
  console.log(`Successfully migrated ${refinedCatalog.length} ingredients to the refined schema!`);
}

main();
