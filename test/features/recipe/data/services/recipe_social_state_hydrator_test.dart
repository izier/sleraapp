import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/features/recipe/data/services/recipe_social_state_hydrator.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';

void main() {
  group('RecipeSocialStateHydrator', () {
    test('parentRecipeId strips generated variation suffixes', () {
      expect(
        RecipeSocialStateHydrator.parentRecipeId('abc_var_halal'),
        'abc',
      );
      expect(RecipeSocialStateHydrator.parentRecipeId('abc'), 'abc');
    });

    test('hydrateAll short-circuits without a signed-in user', () async {
      final recipes = [_recipe('a'), _recipe('b_var_budget')];

      final hydrated = await RecipeSocialStateHydrator.hydrateAll(
        recipes: recipes,
        userId: null,
      );

      expect(hydrated, recipes);
      expect(hydrated.every((recipe) => !recipe.isLikedByMe), isTrue);
    });
  });
}

Recipe _recipe(String id) {
  return Recipe(
    id: id,
    title: 'Recipe $id',
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'author-1',
    createdAt: DateTime.utc(2026),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
  );
}
