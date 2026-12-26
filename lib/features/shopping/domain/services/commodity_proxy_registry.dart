class CommodityProxy {
  const CommodityProxy({
    required this.targetIngredientId,
    this.priceMultiplier = 1.0,
    this.confidenceDiscount = 0.85,
    this.notes,
  });

  /// The canonical ingredient ID in the regional price index.
  final String targetIngredientId;

  /// Price multiplier relative to the parent commodity average.
  /// E.g. tenderloin might be 1.35x of general beef, while bones/shank might be 0.90x.
  final double priceMultiplier;

  /// Confidence penalty when proxying (e.g. 0.85x).
  final double confidenceDiscount;

  /// Human-readable explanation for why this proxy was applied.
  final String? notes;
}

class CommodityProxyRegistry {
  const CommodityProxyRegistry._();

  static const Map<String, CommodityProxy> _proxyMap = {
    // Beef cuts & varieties
    'beef_shank': CommodityProxy(
      targetIngredientId: 'beef',
      priceMultiplier: 0.95,
      notes: 'Sengkel / Shank proxy against base beef',
    ),
    'beef_sirloin': CommodityProxy(
      targetIngredientId: 'beef',
      priceMultiplier: 1.25,
      notes: 'Sirloin cut premium proxy',
    ),
    'beef_tenderloin': CommodityProxy(
      targetIngredientId: 'beef',
      priceMultiplier: 1.45,
      notes: 'Tenderloin cut premium proxy',
    ),
    'filet_mignon': CommodityProxy(
      targetIngredientId: 'beef',
      priceMultiplier: 1.45,
      notes: 'Filet mignon cut proxy against beef',
    ),
    'beef_ribs': CommodityProxy(
      targetIngredientId: 'beef',
      priceMultiplier: 0.90,
      notes: 'Iga Sapi proxy',
    ),
    'oxtail': CommodityProxy(
      targetIngredientId: 'beef',
      priceMultiplier: 1.30,
      notes: 'Buntut Sapi proxy',
    ),
    'ground_beef': CommodityProxy(
      targetIngredientId: 'beef',
      priceMultiplier: 1.05,
      notes: 'Daging Cincang proxy',
    ),
    'yukon_gold_potatoes': CommodityProxy(
      targetIngredientId: 'potato',
      priceMultiplier: 1.15,
      notes: 'Yukon Gold potato proxy against standard potato',
    ),
    'potatoes': CommodityProxy(
      targetIngredientId: 'potato',
      priceMultiplier: 1.0,
      notes: 'Plural potatoes proxy against potato',
    ),
    'cooked_rice': CommodityProxy(
      targetIngredientId: 'white_rice',
      priceMultiplier: 0.45,
      notes: 'Cooked rice yield proxy against uncooked white rice (~2.2x cooked weight)',
    ),
    'white_onion': CommodityProxy(
      targetIngredientId: 'shallot_onion',
      priceMultiplier: 1.05,
      notes: 'White onion proxy against yellow onion (Bawang Bombay)',
    ),
    'vine_tomato': CommodityProxy(
      targetIngredientId: 'tomato',
      priceMultiplier: 1.20,
      notes: 'Vine tomato proxy against standard tomato',
    ),
    'sweet_peppers': CommodityProxy(
      targetIngredientId: 'bell_pepper',
      priceMultiplier: 1.0,
      notes: 'Sweet peppers proxy against bell pepper',
    ),
    'small_sweet_peppers': CommodityProxy(
      targetIngredientId: 'bell_pepper',
      priceMultiplier: 1.0,
      notes: 'Small sweet peppers proxy against bell pepper',
    ),

    // Poultry cuts & varieties
    'chicken_wing': CommodityProxy(
      targetIngredientId: 'chicken',
      priceMultiplier: 0.95,
      notes: 'Sayap Ayam proxy',
    ),
    'chicken_wings': CommodityProxy(
      targetIngredientId: 'chicken',
      priceMultiplier: 0.95,
      notes: 'Sayap Ayam plural proxy',
    ),
    'chicken_thigh': CommodityProxy(
      targetIngredientId: 'chicken',
      priceMultiplier: 1.10,
      notes: 'Paha Ayam proxy',
    ),
    'chicken_breast': CommodityProxy(
      targetIngredientId: 'chicken',
      priceMultiplier: 1.15,
      notes: 'Dada Ayam Fillet proxy',
    ),
    'chicken_tenderloin': CommodityProxy(
      targetIngredientId: 'chicken_breast',
      priceMultiplier: 1.05,
      notes: 'Chicken tenderloin proxy against chicken breast',
    ),
    'chicken_tenderloins': CommodityProxy(
      targetIngredientId: 'chicken_breast',
      priceMultiplier: 1.05,
      notes: 'Chicken tenderloins proxy against chicken breast',
    ),
    'chicken_fillet': CommodityProxy(
      targetIngredientId: 'chicken',
      priceMultiplier: 1.20,
      notes: 'Fillet Ayam proxy',
    ),
    'chicken_drumstick': CommodityProxy(
      targetIngredientId: 'chicken',
      priceMultiplier: 1.05,
      notes: 'Paha Bawah proxy',
    ),

    // Seafood varieties
    'snapper': CommodityProxy(
      targetIngredientId: 'fish',
      priceMultiplier: 1.35,
      notes: 'Ikan Kakap proxy against base fish',
    ),
    'catfish': CommodityProxy(
      targetIngredientId: 'fish',
      priceMultiplier: 0.70,
      notes: 'Ikan Lele budget proxy against base fish',
    ),
    'gurame': CommodityProxy(
      targetIngredientId: 'fish',
      priceMultiplier: 1.20,
      notes: 'Ikan Gurame proxy',
    ),
    'tilapia': CommodityProxy(
      targetIngredientId: 'fish',
      priceMultiplier: 0.85,
      notes: 'Ikan Nila proxy',
    ),
    'salted_squid': CommodityProxy(
      targetIngredientId: 'squid',
      priceMultiplier: 1.10,
      notes: 'Cumi Asin proxy',
    ),

    // Chilies & Peppers
    'green_chili': CommodityProxy(
      targetIngredientId: 'curly_red_chili',
      priceMultiplier: 0.75,
      notes: 'Cabai Hijau Besar proxy against curly red chili',
    ),
    'large_red_chili': CommodityProxy(
      targetIngredientId: 'curly_red_chili',
      priceMultiplier: 1.05,
      notes: 'Cabai Merah Besar proxy',
    ),

    // Sugars & Sweeteners
    'brown_sugar': CommodityProxy(
      targetIngredientId: 'sugar',
      priceMultiplier: 1.20,
      notes: 'Gula Merah / Aren proxy against granulated sugar',
    ),
    'coconut_sugar': CommodityProxy(
      targetIngredientId: 'sugar',
      priceMultiplier: 1.25,
      notes: 'Gula Kelapa proxy',
    ),

    // Cooking Oils
    'coconut_oil': CommodityProxy(
      targetIngredientId: 'cooking_oil',
      priceMultiplier: 1.40,
      notes: 'Minyak Kelapa proxy against palm cooking oil',
    ),
    'corn_oil': CommodityProxy(
      targetIngredientId: 'cooking_oil',
      priceMultiplier: 1.60,
      notes: 'Minyak Jagung proxy',
    ),
    'olive_oil': CommodityProxy(
      targetIngredientId: 'cooking_oil',
      priceMultiplier: 3.20,
      notes: 'Minyak Zaitun / Olive oil premium proxy against cooking oil',
    ),
    'extra_virgin_olive_oil': CommodityProxy(
      targetIngredientId: 'cooking_oil',
      priceMultiplier: 3.80,
      notes: 'Extra virgin olive oil premium proxy against cooking oil',
    ),
    'bbq_sauce': CommodityProxy(
      targetIngredientId: 'chili_sauce',
      priceMultiplier: 1.35,
      notes:
          'Packaged BBQ sauce proxy against chili sauce / condiment benchmark',
    ),
    'barbecue_sauce': CommodityProxy(
      targetIngredientId: 'chili_sauce',
      priceMultiplier: 1.35,
      notes:
          'Packaged BBQ sauce proxy against chili sauce / condiment benchmark',
    ),
    'red_wine': CommodityProxy(
      targetIngredientId: 'vinegar',
      priceMultiplier: 3.50,
      notes: 'Cooking red wine acidic liquid proxy against vinegar',
    ),

    // Eggs
    'duck_egg': CommodityProxy(
      targetIngredientId: 'chicken_egg',
      priceMultiplier: 1.35,
      notes: 'Telur Bebek proxy against chicken egg',
    ),
    'quail_egg': CommodityProxy(
      targetIngredientId: 'chicken_egg',
      priceMultiplier: 0.20,
      notes: 'Telur Puyuh piece proxy against chicken egg',
    ),

    // Unreferenced & Generalized Commodities / Staples
    'tofu': CommodityProxy(
      targetIngredientId: 'white_tofu',
      priceMultiplier: 1.0,
      notes: 'General Tahu / Tofu mapped to White Tofu baseline',
    ),
    'silken_tofu': CommodityProxy(
      targetIngredientId: 'white_tofu',
      priceMultiplier: 1.25,
      notes: 'Tahu Sutra / Silken Tofu premium proxy',
    ),
    'rice': CommodityProxy(
      targetIngredientId: 'white_rice',
      priceMultiplier: 1.0,
      notes: 'General Rice mapped to White Rice benchmark',
    ),
    'flour': CommodityProxy(
      targetIngredientId: 'wheat_flour',
      priceMultiplier: 1.0,
      notes: 'General Wheat Flour / Terigu proxy',
    ),
    'chili': CommodityProxy(
      targetIngredientId: 'bird_eye_chili',
      priceMultiplier: 1.0,
      notes: 'General Chili mapped to Bird Eye Chili baseline',
    ),
    'red_chili': CommodityProxy(
      targetIngredientId: 'curly_red_chili',
      priceMultiplier: 1.0,
      notes: 'General Red Chili mapped to Curly Red Chili baseline',
    ),
    'onion': CommodityProxy(
      targetIngredientId: 'shallot_onion',
      priceMultiplier: 1.0,
      notes: 'General Yellow Onion / Bawang Bombay proxy',
    ),
    'coriander': CommodityProxy(
      targetIngredientId: 'coriander_seed',
      priceMultiplier: 1.0,
      notes: 'General Coriander mapped to Coriander Seed',
    ),
    'pepper': CommodityProxy(
      targetIngredientId: 'white_pepper',
      priceMultiplier: 1.0,
      notes: 'General Pepper mapped to White Pepper benchmark',
    ),
    'cumin': CommodityProxy(
      targetIngredientId: 'caraway_seed',
      priceMultiplier: 1.0,
      notes: 'Cumin / Jinten mapped to Caraway / Jinten Putih',
    ),
    'potato': CommodityProxy(
      targetIngredientId: 'dieng_potato',
      priceMultiplier: 1.0,
      notes: 'General Potato mapped to Dieng Potato benchmark',
    ),
    'corn': CommodityProxy(
      targetIngredientId: 'sweet_corn',
      priceMultiplier: 1.0,
      notes: 'General Corn mapped to Sweet Corn benchmark',
    ),
    'mushroom': CommodityProxy(
      targetIngredientId: 'oyster_mushroom',
      priceMultiplier: 1.0,
      notes: 'General Mushroom mapped to Oyster Mushroom benchmark',
    ),
    'lemon': CommodityProxy(
      targetIngredientId: 'local_lemon',
      priceMultiplier: 1.0,
      notes: 'General Lemon mapped to Local Lemon benchmark',
    ),
    'milk': CommodityProxy(
      targetIngredientId: 'uht_milk',
      priceMultiplier: 1.0,
      notes: 'General Milk mapped to UHT Fresh Milk benchmark',
    ),
    'cheese': CommodityProxy(
      targetIngredientId: 'cheddar_cheese',
      priceMultiplier: 1.0,
      notes: 'General Cheese mapped to Cheddar Cheese benchmark',
    ),
    'meatballs': CommodityProxy(
      targetIngredientId: 'meatball',
      priceMultiplier: 1.0,
      notes: 'General Meatballs / Bakso mapped to Beef Meatball benchmark',
    ),
    'sausage': CommodityProxy(
      targetIngredientId: 'beef_sausage',
      priceMultiplier: 1.0,
      notes: 'General Sausage mapped to Beef Sausage benchmark',
    ),
    'fish': CommodityProxy(
      targetIngredientId: 'mackerel_tuna',
      priceMultiplier: 1.0,
      notes: 'General Fish mapped to Mackerel Tuna / Tongkol benchmark',
    ),
    'apple': CommodityProxy(
      targetIngredientId: 'malang_apple',
      priceMultiplier: 1.0,
      notes: 'General Apple / Apel mapped to Malang Apple benchmark',
    ),
  };

  /// Looks up a parent proxy for an unreferenced ingredient ID.
  static CommodityProxy? findProxy(String ingredientId) {
    final clean = ingredientId
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return _proxyMap[clean];
  }

  /// Checks if an ingredient has a registered proxy.
  static bool hasProxy(String ingredientId) => findProxy(ingredientId) != null;
}
