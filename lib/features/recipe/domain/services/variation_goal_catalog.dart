enum VariationGoalCategory {
  dietary,
  restriction,
  allergy,
  goal,
  equipment,
  household,
  cuisine,
  regional,
}

class VariationGoalSuggestion {
  const VariationGoalSuggestion({
    required this.key,
    required this.category,
    this.sourceValue,
  });

  final String key;
  final VariationGoalCategory category;
  final String? sourceValue;
}

class VariationGoalCatalog {
  const VariationGoalCatalog._();

  static const defaultTemplateKeys = ['halal', 'vegan', 'low_cal', 'budget'];

  static const templateGoalKeys = {
    'halal',
    'vegan',
    'vegetarian',
    'gluten_free',
    'dairy_free',
    'low_sodium',
    'high_protein',
    'low_carb',
    'keto',
    'kosher',
    'jain',
    'pescatarian',
    'low_cal',
    'budget',
    'peanut_free',
    'seafood_free',
    'egg_free',
    'pork_free',
    'alcohol_free',
    'faster',
    'beginner_friendly',
    'meal_prep',
    'kid_friendly',
    'reduce_sugar',
    'use_leftovers',
    'pantry_friendly',
    'air_fryer',
    'rice_cooker',
    'oven_free',
    'no_blender',
    'for_one',
    'family_size',
    'local_pantry_swap',
    'indonesian_style',
    'japanese_style',
    'italian_style',
    'mexican_style',
    'indian_style',
    'chinese_style',
    'french_style',
    'thai_style',
    'mediterranean_style',
    'african_style',
    'vietnamese_style',
    'middle_eastern_style',
    'korean_style',
    'spanish_style',
    'greek_style',
    'turkish_style',
    'brazilian_style',
  };

  static List<VariationGoalSuggestion> suggestions({
    required List<String> dietaryPreferences,
    required List<String> foodProhibitions,
    required List<String> allergies,
    required List<String> cuisinePreferences,
    required List<String> primaryGoals,
    required List<String> appliances,
    required List<String> mealFocus,
    required String region,
    required int householdSize,
    int limit = 14,
  }) {
    final suggestions = <String, VariationGoalSuggestion>{};

    void add(String key, VariationGoalCategory category, [String? source]) {
      if (!templateGoalKeys.contains(key)) return;
      suggestions.putIfAbsent(
        key,
        () => VariationGoalSuggestion(
          key: key,
          category: category,
          sourceValue: source,
        ),
      );
    }

    for (final key in defaultTemplateKeys) {
      add(key, VariationGoalCategory.dietary);
    }

    for (final preference in dietaryPreferences) {
      final key = _dietaryKey(preference);
      if (key != null) add(key, VariationGoalCategory.dietary, preference);
    }

    for (final prohibition in foodProhibitions) {
      final key = _prohibitionKey(prohibition);
      if (key != null) {
        add(key, VariationGoalCategory.restriction, prohibition);
      }
    }

    for (final allergy in allergies) {
      final key = _allergyKey(allergy);
      if (key != null) add(key, VariationGoalCategory.allergy, allergy);
    }

    for (final goal in primaryGoals) {
      for (final key in _goalKeys(goal)) {
        add(key, VariationGoalCategory.goal, goal);
      }
    }

    for (final appliance in appliances) {
      final key = _applianceKey(appliance);
      if (key != null) add(key, VariationGoalCategory.equipment, appliance);
    }

    if (householdSize == 1) {
      add('for_one', VariationGoalCategory.household);
    } else if (householdSize >= 4) {
      add('family_size', VariationGoalCategory.household);
    }

    for (final meal in mealFocus) {
      final key = _mealFocusKey(meal);
      if (key != null) add(key, VariationGoalCategory.goal, meal);
    }

    for (final cuisine in cuisinePreferences) {
      final key = _cuisineKey(cuisine);
      if (key != null) add(key, VariationGoalCategory.cuisine, cuisine);
    }

    if (region.trim().isNotEmpty) {
      add('local_pantry_swap', VariationGoalCategory.regional, region);
    }

    return suggestions.values.take(limit).toList(growable: false);
  }

  static String normalizedGoalKey(String goal) {
    final normalized = _normalize(goal);
    if (templateGoalKeys.contains(normalized)) return normalized;

    if (normalized.contains('halal')) return 'halal';
    if (normalized.contains('vegan')) return 'vegan';
    if (normalized.contains('vegetarian')) return 'vegetarian';
    if (normalized.contains('gluten')) return 'gluten_free';
    if (normalized.contains('dairy') || normalized.contains('susu')) {
      return 'dairy_free';
    }
    if (normalized.contains('sodium') || normalized.contains('garam')) {
      return 'low_sodium';
    }
    if (normalized.contains('protein')) return 'high_protein';
    if (normalized.contains('carb') || normalized.contains('karbo')) {
      return 'low_carb';
    }
    if (normalized.contains('keto')) return 'keto';
    if (normalized.contains('kosher')) return 'kosher';
    if (normalized.contains('jain')) return 'jain';
    if (normalized.contains('pesc')) return 'pescatarian';
    if (normalized.contains('calorie') ||
        normalized.contains('calori') ||
        normalized.contains('kalori') ||
        normalized.contains('low_cal')) {
      return 'low_cal';
    }
    if (normalized.contains('budget') ||
        normalized.contains('cheap') ||
        normalized.contains('hemat')) {
      return 'budget';
    }
    if (normalized.contains('peanut') || normalized.contains('kacang_tanah')) {
      return 'peanut_free';
    }
    if (normalized.contains('seafood') || normalized.contains('makanan_laut')) {
      return 'seafood_free';
    }
    if (normalized.contains('egg') || normalized.contains('telur')) {
      return 'egg_free';
    }
    if (normalized.contains('pork') || normalized.contains('babi')) {
      return 'pork_free';
    }
    if (normalized.contains('alcohol') || normalized.contains('alkohol')) {
      return 'alcohol_free';
    }
    if (normalized.contains('faster') ||
        normalized.contains('quick') ||
        normalized.contains('cepat')) {
      return 'faster';
    }
    if (normalized.contains('beginner') || normalized.contains('pemula')) {
      return 'beginner_friendly';
    }
    if (normalized.contains('meal_prep')) return 'meal_prep';
    if (normalized.contains('kid') || normalized.contains('anak')) {
      return 'kid_friendly';
    }
    if (normalized.contains('sugar') || normalized.contains('gula')) {
      return 'reduce_sugar';
    }
    if (normalized.contains('leftover') || normalized.contains('sisa')) {
      return 'use_leftovers';
    }
    if (normalized.contains('pantry') || normalized.contains('stok')) {
      return 'pantry_friendly';
    }
    if (normalized.contains('air_fryer')) return 'air_fryer';
    if (normalized.contains('rice_cooker')) return 'rice_cooker';
    if (normalized.contains('oven_free') || normalized.contains('tanpa_oven')) {
      return 'oven_free';
    }
    if (normalized.contains('no_blender') ||
        normalized.contains('tanpa_blender')) {
      return 'no_blender';
    }
    if (normalized.contains('for_one') || normalized.contains('satu_porsi')) {
      return 'for_one';
    }
    if (normalized.contains('family') || normalized.contains('keluarga')) {
      return 'family_size';
    }
    if (normalized.contains('local') || normalized.contains('lokal')) {
      return 'local_pantry_swap';
    }

    return normalized.isEmpty ? 'custom' : normalized;
  }

  static bool isTemplateGoalKey(String goalKey) {
    return templateGoalKeys.contains(goalKey);
  }

  static String? _dietaryKey(String value) {
    final normalized = _normalize(value);
    if (normalized.contains('vegetarian')) return 'vegetarian';
    if (normalized.contains('vegan')) return 'vegan';
    if (normalized.contains('gluten')) return 'gluten_free';
    if (normalized.contains('dairy')) return 'dairy_free';
    if (normalized.contains('sodium')) return 'low_sodium';
    if (normalized.contains('high_protein')) return 'high_protein';
    if (normalized.contains('low_carb')) return 'low_carb';
    if (normalized.contains('halal')) return 'halal';
    if (normalized.contains('keto')) return 'keto';
    if (normalized.contains('kosher')) return 'kosher';
    if (normalized.contains('jain')) return 'jain';
    if (normalized.contains('pesc')) return 'pescatarian';
    return null;
  }

  static String? _prohibitionKey(String value) {
    final normalized = _normalize(value);
    if (normalized.contains('pork')) return 'pork_free';
    if (normalized.contains('alcohol')) return 'alcohol_free';
    if (normalized.contains('gluten')) return 'gluten_free';
    if (normalized.contains('dairy')) return 'dairy_free';
    if (normalized.contains('sugar')) return 'reduce_sugar';
    if (normalized.contains('shellfish') || normalized.contains('seafood')) {
      return 'seafood_free';
    }
    return null;
  }

  static String? _allergyKey(String value) {
    final normalized = _normalize(value);
    if (normalized.contains('peanut')) return 'peanut_free';
    if (normalized.contains('tree_nut')) return 'peanut_free';
    if (normalized.contains('seafood') || normalized.contains('shellfish')) {
      return 'seafood_free';
    }
    if (normalized.contains('egg')) return 'egg_free';
    if (normalized.contains('dairy')) return 'dairy_free';
    if (normalized.contains('gluten')) return 'gluten_free';
    return null;
  }

  static Iterable<String> _goalKeys(String value) sync* {
    final normalized = _normalize(value);
    if (normalized.contains('save_money')) yield 'budget';
    if (normalized.contains('save_time')) yield 'faster';
    if (normalized.contains('learn')) yield 'beginner_friendly';
    if (normalized.contains('healthy')) yield 'low_cal';
    if (normalized.contains('meal_prep')) yield 'meal_prep';
    if (normalized.contains('reduce_waste')) {
      yield 'use_leftovers';
      yield 'pantry_friendly';
    }
    if (normalized.contains('kids')) yield 'kid_friendly';
    if (normalized.contains('veggies')) yield 'vegetarian';
    if (normalized.contains('muscle')) yield 'high_protein';
    if (normalized.contains('sugar')) yield 'reduce_sugar';
  }

  static String? _applianceKey(String value) {
    final normalized = _normalize(value);
    if (normalized.contains('air_fryer')) return 'air_fryer';
    if (normalized.contains('rice_cooker')) return 'rice_cooker';
    if (normalized.contains('blender')) return 'no_blender';
    return null;
  }

  static String? _mealFocusKey(String value) {
    final normalized = _normalize(value);
    if (normalized.contains('dessert')) return 'reduce_sugar';
    if (normalized.contains('snack')) return 'faster';
    if (normalized.contains('workout')) return 'high_protein';
    return null;
  }

  static String? _cuisineKey(String value) {
    final normalized = _normalize(value);
    if (normalized.isEmpty) return null;
    final key = '${normalized}_style';
    return templateGoalKeys.contains(key) ? key : null;
  }

  static final RegExp _nonAlnumRegex = RegExp(r'[^a-z0-9]+');
  static final RegExp _edgeUnderscoreRegex = RegExp(r'^_+|_+$');

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('&', ' and ')
        .replaceAll(_nonAlnumRegex, '_')
        .replaceAll(_edgeUnderscoreRegex, '');
  }
}
