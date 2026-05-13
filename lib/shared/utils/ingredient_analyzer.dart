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
      'chicken', 'beef', 'pork', 'fish', 'salmon', 'tuna', 'shrimp', 'prawn',
      'meat', 'steak', 'egg', 'egg white', 'egg yolk', 'lamb', 'mutton',
      'ayam', 'daging', 'sapi', 'ikan', 'telur', 'udang'
    ])) {
      return const IngredientAnalysis(
        category: 'Protein',
        storageType: 'Fridge',
        shelfLifeDays: 3,
      );
    }

    // 2. Produce (Vegetables & Fruits)
    if (_matches(lower, [
      'tomato', 'onion', 'garlic', 'spinach', 'broccoli', 'carrot', 'potato',
      'apple', 'banana', 'orange', 'lemon', 'lime', 'berry', 'strawberry',
      'lettuce', 'cucumber', 'pepper', 'chili', 'ginger', 'herb', 'parsley',
      'bawang', 'tomat', 'wortel', 'bayam', 'jeruk', 'cabai', 'jahe', 'sayur'
    ])) {
      return const IngredientAnalysis(
        category: 'Produce',
        storageType: 'Fridge',
        shelfLifeDays: 7,
      );
    }

    // 3. Dairy
    if (_matches(lower, [
      'milk', 'cheese', 'yogurt', 'butter', 'cream', 'sour cream',
      'susu', 'keju', 'mentega', 'krim'
    ])) {
      return const IngredientAnalysis(
        category: 'Dairy',
        storageType: 'Fridge',
        shelfLifeDays: 10,
      );
    }

    // 4. Pantry (Dry Goods, Oils, Spices)
    if (_matches(lower, [
      'rice', 'flour', 'sugar', 'salt', 'pepper', 'oil', 'vinegar', 'honey',
      'pasta', 'noodle', 'soy sauce', 'sauce', 'ketchup', 'spice', 'powder',
      'oregano', 'cumin', 'cinnamon', 'basil', 'coffee', 'tea',
      'beras', 'tepung', 'gula', 'garam', 'minyak', 'cuka', 'madu', 'mie', 'kopi', 'teh'
    ])) {
      return const IngredientAnalysis(
        category: 'Pantry',
        storageType: 'Dry',
        shelfLifeDays: 365,
      );
    }

    // 5. Frozen
    if (_matches(lower, [
      'frozen', 'ice cream', 'nugget', 'sausage', 'baso', 'bakso'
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
