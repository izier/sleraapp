import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/data/models/recipe_search_index.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';

void main() {
  group('RecipeSearchIndex.fieldsFor', () {
    test('indexes CJK title and ingredients without prose/stopword truncation', () {
      final recipe = Recipe(
        id: 'rec_fried_rice',
        title: 'The Best Chinese Egg Fried Rice (鸡蛋炒饭)',
        description:
            'A quick and classic recipe that only takes minutes to make, focusing on essential techniques without sticking in a hot wok or skillet for weeknight dinners.',
        authorId: 'user_1',
        servings: 2,
        sourceType: 'imported',
        sourceAuthor: 'Mandy Souped Up Recipes',
        originalLanguage: 'en',
        tags: const ['beginner', 'budget', 'vegetarian'],
        ingredients: const [
          Ingredient(
            id: '1',
            name: 'jasmine rice',
            displayName: '2 cups jasmine rice',
            quantity: 2,
            unit: 'cups',
          ),
          Ingredient(
            id: '2',
            name: 'sesame oil',
            displayName: '1 tbsp sesame oil',
            quantity: 1,
            unit: 'tbsp',
          ),
        ],
        steps: const [Step(index: 0, instruction: 'Stir fry everything.')],
        createdAt: DateTime(2026, 12, 1),
      );

      final fields = RecipeSearchIndex.fieldsFor(recipe);
      final tokens = (fields['searchTokens'] as List).cast<String>();

      expect(tokens.length, lessThanOrEqualTo(100));
      expect(tokens, contains('鸡蛋炒饭'));
      expect(tokens, contains('jasmine'));
      expect(tokens, contains('sesame'));
      expect(tokens, isNot(contains('the')));
      expect(tokens, isNot(contains('and')));
      expect(tokens, isNot(contains('without')));
      expect(tokens, isNot(contains('techniques')));
    });
  });
}
