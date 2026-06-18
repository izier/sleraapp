import 'package:bumbu/features/cooking/domain/services/cooking_voice_inventory_matcher.dart';
import 'package:bumbu/features/recipe/domain/entities/ingredient.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';
import 'package:bumbu/features/recipe/domain/entities/step.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('matchingCookingVoiceIngredient', () {
    test('matches original ingredient names for voice shopping actions', () {
      final match = matchingCookingVoiceIngredient(
        rawSubject: 'the chicken breast',
        recipe: _recipe(),
        languageCode: 'en',
      );

      expect(match?.id, 'chicken');
      expect(match?.name, 'chicken breast');
    });

    test(
      'matches cached translated ingredient names but returns original row',
      () {
        final match = matchingCookingVoiceIngredient(
          rawSubject: 'bawang putih',
          recipe: _recipe(
            translations: const {
              'id': {
                'ingredients': [
                  {'id': 'chicken', 'name': 'ayam fillet'},
                  {'id': 'garlic', 'name': 'bawang putih'},
                ],
              },
            },
          ),
          languageCode: 'id',
        );

        expect(match?.id, 'garlic');
        expect(match?.name, 'garlic');
      },
    );

    test('does not guess when the subject is too vague', () {
      final match = matchingCookingVoiceIngredient(
        rawSubject: 'x',
        recipe: _recipe(),
        languageCode: 'en',
      );

      expect(match, isNull);
    });
  });

  group('cookingVoiceSubject', () {
    test('removes filler words and trailing punctuation', () {
      expect(cookingVoiceSubject('the garlic?'), 'garlic');
      expect(cookingVoiceSubject('bawang putih ini!'), 'bawang putih');
    });

    test('returns null for empty subjects', () {
      expect(cookingVoiceSubject('the'), isNull);
      expect(cookingVoiceSubject(null), isNull);
    });
  });

  test('cookingVoiceIngredientQuantityLabel formats positive quantities', () {
    expect(cookingVoiceIngredientQuantityLabel(2, 'pcs'), '2 pcs');
    expect(cookingVoiceIngredientQuantityLabel(0, 'pcs'), '');
  });
}

Recipe _recipe({Map<String, dynamic> translations = const {}}) {
  return Recipe(
    id: 'recipe-1',
    title: 'Chicken Rice',
    description: 'Simple dinner',
    ingredients: const [
      Ingredient(
        id: 'chicken',
        name: 'chicken breast',
        displayName: '200 g chicken breast',
        quantity: 200,
        unit: 'g',
        ingredientId: 'chicken_breast',
      ),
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
