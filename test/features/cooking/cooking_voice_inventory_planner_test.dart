import 'package:slera/features/cooking/domain/services/cooking_voice_inventory_planner.dart';
import 'package:slera/features/pantry/domain/entities/confidence_level.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildCookingVoiceShoppingPlan', () {
    test('uses matched recipe ingredient metadata for shopping writes', () {
      final plan = buildCookingVoiceShoppingPlan(
        rawSubject: 'garlic',
        recipe: _recipe(),
        languageCode: 'en',
      );

      expect(plan?.name, 'garlic');
      expect(plan?.confirmationName, 'garlic');
      expect(plan?.quantity, '2 clove');
      expect(plan?.ingredientId, 'garlic');
    });

    test(
      'matches translated subject but writes stable original ingredient',
      () {
        final plan = buildCookingVoiceShoppingPlan(
          rawSubject: 'bawang putih',
          recipe: _recipe(
            translations: const {
              'id': {
                'ingredients': [
                  {'id': 'garlic', 'name': 'bawang putih'},
                ],
              },
            },
          ),
          languageCode: 'id',
        );

        expect(plan?.name, 'garlic');
        expect(plan?.confirmationName, 'bawang putih');
        expect(plan?.quantity, '2 clove');
        expect(plan?.ingredientId, 'garlic');
      },
    );

    test(
      'allows freeform shopping subjects when no recipe ingredient matches',
      () {
        final plan = buildCookingVoiceShoppingPlan(
          rawSubject: 'paper towels',
          recipe: _recipe(),
          languageCode: 'en',
        );

        expect(plan?.name, 'paper towels');
        expect(plan?.quantity, '');
        expect(plan?.ingredientId, isNull);
      },
    );
  });

  group('buildCookingVoiceUsedIngredientPlan', () {
    test('targets an unchecked recipe ingredient', () {
      final plan = buildCookingVoiceUsedIngredientPlan(
        rawSubject: 'garlic',
        recipe: _recipe(),
        languageCode: 'en',
        checkedIngredientIds: const {},
      );

      expect(plan?.ingredientId, 'garlic');
      expect(plan?.ingredientName, 'garlic');
      expect(plan?.alreadyChecked, isFalse);
    });

    test('marks already checked ingredient without another toggle', () {
      final plan = buildCookingVoiceUsedIngredientPlan(
        rawSubject: 'garlic',
        recipe: _recipe(),
        languageCode: 'en',
        checkedIngredientIds: const {'garlic'},
      );

      expect(plan?.alreadyChecked, isTrue);
    });
  });

  group('buildCookingVoiceLeftoverPlan', () {
    test('builds a one-serving pantry draft from spoken subject', () {
      final plan = buildCookingVoiceLeftoverPlan(
        rawSubject: 'leftover rice',
        fallbackRecipeTitle: 'Chicken Rice',
      );

      expect(plan?.subject, 'leftover rice');
      expect(plan?.draft.name, 'leftover rice');
      expect(plan?.draft.amount, 1);
      expect(plan?.draft.unit, 'serving');
      expect(plan?.draft.confidence, ConfidenceLevel.medium);
    });

    test('falls back to recipe title when subject is empty', () {
      final plan = buildCookingVoiceLeftoverPlan(
        rawSubject: null,
        fallbackRecipeTitle: 'Chicken Rice',
      );

      expect(plan?.subject, 'Chicken Rice');
      expect(plan?.draft.name, 'Chicken Rice');
    });

    test('returns null when neither subject nor recipe title is usable', () {
      final plan = buildCookingVoiceLeftoverPlan(
        rawSubject: null,
        fallbackRecipeTitle: '  ',
      );

      expect(plan, isNull);
    });
  });
}

Recipe _recipe({Map<String, dynamic> translations = const {}}) {
  return Recipe(
    id: 'recipe-1',
    title: 'Chicken Rice',
    description: 'Simple dinner',
    ingredients: const [
      Ingredient(
        id: 'garlic',
        name: 'garlic',
        displayName: '2 cloves garlic',
        quantity: 2,
        unit: 'clove',
        ingredientId: 'garlic',
      ),
    ],
    steps: const [Step(index: 0, instruction: 'Cook everything.')],
    authorId: 'author-1',
    createdAt: DateTime(2026, 6, 13),
    servings: 2,
    sourceType: 'manual',
    originalLanguage: 'en',
    translations: translations,
  );
}
