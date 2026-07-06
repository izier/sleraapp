import 'package:slera/features/cooking/domain/services/cooking_voice_recipe_text.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses cached translated recipe text for the requested language', () {
    final recipe = _recipe(
      translations: const {
        'id': {
          'title': 'Nasi Tomat',
          'description': 'Hangat dan sederhana',
          'ingredients': [
            {
              'id': 'tomato',
              'name': 'tomat',
              'displayName': '2 tomat',
              'quantity': 2,
              'unit': 'pcs',
            },
          ],
          'steps': [
            {
              'index': 0,
              'instruction': 'Tumis tomat sampai lembut.',
              'timers': [180],
            },
          ],
        },
      },
    );

    final selected = cookingVoiceRecipeForLanguage(recipe, 'id-ID');

    expect(selected.title, 'Nasi Tomat');
    expect(selected.description, 'Hangat dan sederhana');
    expect(selected.ingredients.single.name, 'tomat');
    expect(selected.ingredients.single.displayName, '2 tomat');
    expect(selected.steps.single.instruction, 'Tumis tomat sampai lembut.');
    expect(selected.steps.single.timers, [180]);
  });

  test('falls back to original text when translation is absent or partial', () {
    final recipe = _recipe(
      translations: const {
        'id': {
          'title': 'Nasi Tomat',
          'ingredients': [
            {'displayName': '2 tomat'},
          ],
        },
      },
    );

    final selected = cookingVoiceRecipeForLanguage(recipe, 'id');

    expect(selected.title, 'Nasi Tomat');
    expect(selected.description, recipe.description);
    expect(selected.ingredients.single.name, recipe.ingredients.single.name);
    expect(selected.ingredients.single.displayName, '2 tomat');
    expect(selected.steps.single.instruction, recipe.steps.single.instruction);
  });

  test(
    'keeps original recipe when target language matches original language',
    () {
      final recipe = _recipe(
        translations: const {
          'id': {'title': 'Nasi Tomat'},
        },
      );

      expect(
        identical(cookingVoiceRecipeForLanguage(recipe, 'en'), recipe),
        isTrue,
      );
    },
  );
}

Recipe _recipe({Map<String, dynamic> translations = const {}}) {
  return Recipe(
    id: 'recipe-1',
    title: 'Tomato Rice',
    description: 'Warm and simple',
    ingredients: const [
      Ingredient(
        id: 'tomato',
        name: 'tomato',
        displayName: '2 tomatoes',
        quantity: 2,
        unit: 'pcs',
      ),
    ],
    steps: const [
      Step(index: 0, instruction: 'Cook tomatoes until soft.', timers: [120]),
    ],
    authorId: 'author-1',
    createdAt: DateTime(2026, 6, 13),
    servings: 2,
    sourceType: 'manual',
    originalLanguage: 'en',
    translations: translations,
  );
}
