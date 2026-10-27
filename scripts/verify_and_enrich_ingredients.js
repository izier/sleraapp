const fs = require('fs');
const path = require('path');

const INGREDIENTS_PATH = path.join(__dirname, 'data', 'ingredients.json');

// Helper to clean aliases
function cleanAliases(rawAliases, id, names) {
  const result = new Set();
  
  // Base terms (without underscores)
  result.add(id.replace(/_/g, ' ').toLowerCase());
  if (names?.en) {
    names.en.split('/').forEach(p => {
      const c = p.trim().toLowerCase();
      if (c.length > 1) result.add(c);
    });
  }
  if (names?.id) {
    names.id.split('/').forEach(p => {
      const c = p.trim().toLowerCase();
      if (c.length > 1) result.add(c);
    });
  }

  for (const raw of (rawAliases || [])) {
    if (!raw || typeof raw !== 'string') continue;
    const parts = raw.split('/').map(p => p.trim().toLowerCase());
    for (const part of parts) {
      if (!part || part.length <= 1) continue;
      const normalized = part.replace(/\s+/g, ' ').trim();
      
      // Filter out redundant word repeats (e.g. 'broiler broiler chicken', 'putih putih')
      const words = normalized.split(' ');
      let hasRepetition = false;
      for (let i = 0; i < words.length - 1; i++) {
        if (words[i] === words[i+1] && words[i].length > 2) {
          hasRepetition = true;
          break;
        }
      }
      if (!hasRepetition) {
        result.add(normalized);
      }
    }
  }

  return Array.from(result).sort();
}

// Cooking methods and flavor mapping by category and subcategory
function getCulinaryProfile(item) {
  const id = item.ingredientId;
  const cat = item.category;
  const sub = item.subCategory;

  if (id === 'chicken') {
    return {
      cookingMethods: ['deep_frying', 'grilling', 'roasting', 'stir_frying', 'pan_frying'],
      texture: 'tender_juicy',
      flavorProfile: ['savory', 'mild']
    };
  }
  if (id === 'whole_chicken') {
    return {
      cookingMethods: ['slow_braising', 'stewing', 'pressure_cooking', 'soup_broth'],
      texture: 'firm_fibrous',
      flavorProfile: ['rich_umami', 'savory']
    };
  }
  if (cat === 'chilies') {
    return {
      cookingMethods: ['raw_crushed', 'sauteing', 'grinding', 'frying', 'pickling'],
      texture: 'crisp_seedy',
      flavorProfile: ['spicy', 'pungent', 'sharp']
    };
  }
  if (cat === 'aromatics') {
    return {
      cookingMethods: ['sauteing', 'bruising', 'grinding', 'infusing'],
      texture: 'fibrous',
      flavorProfile: ['aromatic', 'pungent', 'fragrant']
    };
  }
  if (sub === 'red_meat') {
    return {
      cookingMethods: ['braising', 'slow_stewing', 'grilling', 'stir_frying'],
      texture: 'meaty_dense',
      flavorProfile: ['savory', 'rich_umami']
    };
  }
  if (sub === 'poultry') {
    return {
      cookingMethods: ['frying', 'boiling', 'grilling', 'braising'],
      texture: 'tender',
      flavorProfile: ['savory']
    };
  }
  if (sub === 'finfish') {
    return {
      cookingMethods: ['frying', 'steaming', 'grilling', 'soup_boiling'],
      texture: 'flaky_soft',
      flavorProfile: ['seafood_savory', 'sweet']
    };
  }
  if (sub === 'crustaceans' || sub === 'molluscs') {
    return {
      cookingMethods: ['quick_sauteing', 'boiling', 'grilling', 'deep_frying'],
      texture: 'springy_firm',
      flavorProfile: ['sweet_briny', 'umami']
    };
  }
  if (sub === 'leafy_greens') {
    return {
      cookingMethods: ['quick_stir_frying', 'blanching', 'soup_simmering'],
      texture: 'tender_crisp',
      flavorProfile: ['fresh', 'earthy', 'mineral']
    };
  }
  if (cat === 'staples') {
    return {
      cookingMethods: ['steaming', 'boiling', 'baking', 'kneading'],
      texture: sub === 'grains' ? 'fluffy_chewy' : 'smooth',
      flavorProfile: ['neutral', 'starchy']
    };
  }
  if (cat === 'seasonings') {
    return {
      cookingMethods: ['seasoning', 'diluting', 'marinating', 'simmering'],
      texture: 'liquid_paste',
      flavorProfile: ['savory', 'umami', 'condiment']
    };
  }

  // Default fallback
  return {
    cookingMethods: ['sauteing', 'simmering', 'boiling'],
    texture: 'standard',
    flavorProfile: ['balanced']
  };
}

// Bilingual culinary notes for distinguishing and usage
function getCulinaryNotes(item) {
  const id = item.ingredientId;
  if (id === 'chicken') {
    return {
      en: 'Commercial fast-growing broiler chicken (Ayam Ras/Pedaging). Tender, juicy, with higher fat content (~13g/100g) and higher cooking water loss (~25%). Ideal for crispy fried chicken, grilling, and quick stir-fries.',
      id: 'Ayam ras pedaging cepat panen dengan daging empuk, lembut, dan kandungan lemak lebih tinggi (~13g/100g). Mengalami penyusutan air lebih banyak (~25%). Sangat cocok untuk ayam goreng krispi, ayam bakar, dan tumisan cepat.'
    };
  }
  if (id === 'whole_chicken') {
    return {
      en: 'Indigenous free-range native chicken (Ayam Kampung). Lean, muscular, low fat (~4.8g/100g) with dense bones yielding deep savory umami broth. Lower water shrinkage (~16%) but requires longer stewing or pressure cooking. The gold standard for soto, opor, ayam betutu, and kalasan.',
      id: 'Ayam kampung asli bertulang padat, berotot liat, dan sangat rendah lemak (~4.8g/100g). Menghasilkan kaldu gurih pekat dengan penyusutan air rendah (~16%), namun membutuhkan waktu masak lebih lama atau dipresto. Pilihan utama untuk soto ayam, opor, ayam betutu, dan ayam goreng kalasan.'
    };
  }
  if (id === 'bird_eye_chili') {
    return {
      en: "Small, intensely hot red bird's eye chili (50,000–100,000 SHU). Primary chili for spicy sambal ulek, sambal bawang, and seblak.",
      id: 'Cabai rawit merah kecil dengan kepedasan tajam tinggi (50.000–100.000 SHU). Bahan utama aneka sambal ulek, sambal bawang, dan seblak.'
    };
  }
  if (id === 'curly_red_chili') {
    return {
      en: 'Slender, wrinkled red chili with robust capsaicin aroma and vibrant red color. Essential for balado, rendang base, and classic sambal.',
      id: 'Cabai merah keriting dengan aroma khas dan warna merah pekat. Kunci bumbu balado, gulai, rendang, dan sambal goreng.'
    };
  }
  if (id === 'shallot') {
    return {
      en: 'Fundamental Indonesian allium (Bawang Merah). Provides natural sweetness, fragrance, and savory depth when fried or ground into bumbu.',
      id: 'Bumbu dasar dapur Indonesia beraroma wangi manis gurih saat ditumis halus atau dijadikan taburan bawang goreng.'
    };
  }
  if (id === 'garlic') {
    return {
      en: 'Essential savory allium. Used as foundational bumbu aromatics alongside shallots.',
      id: 'Bumbu dapur utama beraroma tajam gurih pendamping wajib bawang merah di hampir semua hidangan tumis dan kuah.'
    };
  }

  // Generic notes derived from names and category
  return {
    en: `Quality culinary ${item.names?.en || id} for home cooking and food preparation.`,
    id: `Bahan pangan ${item.names?.id || id} berkualitas untuk kebutuhan memasak dan kuliner harian.`
  };
}

function refineData() {
  console.log('Loading ingredients from:', INGREDIENTS_PATH);
  const catalog = JSON.parse(fs.readFileSync(INGREDIENTS_PATH, 'utf8'));

  const refined = catalog.map(item => {
    const id = item.ingredientId;
    let cat = item.category;
    let sub = item.subCategory;

    // 1. Taxonomic SubCategory Fixes
    if (['tilapia', 'dori_fillet', 'smoked_skipjack'].includes(id)) {
      sub = 'finfish';
    } else if (id === 'gonggong_sea_snail') {
      sub = 'molluscs';
    } else if (id === 'omega_egg') {
      sub = 'poultry';
    } else if (['meatball', 'krecek'].includes(id)) {
      sub = 'red_meat';
    } else if (id === 'lime') {
      cat = 'fruits';
      sub = 'citrus';
    }

    // 2. Specific Item Adjustments: Chicken vs Whole Chicken
    let names = { ...item.names };
    let variants = [...(item.culinaryVariants || [])];
    let edibleYield = item.edibleYieldPercent;
    let cookingLoss = item.cookingLossPercent;
    let nutrition = { ...item.nutritionPer100g };

    if (id === 'chicken') {
      names = {
        en: 'Broiler Chicken',
        id: 'Ayam Broiler / Pedaging'
      };
      variants = ['Ayam Broiler', 'Ayam Negeri', 'Ayam Ras', 'Ayam Pedaging'];
      edibleYield = 70;
      cookingLoss = 25;
      nutrition = {
        calories: 215,
        protein: 24.5,
        carbs: 0,
        fat: 13.0,
        fiber: 0,
        sugar: 0,
        sodium: 78
      };
    } else if (id === 'whole_chicken') {
      names = {
        en: 'Free-Range Native Chicken (Ayam Kampung)',
        id: 'Ayam Kampung Utuh'
      };
      variants = ['Ayam Kampung Asli', 'Ayam Pejantan'];
      edibleYield = 58;
      cookingLoss = 16;
      nutrition = {
        calories: 150,
        protein: 26.0,
        carbs: 0,
        fat: 4.8,
        fiber: 0,
        sugar: 0,
        sodium: 65
      };
    }

    // 3. Piece Units Corrections
    const units = { ...item.units };
    if (units.piece) {
      const pieceGrams = units.piece.weightGrams;
      let pieceNames = { en: 'piece', id: 'buah' };

      // Eggs
      if (id.includes('egg') && !id.includes('plant')) {
        pieceNames = { en: 'egg', id: 'butir' };
      }
      // Poultry & Whole Fish
      else if (['chicken', 'whole_chicken'].includes(id) || sub === 'finfish') {
        pieceNames = { en: 'piece', id: 'ekor' };
      }
      // Stalks
      else if (id === 'lemongrass') {
        pieceNames = { en: 'stalk', id: 'batang' };
      }
      // Cloves vs Bulbs
      else if (['shallot', 'garlic'].includes(id)) {
        pieceNames = { en: 'clove', id: 'siung' };
      } else if (id === 'red_onion' || id === 'shallot_onion') {
        pieceNames = { en: 'bulb', id: 'butir' };
      }
      // Leaves
      else if (id.includes('leaf') || id.includes('leaves') || ['curry_leaves', 'pandan_leaf', 'sweet_basil', 'daun_ruku_ruku'].includes(id)) {
        pieceNames = { en: 'leaf', id: 'lembar' };
      }
      // Bunches
      else if (['spinach', 'water_spinach', 'mustard_greens', 'celery', 'scallion', 'coriander_leaves', 'lettuce'].includes(id)) {
        pieceNames = { en: 'bunch', id: 'ikat' };
      }
      // Heads
      else if (['cabbage', 'napa_cabbage', 'cauliflower', 'broccoli'].includes(id)) {
        pieceNames = { en: 'head', id: 'bonggol' };
      }
      // Corn Ear
      else if (id === 'sweet_corn') {
        pieceNames = { en: 'ear', id: 'tongkol' };
      }
      // Soy Blocks
      else if (['yellow_tofu', 'white_tofu', 'tempeh', 'oncom_red', 'oncom_black', 'kediri_tofu', 'tahu_pong'].includes(id)) {
        pieceNames = { en: 'block', id: id === 'tempeh' ? 'papan' : 'potong' };
      }
      // Petai Pod
      else if (id === 'petai') {
        pieceNames = { en: 'pod', id: 'papan' };
      }
      // Meatball / Sausage / Nugget
      else if (id === 'meatball') {
        pieceNames = { en: 'meatball', id: 'butir' };
      } else if (id.includes('sausage')) {
        pieceNames = { en: 'sausage', id: 'batang' };
      } else if (id.includes('nugget') || id === 'krecek') {
        pieceNames = { en: 'piece', id: 'buah' };
      }
      // Bottled / Pouch Liquids
      else if (['cooking_oil', 'coconut_oil', 'sweet_soy_sauce', 'soy_sauce', 'fish_sauce', 'oyster_sauce', 'vinegar', 'sesame_oil', 'chili_sauce'].includes(id)) {
        pieceNames = { en: 'bottle / pouch', id: 'botol / pouch' };
      }
      // Noodles Pack
      else if (id === 'instant_noodles') {
        pieceNames = { en: 'pack', id: 'bungkus' };
      }
      // Flour/Starch/Yeast Sachet or Pack
      else if (['cornstarch', 'yeast', 'baking_powder', 'baking_soda'].includes(id)) {
        pieceNames = { en: 'sachet / pack', id: 'sachet / bungkus' };
      }
      // Palm Sugar Block
      else if (['coconut_palm_sugar', 'tabanan_palm_sugar'].includes(id)) {
        pieceNames = { en: 'block', id: 'cetak / gandu' };
      }

      units.piece = {
        weightGrams: id === 'chicken' ? 1300 : id === 'whole_chicken' ? 850 : pieceGrams,
        names: pieceNames
      };
    }

    // 4. Dietary Tags Corrections
    let dietaryTags = [...(item.dietaryTags || [])];
    const isMeatOrFish = cat === 'proteins' && !id.includes('egg');
    const isEgg = id.includes('egg') && !id.includes('plant');
    const isDairy = cat === 'dairy_eggs' || ['dairy', 'cheese'].includes(sub);
    const isAnimalSeasoning = ['shrimp_paste', 'fish_sauce', 'oyster_sauce', 'petis', 'chicken_bouillon', 'beef_bouillon', 'madura_petis', 'kusamba_shrimp_paste'].includes(id);

    // Meats and animal seasonings are NEVER vegetarian or vegan
    if (isMeatOrFish || isAnimalSeasoning) {
      dietaryTags = dietaryTags.filter(t => t !== 'vegetarian' && t !== 'vegan');
      if (!dietaryTags.includes('halal')) dietaryTags.unshift('halal');
      if (!dietaryTags.includes('gluten_free')) dietaryTags.push('gluten_free');
      if (!dietaryTags.includes('dairy_free')) dietaryTags.push('dairy_free');
    }

    // Eggs are vegetarian (ovo), but NEVER vegan
    if (isEgg) {
      dietaryTags = dietaryTags.filter(t => t !== 'vegan');
      if (!dietaryTags.includes('vegetarian')) dietaryTags.push('vegetarian');
      if (!dietaryTags.includes('halal')) dietaryTags.unshift('halal');
      if (!dietaryTags.includes('gluten_free')) dietaryTags.push('gluten_free');
      if (!dietaryTags.includes('dairy_free')) dietaryTags.push('dairy_free');
    }

    // Dairy is lacto-vegetarian, but NEVER vegan and NEVER dairy_free
    if (isDairy) {
      dietaryTags = dietaryTags.filter(t => t !== 'vegan' && t !== 'dairy_free');
      if (!dietaryTags.includes('vegetarian')) dietaryTags.push('vegetarian');
      if (!dietaryTags.includes('halal')) dietaryTags.unshift('halal');
      if (!dietaryTags.includes('gluten_free')) dietaryTags.push('gluten_free');
    }

    // Gluten wrappers
    if (['wheat_flour', 'instant_noodles', 'bread', 'wonton_skin', 'spring_roll_skin'].includes(id)) {
      dietaryTags = dietaryTags.filter(t => t !== 'gluten_free');
    }

    // Glass noodles (sohun - mung bean / tapioca)
    if (id === 'glass_noodles') {
      if (!dietaryTags.includes('gluten_free')) dietaryTags.push('gluten_free');
    }

    // 5. Allergen Tags Corrections
    let allergenTags = [...(item.allergenTags || [])];
    if (id === 'fish_sauce' && !allergenTags.includes('fish')) {
      allergenTags.push('fish');
    }
    if (['shrimp_paste', 'petis', 'madura_petis', 'kusamba_shrimp_paste'].includes(id) && !allergenTags.includes('crustaceans')) {
      allergenTags.push('crustaceans');
    }
    if (id === 'oyster_sauce' && !allergenTags.includes('molluscs')) {
      allergenTags.push('molluscs');
    }
    if (id === 'gonggong_sea_snail' && !allergenTags.includes('molluscs')) {
      allergenTags.push('molluscs');
    }
    if (['wonton_skin', 'spring_roll_skin'].includes(id) && !allergenTags.includes('wheat_gluten')) {
      allergenTags.push('wheat_gluten');
    }
    if (id === 'glass_noodles') {
      allergenTags = allergenTags.filter(t => t !== 'wheat_gluten');
    }

    // 6. Clean Aliases
    const aliases = cleanAliases(item.aliases, id, names);

    // 7. Enriched Culinary Profile & Notes
    const culinaryProfile = getCulinaryProfile({ ingredientId: id, category: cat, subCategory: sub });
    const notes = getCulinaryNotes({ ingredientId: id, names });

    return {
      ingredientId: id,
      names: names,
      aliases: aliases,
      category: cat,
      subCategory: sub,
      culinaryVariants: variants,
      culinaryProfile: culinaryProfile,
      notes: notes,
      units: units,
      edibleYieldPercent: edibleYield,
      cookingLossPercent: cookingLoss,
      storage: item.storage,
      nutritionPer100g: nutrition,
      allergenTags: Array.from(new Set(allergenTags)),
      dietaryTags: Array.from(new Set(dietaryTags)),
      substitutes: item.substitutes || [],
      priceVolatility: item.priceVolatility || 'medium',
      commodityClassification: item.commodityClassification
    };
  });

  fs.writeFileSync(INGREDIENTS_PATH, JSON.stringify(refined, null, 2), 'utf8');
  console.log(`Successfully verified and enriched all ${refined.length} ingredients!`);
}

refineData();
