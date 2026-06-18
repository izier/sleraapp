import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';
import 'package:bumbu/features/recipe/presentation/providers/recipe_adaptation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  group('RecipeAdaptationController unit tests', () {
    test('blocks adaptation if recipe is already variation-derived', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(
        recipeAdaptationProvider('test_recipe').notifier,
      );

      final variationDerivedRecipe = Recipe(
        id: 'var_recipe',
        title: 'Halal Chicken Pasta',
        description: 'Adapted version',
        ingredients: const [],
        steps: const [],
        authorId: 'user_123',
        createdAt: DateTime.now(),
        servings: 4,
        sourceType: 'variation', // variation-derived
        originalLanguage: 'en',
      );

      await controller.adapt(variationDerivedRecipe, 'make it vegan');

      final state = container.read(recipeAdaptationProvider('test_recipe'));
      expect(state.isAdapting, isFalse);
      expect(state.error, 'variation_ception_blocked');
      expect(state.adaptedRecipe, isNull);
    });

    test('blocks adaptation if recipe has parentRecipeId set', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(
        recipeAdaptationProvider('test_recipe').notifier,
      );

      final variationDerivedRecipe = Recipe(
        id: 'var_recipe_2',
        title: 'Halal Chicken Pasta',
        description: 'Adapted version',
        ingredients: const [],
        steps: const [],
        authorId: 'user_123',
        createdAt: DateTime.now(),
        servings: 4,
        sourceType: 'manual',
        originalLanguage: 'en',
        parentRecipeId: 'original_recipe_id', // variation-derived
      );

      await controller.adapt(variationDerivedRecipe, 'make it vegan');

      final state = container.read(recipeAdaptationProvider('test_recipe'));
      expect(state.isAdapting, isFalse);
      expect(state.error, 'variation_ception_blocked');
    });

    test('blocks adaptation if recipe is inspired by another recipe', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(
        recipeAdaptationProvider('test_recipe').notifier,
      );

      final inspiredRecipe = Recipe(
        id: 'inspired_recipe',
        title: 'Lentil Curry Inspired by Fried Chicken',
        description: 'A new recipe candidate',
        ingredients: const [],
        steps: const [],
        authorId: 'user_123',
        createdAt: DateTime.now(),
        servings: 4,
        sourceType: 'manual',
        originalLanguage: 'en',
        inspiredByRecipeId: 'original_recipe_id',
        inspiredByVariationRequest: 'Turn it into a vegan lentil curry',
      );

      await controller.adapt(inspiredRecipe, 'make it spicier');

      final state = container.read(recipeAdaptationProvider('test_recipe'));
      expect(state.isAdapting, isFalse);
      expect(state.error, 'variation_ception_blocked');
      expect(state.adaptedRecipe, isNull);
    });
  });
}
