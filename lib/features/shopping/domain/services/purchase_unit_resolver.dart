import '../../../../shared/models/integrated_ingredient.dart';
import '../../../../shared/utils/culinary_quantity_terms.dart';
import '../../../../shared/utils/unit_converter.dart';

class PurchaseUnitRecommendation {
  const PurchaseUnitRecommendation({
    required this.quantityLabel,
    required this.quantity,
    required this.unit,
    required this.intent,
  });

  final String quantityLabel;
  final double quantity;
  final String unit;
  final String intent;
}

class PurchaseUnitResolver {
  const PurchaseUnitResolver._();

  static PurchaseUnitRecommendation resolve({
    required IntegratedIngredient ingredient,
    String? ingredientId,
    String region = '',
    String? category,
    String? storageType,
    List<String> shoppingHabits = const [],
  }) {
    final name = ingredient.name.toLowerCase().trim();
    final identity = '${ingredientId ?? ''} $name'.toLowerCase().trim();
    final normalizedCategory = category?.toLowerCase().trim() ?? '';
    final normalizedStorageType = storageType?.toLowerCase().trim() ?? '';
    final hasBulkHabit = shoppingHabits.any((habit) {
      final lower = habit.toLowerCase();
      return lower.contains('bulk') || lower.contains('monthly');
    });
    final unit = ingredient.unit.toLowerCase().trim();
    final normalized = UnitConverter.normalize(
      ingredient.quantity,
      ingredient.unit,
    );
    final smallKitchenAmount =
        ingredient.isAsNeeded ||
        _isSmallCookingUnit(unit) ||
        (normalized.unit == 'g' && normalized.quantity < 50) ||
        (normalized.unit == 'ml' && normalized.quantity < 50);

    if (_matches(identity, _cannedKeywords)) {
      return _package('1 can');
    }

    if (_matches(identity, _eggKeywords)) {
      return _package(hasBulkHabit ? '1 dozen' : '1 pack');
    }

    if (_matches(identity, _sauceOilKeywords)) {
      return _package('1 bottle');
    }

    if (_matches(identity, _juiceKeywords)) {
      return _package('1 bottle');
    }

    if (_matches(identity, _citrusKeywords) && smallKitchenAmount) {
      return _package('1 pcs');
    }

    if (_matches(identity, _milkKeywords)) {
      return _package(_usesUsCustomary(region) ? '1 gal' : '1 carton');
    }

    if (_matches(identity, _spiceKeywords)) {
      return _package('1 jar');
    }

    if (_matches(identity, _dryStapleKeywords) &&
        (smallKitchenAmount ||
            (normalized.unit == 'g' &&
                normalized.quantity <= (hasBulkHabit ? 1000 : 250)))) {
      return _package('1 bag');
    }

    if (_matches(identity, _herbKeywords) &&
        (smallKitchenAmount ||
            normalizedCategory == 'produce' ||
            (normalized.unit == 'g' && normalized.quantity <= 50))) {
      return _package('1 bunch');
    }

    if (_matches(identity, _garlicKeywords) &&
        (smallKitchenAmount || unit == 'clove' || unit == 'siung')) {
      return _package('1 bulb');
    }

    if (normalizedStorageType == 'frozen' && smallKitchenAmount) {
      return _package('1 pack');
    }

    if (normalizedCategory == 'beverages' && normalized.unit == 'ml') {
      return _package('1 bottle');
    }

    if (smallKitchenAmount) {
      return _package('1 pack');
    }

    if (ingredient.quantityLabel.isNotEmpty) {
      return _fromLabel(ingredient.quantityLabel);
    }

    return _package('1 pack');
  }

  static PurchaseUnitRecommendation _package(String label) => _fromLabel(label);

  static PurchaseUnitRecommendation _fromLabel(String label) {
    final parsed = IntegratedIngredient.parseQuantity(label);
    return PurchaseUnitRecommendation(
      quantityLabel: label,
      quantity: parsed.quantity,
      unit: parsed.unit,
      intent: _intentFor(parsed.quantity, parsed.unit),
    );
  }

  static String _intentFor(double quantity, String unit) {
    if (CulinaryQuantityTerms.isAsNeededUnit(unit)) return 'as_needed';
    if (quantity > 0) return 'measured';
    return 'unspecified';
  }

  static bool _isSmallCookingUnit(String unit) {
    return [
      'tbsp',
      'tsp',
      'sdm',
      'sdt',
      'sendok',
      'pinch',
      'dash',
      'cubit',
      'secukupnya',
      'to taste',
      'sesuai selera',
      'siung',
      'clove',
    ].any(unit.contains);
  }

  static bool _usesUsCustomary(String region) {
    final lower = region.toLowerCase();
    return lower.contains('united states') || lower == 'us' || lower == 'usa';
  }

  static bool _matches(String name, List<String> keywords) {
    return keywords.any(name.contains);
  }

  static const _sauceOilKeywords = [
    'ketchup',
    'sauce',
    'soy sauce',
    'mayonnaise',
    'mustard',
    'vinegar',
    'oil',
    'syrup',
    'kecap',
    'saus',
    'cuka',
    'minyak',
    'sirup',
  ];

  static const _juiceKeywords = [
    'lemon juice',
    'lime juice',
    'orange juice',
    'citrus juice',
    'air lemon',
    'air jeruk',
    'perasan lemon',
    'perasan jeruk',
  ];

  static const _citrusKeywords = [
    'lemon',
    'lime',
    'jeruk nipis',
    'jeruk limau',
    'jeruk purut',
  ];

  static const _spiceKeywords = [
    'salt',
    'pepper',
    'spice',
    'powder',
    'oregano',
    'cumin',
    'paprika',
    'turmeric',
    'coriander',
    'stock powder',
    'seasoning',
    'garam',
    'merica',
    'ketumbar',
    'kunyit',
    'kaldu',
    'slera',
    'andaliman',
    'batak pepper',
    'lada batak',
    'merica batak',
    'sichuan pepper',
    'cengkeh',
    'clove',
    'pala',
    'nutmeg',
  ];

  static const _dryStapleKeywords = [
    'rice',
    'flour',
    'sugar',
    'pasta',
    'noodle',
    'oat',
    'beras',
    'tepung',
    'gula',
    'mie',
  ];

  static const _garlicKeywords = ['garlic', 'bawang putih'];

  static const _eggKeywords = ['egg', 'telur'];

  static const _herbKeywords = [
    'herb',
    'parsley',
    'cilantro',
    'coriander leaves',
    'basil',
    'mint',
    'thyme',
    'rosemary',
    'daun bawang',
    'seledri',
    'kemangi',
    'lemongrass',
    'serai',
    'sereh',
    'daun jeruk',
    'kaffir lime leaf',
    'daun salam',
    'bay leaf',
    'pandan',
    'pandan leaf',
    'kangkung',
    'bayam',
    'water spinach',
    'spinach',
  ];

  static const _cannedKeywords = [
    'canned',
    'can of',
    'tomato paste',
    'sardine',
    'tuna can',
    'kaleng',
  ];

  static const _milkKeywords = [
    'milk',
    'susu',
    'oat milk',
    'soy milk',
    'almond milk',
  ];
}
