import 'package:slera/features/meal_planning/domain/services/pantry_recipe_recommender.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PantryRecipeRecommender', () {
    test('ranks recipes that use expiring pantry items first', () {
      final now = DateTime(2026, 5, 31, 10);
      const recommender = PantryRecipeRecommender();

      final result = recommender.recommend(
        recipes: [
          _recipe(
            id: 'rice-bowl',
            title: 'Rice Bowl',
            ingredients: [_ingredient('rice')],
          ),
          _recipe(
            id: 'tomato-pasta',
            title: 'Tomato Pasta',
            ingredients: [_ingredient('tomato')],
          ),
        ],
        pantryLines: [
          _line(
            name: 'rice',
            now: now,
            expirationExpected: now.add(const Duration(days: 120)),
          ),
          _line(
            name: 'tomato',
            now: now,
            expirationExpected: now.add(const Duration(days: 1)),
          ),
        ],
        now: now,
      );

      expect(result.suggestions.first.recipe.id, 'tomato-pasta');
      expect(result.suggestions.first.expiringIngredients, contains('tomato'));
      expect(
        result.suggestions.first.primaryExplanation,
        contains('should be cooked soon'),
      );
    });

    test('explains missing cost and pantry uncertainty', () {
      final now = DateTime(2026, 5, 31, 10);
      const recommender = PantryRecipeRecommender();

      final result = recommender.recommend(
        recipes: [
          _recipe(
            id: 'yogurt-toast',
            title: 'Yogurt Toast',
            ingredients: [_ingredient('yogurt'), _ingredient('bread')],
          ),
        ],
        pantryLines: [
          _line(
            name: 'yogurt',
            now: now.subtract(const Duration(days: 20)),
            shelfLifeDays: 10,
            quantityConfidence: 0.6,
          ),
        ],
        missingIngredientCosts: const {'bread': 18000},
        now: now,
      );

      final suggestion = result.suggestions.single;
      expect(suggestion.missingIngredients, contains('bread'));
      expect(suggestion.uncertainIngredients, contains('yogurt'));
      expect(suggestion.estimatedMissingCost, 18000);
      expect(
        suggestion.trustExplanations,
        contains('Some pantry matches need confirmation.'),
      );
    });

    test('uses injected recommendation copy for user-facing explanations', () {
      final now = DateTime.now();
      const recommender = PantryRecipeRecommender();

      final result = recommender.recommend(
        recipes: [
          _recipe(
            id: 'rice-bowl',
            title: 'Rice Bowl',
            ingredients: [_ingredient('rice')],
          ),
        ],
        pantryLines: [_line(name: 'rice', now: now)],
        copy: const PantryRecommendationCopy(
          readyFromPantry: 'Siap dari stok dapur.',
        ),
        now: now,
      );

      expect(
        result.suggestions.single.primaryExplanation,
        'Siap dari stok dapur.',
      );
    });

    test('does not boost already-expired items as expiring soon', () {
      final now = DateTime(2026, 5, 31, 10);
      const recommender = PantryRecipeRecommender();
      final result = recommender.recommend(
        recipes: [
          _recipe(
            id: 'expired-milk-pancake',
            title: 'Milk Pancake',
            ingredients: [_ingredient('milk')],
          ),
          _recipe(
            id: 'fresh-tomato-soup',
            title: 'Tomato Soup',
            ingredients: [_ingredient('tomato')],
          ),
        ],
        pantryLines: [
          _line(
            name: 'milk',
            now: now,
            expirationExpected: now.subtract(const Duration(days: 5)),
          ),
          _line(
            name: 'tomato',
            now: now,
            expirationExpected: now.add(const Duration(days: 1)),
          ),
        ],
        now: now,
      );
      expect(result.suggestions.first.recipe.id, 'fresh-tomato-soup');
      final milkSuggestion = result.suggestions.firstWhere(
        (s) => s.recipe.id == 'expired-milk-pancake',
      );
      expect(milkSuggestion.expiringIngredients, isEmpty);
    });

    test('hides recipes that conflict with allergies or food rules', () {
      final now = DateTime(2026, 5, 31, 10);
      const recommender = PantryRecipeRecommender();

      final result = recommender.recommend(
        recipes: [
          _recipe(
            id: 'peanut-noodles',
            title: 'Peanut Noodles',
            ingredients: [_ingredient('peanut sauce')],
          ),
          _recipe(
            id: 'garlic-rice',
            title: 'Garlic Rice',
            ingredients: [_ingredient('garlic'), _ingredient('rice')],
          ),
        ],
        pantryLines: [
          _line(name: 'garlic', now: now),
          _line(name: 'rice', now: now),
        ],
        profile: const PantryRecommendationProfile(allergies: ['peanuts']),
        now: now,
      );

      expect(result.suggestions.single.recipe.id, 'garlic-rice');
      expect(result.hidden.single.recipe.id, 'peanut-noodles');
      expect(result.hidden.single.reasons.single, contains('peanuts'));
    });
  });
}

Recipe _recipe({
  required String id,
  required String title,
  required List<Ingredient> ingredients,
}) {
  return Recipe(
    id: id,
    title: title,
    description: '',
    ingredients: ingredients,
    steps: const [],
    authorId: 'author',
    createdAt: DateTime(2026),
    servings: 2,
    sourceType: 'manual',
    originalLanguage: 'en',
  );
}

Ingredient _ingredient(String name) {
  return Ingredient(
    id: name,
    name: name,
    displayName: name,
    quantity: 1,
    unit: 'pcs',
  );
}

PantryLine _line({
  required String name,
  required DateTime now,
  DateTime? expirationExpected,
  int shelfLifeDays = 30,
  double quantityConfidence = 0.95,
}) {
  return PantryLine(
    id: name,
    householdId: 'private_user',
    ingredientId: name,
    displayName: name,
    quantityValue: 1,
    quantityUnit: 'pcs',
    unitFamily: UnitFamily.count,
    quantityConfidence: quantityConfidence,
    identityConfidence: 0.95,
    expirationExpected: expirationExpected,
    expirationConfidence: expirationExpected == null ? 0 : 0.9,
    shelfLifeDays: shelfLifeDays,
    lastEventAt: now,
    lastUpdatedAt: now,
  );
}
