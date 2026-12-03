import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/services/ai/recipe_adaptation_service.dart';

void main() {
  group('RecipeAdaptationService.validateAndBuildAdaptedRecipe', () {
    final chickenRecipe = Recipe(
      id: 'rec_chicken',
      title: 'Honey Garlic Chicken Breast',
      description: 'Pan-seared chicken breast in honey garlic glaze.',
      authorId: 'user_1',
      servings: 2,
      sourceType: 'imported',
      originalLanguage: 'en',
      ingredients: const [
        Ingredient(
          id: 'ing_1',
          name: 'chicken breast',
          displayName: '500 g / 1 lb chicken breast',
          quantity: 500,
          unit: 'g',
          ingredientId: 'chicken_breast',
        ),
        Ingredient(
          id: 'ing_2',
          name: 'honey',
          displayName: '3 tbsp honey',
          quantity: 3,
          unit: 'tbsp',
          ingredientId: 'honey',
        ),
        Ingredient(
          id: 'ing_3',
          name: 'garlic',
          displayName: '4 cloves garlic',
          quantity: 4,
          unit: 'cloves',
          ingredientId: 'garlic',
        ),
      ],
      steps: const [
        Step(index: 0, instruction: 'Sear chicken and glaze with honey garlic.'),
      ],
      createdAt: DateTime(2026, 12, 1),
    );

    test('rejects hallucinated dish drift (Halal Beef Bourguignon)', () {
      expect(
        () => RecipeAdaptationService.validateAndBuildAdaptedRecipe(
          chickenRecipe,
          {
            'title': 'Halal Beef Bourguignon',
            'description': 'Classic beef stew adapted with beef broth.',
            'ingredients': [
              {'id': 'ing_1', 'name': 'beef chuck roast', 'quantity': 900, 'unit': 'g'},
              {'id': 'ing_2', 'name': 'beef broth', 'quantity': 2, 'unit': 'cups'},
              {'id': 'ing_3', 'name': 'carrots', 'quantity': 2, 'unit': 'pcs'},
            ],
            'steps': [
              {'index': 0, 'instruction': 'Braise beef for 2 hours.'},
            ],
          },
          'Adapt this recipe for Halal version while preserving the dish identity.',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('accepts valid halal adaptation and does not leak mismatched fallback displayName', () {
      final adapted = RecipeAdaptationService.validateAndBuildAdaptedRecipe(
        chickenRecipe,
        {
          'title': 'Halal Honey Garlic Chicken Breast',
          'description': 'Uses halal-certified chicken breast and alcohol-free soy sauce.',
          'ingredients': [
            {
              'id': 'ing_1',
              'name': 'halal chicken breast',
              'quantity': 500,
              'unit': 'g',
              'ingredientId': 'halal_chicken_breast',
            },
            {
              'id': 'ing_2',
              'name': 'honey',
              'quantity': 3,
              'unit': 'tbsp',
            },
            {
              'id': 'ing_3',
              'name': 'garlic',
              'quantity': 4,
              'unit': 'cloves',
            },
          ],
          'steps': [
            {'index': 0, 'instruction': 'Sear halal chicken and glaze.'},
          ],
          'relationshipGrade': 'template_variation',
        },
        'Halal version',
      );

      expect(adapted.title, 'Halal Honey Garlic Chicken Breast');
      // Changed ingredient name must not inherit the old chicken displayName.
      expect(adapted.ingredients.first.displayName, '');
      // Unchanged ingredient name keeps its original displayName.
      expect(adapted.ingredients[1].displayName, '3 tbsp honey');
    });
  });
}
