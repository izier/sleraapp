import 'package:slera/features/recipe/domain/services/variation_goal_catalog.dart';
import 'package:test/test.dart';

void main() {
  group('VariationGoalCatalog', () {
    test('includes default templates and personalization suggestions once', () {
      final suggestions = VariationGoalCatalog.suggestions(
        dietaryPreferences: const ['Halal', 'Gluten-Free', 'High Protein'],
        foodProhibitions: const ['Pork', 'Alcohol'],
        allergies: const ['Peanuts', 'Egg'],
        cuisinePreferences: const ['Indonesian'],
        primaryGoals: const ['Save Money', 'Meal Prep'],
        appliances: const ['Air Fryer', 'Rice Cooker'],
        mealFocus: const [],
        region: 'Indonesia',
        householdSize: 4,
      );

      final keys = suggestions.map((suggestion) => suggestion.key).toList();
      expect(keys.take(4), ['halal', 'vegan', 'low_cal', 'budget']);
      expect(keys.toSet().length, keys.length);
      expect(keys, containsAll(['gluten_free', 'high_protein']));
      expect(keys, containsAll(['pork_free', 'alcohol_free']));
      expect(keys, containsAll(['peanut_free', 'egg_free']));
      expect(keys, contains('meal_prep'));
    });

    test(
      'normalizes localized and custom goal text to stable template keys',
      () {
        expect(
          VariationGoalCatalog.normalizedGoalKey('Versi rendah kalori'),
          'low_cal',
        );
        expect(
          VariationGoalCatalog.normalizedGoalKey('Jadikan lebih hemat'),
          'budget',
        );
        expect(
          VariationGoalCatalog.normalizedGoalKey('Tanpa oven'),
          'oven_free',
        );
        expect(
          VariationGoalCatalog.normalizedGoalKey('Use pantry staples'),
          'pantry_friendly',
        );
        expect(
          VariationGoalCatalog.normalizedGoalKey('My special idea'),
          'my_special_idea',
        );
      },
    );
  });
}
