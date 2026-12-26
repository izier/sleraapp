import '../../features/pantry/domain/services/pantry_ingredient.dart';

class IngredientAnalysis {
  const IngredientAnalysis({
    required this.category,
    required this.storageType,
    required this.shelfLifeDays,
  });

  final String category;
  final String storageType;
  final int shelfLifeDays;
}

class IngredientAnalyzer {
  static final Map<String, IngredientAnalysis> _analyzeCache = {};

  static IngredientAnalysis analyze(String name, {String? storageType}) {
    final lower = name.toLowerCase().trim();
    if (lower.isEmpty) {
      return const IngredientAnalysis(
        category: 'Other',
        storageType: 'Pantry',
        shelfLifeDays: 30,
      );
    }

    final storageKey = storageType?.trim().toLowerCase() ?? '';
    final cacheKey = '$lower|$storageKey';
    final cached = _analyzeCache[cacheKey];
    if (cached != null) return cached;

    // 1. Resolve canonical ID from food ontology
    final canonicalId = PantryIngredientIds.localFromDisplayName(lower);

    // 2. Identify category & item traits
    final category = _resolveCategory(lower, canonicalId);

    // 3. Resolve storage type (use provided, or default to recommended)
    final resolvedStorage = _resolveStorageType(
      storageType: storageType,
      category: category,
      canonicalId: canonicalId,
      name: lower,
    );

    // 4. Calculate storage-aware shelf life in days
    final shelfLifeDays = _calculateShelfLife(
      category: category,
      canonicalId: canonicalId,
      name: lower,
      storageType: resolvedStorage,
    );

    final result = IngredientAnalysis(
      category: category,
      storageType: resolvedStorage,
      shelfLifeDays: shelfLifeDays,
    );
    if (_analyzeCache.length >= 1024) {
      _analyzeCache.clear();
    }
    return _analyzeCache[cacheKey] = result;
  }

  /// Universal supermarket department resolver.
  /// Maps canonical category (and optional subCategory/ingredientId) to user-facing UI department.
  static String toDepartment(
    String category, {
    String? subCategory,
    String? ingredientId,
  }) {
    final cat = category.trim().toLowerCase();
    final sub = subCategory?.trim().toLowerCase() ?? '';
    final id = ingredientId?.trim().toLowerCase() ?? '';

    if (category == 'Produce' ||
        category == 'Protein' ||
        category == 'Dairy' ||
        category == 'Pantry' ||
        category == 'Beverages' ||
        category == 'Frozen' ||
        category == 'Other') {
      return category;
    }

    if (cat == 'protein' || cat == 'proteins' || cat == 'tofu_tempeh') {
      return 'Protein';
    }
    if (cat == 'dairy_eggs' || cat == 'dairy') {
      if (id.contains('egg') || sub.contains('egg')) {
        return 'Protein';
      }
      return 'Dairy';
    }
    if (cat == 'produce' ||
        cat == 'vegetables' ||
        cat == 'fruits' ||
        cat == 'chilies') {
      return 'Produce';
    }
    if (cat == 'aromatics') {
      if (sub == 'dry_spices') return 'Pantry';
      return 'Produce';
    }
    if (cat == 'pantry' || cat == 'staples' || cat == 'seasonings') {
      return 'Pantry';
    }
    if (cat == 'packaged') {
      if (sub == 'beverages' || id == 'tea' || id == 'ground_coffee') {
        return 'Beverages';
      }
      return 'Pantry';
    }
    if (cat == 'beverages' || cat == 'beverage') return 'Beverages';
    if (cat == 'frozen') return 'Frozen';

    return 'Other';
  }

  static String _resolveCategory(String name, String canonicalId) {
    // A. Direct canonical ontology ID resolution
    if (_proteinCanonicalIds.contains(canonicalId)) return 'Protein';
    if (_produceCanonicalIds.contains(canonicalId)) return 'Produce';
    if (_dairyCanonicalIds.contains(canonicalId)) return 'Dairy';
    if (_pantryCanonicalIds.contains(canonicalId)) return 'Pantry';
    if (_beverageCanonicalIds.contains(canonicalId)) return 'Beverages';
    if (_frozenCanonicalIds.contains(canonicalId)) return 'Frozen';

    // B. Multi-word special phrases (prevent compound traps)
    if (_matchesWord(name, [
      'peanut butter',
      'selai kacang',
      'cocoa powder',
      'cokelat bubuk',
      'baking powder',
      'baking soda',
    ])) {
      return 'Pantry';
    }

    if (_matchesWord(name, [
      'bean sprouts',
      'green bean',
      'long bean',
      'tauge',
      'kecambah',
      'buncis',
      'kacang panjang',
      'kacang kapri',
      'snow pea',
    ])) {
      return 'Produce';
    }

    if (_matchesWord(name, [
      'ice cream',
      'es krim',
      'chicken nugget',
      'fish stick',
    ])) {
      return 'Frozen';
    }

    // C. Word-boundary regex matching for each category
    // Frozen
    if (_matchesWord(name, [
      'frozen',
      'nugget',
      'sausage',
      'sosis',
      'bakso',
      'baso',
      'fishcake',
    ])) {
      return 'Frozen';
    }

    // Protein (word boundaries prevent 'eggplant' -> 'egg')
    if (_matchesWord(name, [
      'chicken',
      'beef',
      'pork',
      'fish',
      'salmon',
      'tuna',
      'shrimp',
      'prawn',
      'meat',
      'steak',
      'egg',
      'eggs',
      'egg white',
      'egg yolk',
      'lamb',
      'mutton',
      'turkey',
      'duck',
      'scallop',
      'mussel',
      'crab',
      'lobster',
      'tofu',
      'tempeh',
      'seitan',
      'legume',
      'lentil',
      'chickpea',
      'ayam',
      'daging',
      'sapi',
      'ikan',
      'telur',
      'udang',
      'kambing',
      'bebek',
      'kepiting',
      'cumi',
      'tahu',
      'tempe',
    ])) {
      return 'Protein';
    }

    // Produce (Vegetables & Fruits)
    if (_matchesWord(name, [
      'tomato',
      'onion',
      'garlic',
      'spinach',
      'broccoli',
      'carrot',
      'potato',
      'apple',
      'apel',
      'banana',
      'orange',
      'lemon',
      'lime',
      'berry',
      'strawberry',
      'lettuce',
      'cucumber',
      'pepper',
      'chili',
      'ginger',
      'herb',
      'parsley',
      'cilantro',
      'basil',
      'mint',
      'rosemary',
      'thyme',
      'kale',
      'cabbage',
      'cauliflower',
      'eggplant',
      'zucchini',
      'mushroom',
      'avocado',
      'mango',
      'pineapple',
      'grape',
      'watermelon',
      'melon',
      'pear',
      'peach',
      'plum',
      'papaya',
      'bawang',
      'tomat',
      'wortel',
      'bayam',
      'jeruk',
      'cabai',
      'cabe',
      'jahe',
      'sayur',
      'kentang',
      'timun',
      'terong',
      'jamur',
      'mangga',
      'nanas',
      'anggur',
      'semangka',
      'kangkung',
      'labu',
    ])) {
      return 'Produce';
    }

    // Dairy & Alternatives
    if (_matchesWord(name, [
      'milk',
      'cheese',
      'yogurt',
      'butter',
      'cream',
      'sour cream',
      'mayonnaise',
      'parmesan',
      'mozzarella',
      'cheddar',
      'feta',
      'ricotta',
      'margarine',
      'almond milk',
      'soy milk',
      'oat milk',
      'susu',
      'keju',
      'mentega',
      'krim',
      'mayones',
      'margarin',
    ])) {
      return 'Dairy';
    }

    // Beverages (boundary prevents 'air kelapa' or French 'eclair' from matching 'air')
    if (_matchesWord(name, [
      'coffee',
      'tea',
      'juice',
      'soda',
      'water',
      'wine',
      'beer',
      'syrup',
      'kopi',
      'teh',
      'jus',
      'sirup',
      'air mineral',
      'air kelapa',
    ])) {
      return 'Beverages';
    }

    // Pantry (Dry Goods, Grains, Oils, Spices)
    if (_matchesWord(name, [
      'rice',
      'flour',
      'sugar',
      'salt',
      'pepper',
      'oil',
      'vinegar',
      'honey',
      'pasta',
      'noodle',
      'noodles',
      'soy sauce',
      'sauce',
      'ketchup',
      'wheat',
      'corn',
      'oat',
      'quinoa',
      'couscous',
      'bread',
      'tortilla',
      'cracker',
      'chip',
      'nut',
      'seed',
      'almond',
      'walnut',
      'cashew',
      'spice',
      'powder',
      'oregano',
      'cumin',
      'cinnamon',
      'mustard',
      'paprika',
      'turmeric',
      'coriander',
      'cardamom',
      'clove',
      'nutmeg',
      'star anise',
      'vanilla',
      'yeast',
      'beras',
      'tepung',
      'gula',
      'garam',
      'minyak',
      'cuka',
      'madu',
      'mie',
      'gandum',
      'jagung',
      'roti',
      'kerupuk',
      'kacang',
      'kecap',
      'saus',
      'santan',
      'terasi',
      'kunyit',
      'ketumbar',
      'cengkeh',
      'pala',
      'lengkuas',
      'kemiri',
      'merica',
      'jinten',
      'kayu manis',
    ])) {
      return 'Pantry';
    }

    return 'Other';
  }

  static String _resolveStorageType({
    String? storageType,
    required String category,
    required String canonicalId,
    required String name,
  }) {
    if (storageType != null && storageType.trim().isNotEmpty) {
      final s = storageType.trim().toLowerCase();
      if (s.contains('freez') || s.contains('beku')) return 'Freezer';
      if (s.contains('fridg') ||
          s.contains('refrig') ||
          s.contains('kulkas') ||
          s.contains('chiller')) {
        return 'Fridge';
      }
      if (s.contains('dry') || s.contains('kering')) return 'Dry';
      if (s.contains('pant') || s.contains('room') || s.contains('ruang')) {
        return 'Pantry';
      }
      return storageType.trim();
    }

    // Default recommended storage type
    if (category == 'Frozen') return 'Freezer';

    if (category == 'Produce') {
      // Alliums and root vegetables thrive in Dry / Pantry storage
      if (_isAlliumOrTuber(canonicalId, name)) {
        return 'Pantry';
      }
      return 'Fridge';
    }

    if (category == 'Protein') return 'Fridge';
    if (category == 'Dairy') return 'Fridge';
    if (category == 'Pantry') return 'Dry';
    if (category == 'Beverages') return 'Pantry';

    return 'Pantry';
  }

  static int _calculateShelfLife({
    required String category,
    required String canonicalId,
    required String name,
    required String storageType,
  }) {
    final s = storageType.toLowerCase();
    final isFreezer = s.contains('freez') || s.contains('beku');
    final isFridge =
        s.contains('fridg') ||
        s.contains('refrig') ||
        s.contains('kulkas') ||
        s.contains('chiller');

    switch (category) {
      case 'Protein':
        if (isFreezer) return 120; // 4 months frozen
        if (isFridge) {
          if (canonicalId.contains('egg') || name.contains('telur')) {
            return 21; // Eggs last 3 weeks in fridge
          }
          return 3; // Fresh meat / fish / tofu lasts ~3 days
        }
        // Room temperature / Pantry
        if (canonicalId.contains('egg') || name.contains('telur')) {
          return 7;
        }
        return 1; // Raw meat spoils quickly at room temp

      case 'Produce':
        if (isFreezer) return 90; // Frozen vegetables
        if (isFridge) {
          if (_isLeafyOrBerryOrMushroom(canonicalId, name)) {
            return 5; // Delicate greens, mushrooms, berries
          }
          if (_isAlliumOrTuber(canonicalId, name)) {
            return 21;
          }
          return 10; // Standard produce (tomato, cucumber, eggplant, carrots)
        }
        // Room temperature / Pantry
        if (_isAlliumOrTuber(canonicalId, name)) {
          return 30; // Onions, garlic, potatoes last 30+ days in dry pantry
        }
        return 5; // Fruits / vegetables at room temp

      case 'Dairy':
        if (isFreezer) return 60; // Frozen butter / hard cheese
        if (isFridge) {
          if (canonicalId.contains('cheese') ||
              canonicalId.contains('butter') ||
              canonicalId.contains('margarine') ||
              name.contains('keju') ||
              name.contains('mentega')) {
            return 30; // Hard cheeses & butter
          }
          return 10; // Fresh milk, yogurt, cream
        }
        // Room temp / Pantry
        if (canonicalId.contains('uht') ||
            canonicalId.contains('condensed') ||
            name.contains('uht') ||
            name.contains('bubuk')) {
          return 180;
        }
        return 1;

      case 'Frozen':
        if (isFreezer) return 90;
        if (isFridge) return 3; // Thawed
        return 1;

      case 'Beverages':
        if (isFreezer) return 90;
        if (isFridge) return 14; // Opened beverage in fridge
        return 180; // Sealed shelf-stable beverages

      case 'Pantry':
        if (isFreezer) return 365;
        if (isFridge) return 180;
        if (_isLongLifeSpiceOrStaple(canonicalId, name)) {
          return 730; // Spices, salt, sugar (2 years)
        }
        if (canonicalId.contains('bread') || name.contains('roti')) {
          return 5; // Fresh bakery bread
        }
        return 365; // Dry grains, oils, sauces (1 year)

      default:
        return 30;
    }
  }

  static bool _isAlliumOrTuber(String canonicalId, String name) {
    if (canonicalId == 'garlic' ||
        canonicalId == 'shallot' ||
        canonicalId == 'onion' ||
        canonicalId == 'red_onion' ||
        canonicalId == 'shallot_onion' ||
        canonicalId == 'dayak_onion' ||
        canonicalId == 'potato' ||
        canonicalId == 'taro' ||
        canonicalId == 'cassava') {
      return true;
    }
    return _matchesWord(name, [
      'garlic',
      'shallot',
      'onion',
      'potato',
      'bawang',
      'bawang merah',
      'bawang putih',
      'bawang bombay',
      'kentang',
      'ubi',
      'singkong',
      'talas',
    ]);
  }

  static bool _isLeafyOrBerryOrMushroom(String canonicalId, String name) {
    if (canonicalId == 'spinach' ||
        canonicalId == 'water_spinach' ||
        canonicalId == 'bok_choy' ||
        canonicalId == 'mustard_greens' ||
        canonicalId == 'napa_cabbage' ||
        canonicalId == 'cassava_leaves' ||
        canonicalId == 'papaya_leaves' ||
        canonicalId == 'gedi_leaf' ||
        canonicalId == 'pohpohan_leaf' ||
        canonicalId == 'button_mushroom' ||
        canonicalId == 'ear_mushroom' ||
        canonicalId == 'enoki_mushroom' ||
        canonicalId == 'mushroom' ||
        canonicalId == 'strawberry' ||
        canonicalId == 'lettuce' ||
        canonicalId == 'bean_sprouts') {
      return true;
    }
    return _matchesWord(name, [
      'spinach',
      'bayam',
      'kangkung',
      'lettuce',
      'selada',
      'mushroom',
      'jamur',
      'strawberry',
      'stroberi',
      'berry',
      'tauge',
      'sprout',
      'cilantro',
      'parsley',
      'mint',
      'basil',
    ]);
  }

  static bool _isLongLifeSpiceOrStaple(String canonicalId, String name) {
    const spiceIds = {
      'salt',
      'white_sugar',
      'palm_sugar',
      'coconut_palm_sugar',
      'tabanan_palm_sugar',
      'kusamba_sea_salt',
      'pepper',
      'black_pepper',
      'white_pepper',
      'coriander',
      'coriander_leaves',
      'cumin',
      'nutmeg',
      'clove',
      'cardamom',
      'cinnamon',
      'star_anise',
      'fennel_seed',
      'caraway_seed',
      'candlenut',
      'black_nut',
      'andaliman',
      'asam_kandis',
      'asam_gelugur',
      'shrimp_paste',
      'kusamba_shrimp_paste',
    };
    if (spiceIds.contains(canonicalId)) return true;

    return _matchesWord(name, [
      'garam',
      'salt',
      'gula',
      'sugar',
      'merica',
      'lada',
      'ketumbar',
      'kunyit bubuk',
      'cengkeh',
      'pala',
      'kayu manis',
      'terasi',
    ]);
  }

  static final Map<String, RegExp> _keywordRegexCache = {};

  static bool _matchesWord(String text, List<String> keywords) {
    for (final keyword in keywords) {
      final pattern = _keywordRegexCache.putIfAbsent(keyword, () {
        if (keyword.contains(' ')) {
          return RegExp(
            '(^|\\s)${RegExp.escape(keyword)}(\\s|\$|[.,!?;:])',
            caseSensitive: false,
          );
        }
        return RegExp(
          '\\b${RegExp.escape(keyword)}\\b',
          caseSensitive: false,
        );
      });
      if (pattern.hasMatch(text)) return true;
    }
    return false;
  }

  /// Calculates automated confidence level based on shelf life and storage age.
  /// Matches the non-linear quadratic decay model: C = C0 * (1 - age / shelfLife)^2
  static double calculateEffectiveConfidence({
    required double initialConfidence,
    required DateTime lastUpdatedAt,
    required int shelfLifeDays,
  }) {
    if (initialConfidence < 0.2) return initialConfidence;
    if (shelfLifeDays <= 0) return initialConfidence;

    final ageDays = DateTime.now().difference(lastUpdatedAt).inHours / 24.0;
    if (ageDays >= shelfLifeDays) return 0.2;

    final decayFactor = 1.0 - (ageDays / shelfLifeDays);
    final effective = initialConfidence * (decayFactor * decayFactor);

    return effective.clamp(0.2, 1.0);
  }

  // --- Canonical Ontology Sets ---

  static const _proteinCanonicalIds = {
    'beef',
    'beef_liver',
    'beef_ribs',
    'beef_sausage',
    'beef_shank',
    'beef_sirloin',
    'beef_tenderloin',
    'beef_tendon',
    'black_soybean',
    'catfish',
    'chicken',
    'chicken_breast',
    'chicken_drumstick',
    'chicken_egg',
    'chicken_feet',
    'chicken_liver_gizzard',
    'chicken_nugget',
    'chicken_sausage',
    'chicken_thigh',
    'chicken_wings',
    'clam',
    'crab',
    'dori_fillet',
    'dory',
    'dried_anchovy',
    'dried_squid',
    'duck',
    'duck_egg',
    'gonggong_sea_snail',
    'gourami',
    'ground_beef',
    'haruan_fish',
    'karimun_anchovy',
    'kediri_tofu',
    'kidney_bean',
    'krecek',
    'lamb',
    'lobster',
    'mackerel',
    'mackerel_tuna',
    'meatball',
    'milkfish',
    'mung_bean',
    'mutton',
    'octopus',
    'omega_egg',
    'oncom_black',
    'oncom_red',
    'oxtail',
    'patin_fish',
    'peanut',
    'petai',
    'pork',
    'pork_belly',
    'quail_egg',
    'salmon',
    'salted_duck_egg',
    'salted_fish',
    'shrimp',
    'skipjack_tuna',
    'smoked_beef',
    'smoked_skipjack',
    'snakehead_fish',
    'snapper',
    'soybean',
    'spanish_mackerel',
    'squid',
    'tahu_pong',
    'tempeh',
    'tilapia',
    'tofu',
    'tofu_skin',
    'tuna',
    'turkey',
    'white_tofu',
    'whole_chicken',
    'yellow_tofu',
  };

  static const _produceCanonicalIds = {
    'apple',
    'aromatic_ginger',
    'avocado',
    'bamboo_shoot',
    'banana',
    'banana_blossom',
    'bay_leaf',
    'bean_sprouts',
    'bell_pepper',
    'beras_kencur_herb',
    'bird_eye_chili',
    'bitter_melon',
    'bok_choy',
    'broccoli',
    'button_mushroom',
    'cabbage',
    'calamansi',
    'carrot',
    'cassava',
    'cassava_leaves',
    'cauliflower',
    'cayenne_pepper',
    'celery',
    'chayote',
    'chili',
    'chives',
    'corn',
    'cucumber',
    'curly_chili',
    'curly_green_chili',
    'curly_red_chili',
    'curry_leaves',
    'daun_ruku_ruku',
    'dayak_onion',
    'ear_mushroom',
    'edamame',
    'eggplant',
    'enoki_mushroom',
    'fingerroot',
    'galangal',
    'garlic',
    'gedi_leaf',
    'ginger',
    'gorontalo_chili',
    'grape',
    'green_beans',
    'green_bird_eye_chili',
    'green_chili',
    'green_tomato',
    'jengkol',
    'kaffir_lime',
    'kaffir_lime_leaf',
    'large_green_chili',
    'large_red_chili',
    'leek',
    'lemon',
    'lemon_basil',
    'lemon_cui',
    'lemongrass',
    'lettuce',
    'leunca',
    'lime',
    'long_beans',
    'malang_apple',
    'mango',
    'melon',
    'mushroom',
    'mustard_greens',
    'napa_cabbage',
    'okra',
    'onion',
    'orange',
    'pandan_leaf',
    'papaya',
    'papaya_leaves',
    'pineapple',
    'pohpohan_leaf',
    'potato',
    'pumpkin',
    'radish',
    'red_bird_eye_chili',
    'red_onion',
    'scallion',
    'shallot',
    'shallot_onion',
    'spinach',
    'strawberry',
    'sweet_basil',
    'taro',
    'tomato',
    'torch_ginger',
    'turmeric',
    'water_spinach',
    'watermelon',
    'winged_bean',
    'young_coconut',
    'young_jackfruit',
    'young_papaya',
    'zucchini',
  };

  static const _dairyCanonicalIds = {
    'butter',
    'cheddar_cheese',
    'cheese',
    'condensed_milk',
    'cream',
    'fresh_milk',
    'heavy_cream',
    'margarine',
    'milk',
    'mozzarella_cheese',
    'parmesan_cheese',
    'sour_cream',
    'uht_milk',
    'yogurt',
  };

  static const _pantryCanonicalIds = {
    'andaliman',
    'asam_gelugur',
    'asam_kandis',
    'baking_powder',
    'baking_soda',
    'black_nut',
    'black_pepper',
    'black_sticky_rice',
    'bread',
    'brown_rice',
    'candlenut',
    'caraway_seed',
    'cardamom',
    'chili_oil',
    'chili_sauce',
    'cinnamon',
    'clove',
    'cocoa_powder',
    'coconut_milk',
    'coconut_oil',
    'coconut_palm_sugar',
    'cooking_oil',
    'coriander',
    'coriander_leaves',
    'cornstarch',
    'crackers',
    'cumin',
    'egg_noodles',
    'fermented_cassava',
    'fish_sauce',
    'flour',
    'fried_shallots',
    'glass_noodles',
    'glutinous_rice',
    'instant_noodles',
    'jatiluwih_red_rice',
    'kusamba_sea_salt',
    'kusamba_shrimp_paste',
    'madura_petis',
    'mayonnaise',
    'nutmeg',
    'oatmeal',
    'old_coconut',
    'olive_oil',
    'oyster_sauce',
    'palm_oil',
    'palm_sugar',
    'palu_shallot',
    'pasta',
    'pepper',
    'red_rice',
    'rice',
    'rice_flour',
    'salt',
    'sesame_oil',
    'shrimp_paste',
    'soy_sauce',
    'spring_roll_skin',
    'star_anise',
    'sticky_rice',
    'sugar',
    'sweet_soy_sauce',
    'tabanan_palm_sugar',
    'tapioca_flour',
    'tauco_medan',
    'tempoyak',
    'tomato_sauce',
    'vermicelli',
    'wheat_flour',
    'white_pepper',
    'white_rice',
    'white_sugar',
    'wonton_skin',
  };

  static const _beverageCanonicalIds = {
    'coffee',
    'green_tea',
    'ground_coffee',
    'mineral_water',
    'syrup',
    'tea',
    'water',
  };

  static const _frozenCanonicalIds = {
    'ice_cream',
  };
}
