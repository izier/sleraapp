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
  static IngredientAnalysis analyze(String name, {String? storageType}) {
    final lower = name.toLowerCase().trim();
    if (lower.isEmpty) {
      return const IngredientAnalysis(
        category: 'Other',
        storageType: 'Pantry',
        shelfLifeDays: 30,
      );
    }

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

    return IngredientAnalysis(
      category: category,
      storageType: resolvedStorage,
      shelfLifeDays: shelfLifeDays,
    );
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
        canonicalId == 'potato') {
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
    ]);
  }

  static bool _isLeafyOrBerryOrMushroom(String canonicalId, String name) {
    if (canonicalId == 'spinach' ||
        canonicalId == 'water_spinach' ||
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
      'pepper',
      'black_pepper',
      'white_pepper',
      'coriander',
      'cumin',
      'nutmeg',
      'clove',
      'cardamom',
      'cinnamon',
      'star_anise',
      'candlenut',
      'shrimp_paste',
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

  static bool _matchesWord(String text, List<String> keywords) {
    for (final keyword in keywords) {
      if (keyword.contains(' ')) {
        // Multi-word phrase: match as sequence with boundaries
        final pattern = RegExp(
          '(^|\\s)${RegExp.escape(keyword)}(\\s|\$|[.,!?;:])',
          caseSensitive: false,
        );
        if (pattern.hasMatch(text)) return true;
      } else {
        // Single word: use standard \b boundary
        final pattern = RegExp(
          '\\b${RegExp.escape(keyword)}\\b',
          caseSensitive: false,
        );
        if (pattern.hasMatch(text)) return true;
      }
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
    'chicken',
    'chicken_breast',
    'chicken_thigh',
    'chicken_drumstick',
    'chicken_wings',
    'chicken_egg',
    'duck_egg',
    'quail_egg',
    'duck',
    'turkey',
    'beef',
    'ground_beef',
    'beef_sirloin',
    'beef_tenderloin',
    'oxtail',
    'lamb',
    'mutton',
    'pork',
    'pork_belly',
    'fish',
    'salmon',
    'tuna',
    'mackerel',
    'tilapia',
    'snapper',
    'catfish',
    'dory',
    'shrimp',
    'squid',
    'crab',
    'lobster',
    'octopus',
    'clam',
    'tofu',
    'tempeh',
    'meatball',
  };

  static const _produceCanonicalIds = {
    'tomato',
    'carrot',
    'potato',
    'cabbage',
    'spinach',
    'water_spinach',
    'bean_sprouts',
    'cucumber',
    'green_beans',
    'long_beans',
    'broccoli',
    'cauliflower',
    'eggplant',
    'chayote',
    'corn',
    'mushroom',
    'lettuce',
    'bitter_melon',
    'zucchini',
    'bell_pepper',
    'lime',
    'lemon',
    'calamansi',
    'apple',
    'banana',
    'orange',
    'watermelon',
    'melon',
    'mango',
    'pineapple',
    'avocado',
    'papaya',
    'strawberry',
    'grape',
    'garlic',
    'shallot',
    'onion',
    'red_onion',
    'scallion',
    'chives',
    'leek',
    'chili',
    'bird_eye_chili',
    'curly_chili',
    'green_chili',
    'large_red_chili',
    'ginger',
    'galangal',
    'turmeric',
    'lemongrass',
    'kaffir_lime_leaf',
    'bay_leaf',
    'pandan_leaf',
    'celery',
  };

  static const _dairyCanonicalIds = {
    'milk',
    'uht_milk',
    'fresh_milk',
    'condensed_milk',
    'cheese',
    'cheddar_cheese',
    'mozzarella_cheese',
    'parmesan_cheese',
    'butter',
    'margarine',
    'cream',
    'heavy_cream',
    'sour_cream',
    'yogurt',
  };

  static const _pantryCanonicalIds = {
    'white_rice',
    'rice',
    'brown_rice',
    'glutinous_rice',
    'instant_noodles',
    'egg_noodles',
    'vermicelli',
    'flour',
    'wheat_flour',
    'tapioca_flour',
    'rice_flour',
    'cornstarch',
    'cooking_oil',
    'palm_oil',
    'olive_oil',
    'coconut_oil',
    'sesame_oil',
    'coconut_milk',
    'salt',
    'sugar',
    'palm_sugar',
    'pepper',
    'black_pepper',
    'white_pepper',
    'sweet_soy_sauce',
    'soy_sauce',
    'oyster_sauce',
    'fish_sauce',
    'shrimp_paste',
    'chili_sauce',
    'tomato_sauce',
  };

  static const _beverageCanonicalIds = {
    'coffee',
    'tea',
    'green_tea',
    'water',
    'mineral_water',
    'syrup',
  };

  static const _frozenCanonicalIds = {
    'ice_cream',
  };
}
