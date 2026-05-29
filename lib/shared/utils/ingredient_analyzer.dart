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
  static IngredientAnalysis analyze(String name) {
    final lower = name.toLowerCase();

    // 1. Proteins
    if (_matches(lower, [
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
      'bean',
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
      'kacang',
    ])) {
      return const IngredientAnalysis(
        category: 'Protein',
        storageType: 'Fridge',
        shelfLifeDays: 3,
      );
    }

    // 2. Produce (Vegetables & Fruits)
    if (_matches(lower, [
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
      'bawang',
      'tomat',
      'wortel',
      'bayam',
      'jeruk',
      'cabai',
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
    ])) {
      return const IngredientAnalysis(
        category: 'Produce',
        storageType: 'Fridge',
        shelfLifeDays: 7,
      );
    }

    // 3. Dairy & Alternatives
    if (_matches(lower, [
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
      'coconut milk',
      'tofu',
      'tempeh',
      'susu',
      'keju',
      'mentega',
      'krim',
      'mayones',
      'margarin',
      'tahu',
      'tempe',
      'santan',
    ])) {
      return const IngredientAnalysis(
        category: 'Dairy',
        storageType: 'Fridge',
        shelfLifeDays: 10,
      );
    }

    // 4. Pantry (Dry Goods, Grains, Oils)
    if (_matches(lower, [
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
    ])) {
      return const IngredientAnalysis(
        category: 'Pantry',
        storageType: 'Dry',
        shelfLifeDays: 365,
      );
    }

    // 5. Spices & Seasonings (Bumbu)
    if (_matches(lower, [
      'spice',
      'powder',
      'oregano',
      'cumin',
      'cinnamon',
      'basil',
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
      'baking soda',
      'baking powder',
      'kunyit',
      'ketumbar',
      'cengkeh',
      'pala',
      'lengkuas',
      'jahe',
      'kemiri',
      'terasi',
      'penyedap',
      'garam',
      'merica',
      'ketumbar',
      'jinten',
      'kayu manis',
    ])) {
      return const IngredientAnalysis(
        category: 'Pantry',
        storageType: 'Dry',
        shelfLifeDays: 730,
      );
    }

    // 6. Beverages
    if (_matches(lower, [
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
      'air',
      'sirup',
    ])) {
      return const IngredientAnalysis(
        category: 'Beverages',
        storageType: 'Pantry',
        shelfLifeDays: 180,
      );
    }

    // 5. Frozen
    if (_matches(lower, [
      'frozen',
      'ice cream',
      'nugget',
      'sausage',
      'baso',
      'bakso',
    ])) {
      return const IngredientAnalysis(
        category: 'Frozen',
        storageType: 'Frozen',
        shelfLifeDays: 90,
      );
    }

    // Default
    return const IngredientAnalysis(
      category: 'Other',
      storageType: 'Pantry',
      shelfLifeDays: 30,
    );
  }

  static bool _matches(String name, List<String> keywords) {
    return keywords.any((k) => name.contains(k));
  }

  /// Calculates automated confidence level based on shelf life
  static double calculateEffectiveConfidence({
    required double initialConfidence,
    required DateTime lastUpdatedAt,
    required int shelfLifeDays,
  }) {
    if (initialConfidence < 0.9) return initialConfidence; // Already uncertain

    final age = DateTime.now().difference(lastUpdatedAt).inDays;
    if (age >= shelfLifeDays) {
      return 0.5; // Mark as "Might be out"
    } else if (age >= shelfLifeDays * 0.7) {
      return 0.8; // Degrading confidence
    }

    return initialConfidence;
  }
}
