import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/data/services/legacy_recipe_variation_id.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LegacyRecipeVariationId', () {
    test('parses legacy embedded variation ids with the last marker', () {
      final parsed = LegacyRecipeVariationId.parse('parent_var_halal');

      expect(parsed?.parentId, 'parent');
      expect(parsed?.key, 'halal');
      expect(parsed?.recipeId, 'parent_var_halal');

      final nestedParent = LegacyRecipeVariationId.parse(
        'source_var_parent_var_budget',
      );
      expect(nestedParent?.parentId, 'source_var_parent');
      expect(nestedParent?.key, 'budget');
    });

    test('ignores ids without a usable legacy variation marker', () {
      expect(LegacyRecipeVariationId.parse('recipe-1'), isNull);
      expect(LegacyRecipeVariationId.parse('_var_halal'), isNull);
      expect(LegacyRecipeVariationId.parse('recipe_var_'), isNull);
    });

    test('resolves embedded RecipeModel variations without unsafe casts', () {
      final parent = _recipeModel(
        'parent',
        variations: {
          'halal': _recipeModel('custom-id', title: 'Halal version'),
        },
      );

      final variation = legacyRecipeVariationFromParent(
        parent: parent,
        variationId: const LegacyRecipeVariationId(
          parentId: 'parent',
          key: 'halal',
        ),
      );

      expect(variation?.id, 'parent_var_halal');
      expect(variation?.title, 'Halal version');
    });

    test('resolves embedded domain Recipe variations without throwing', () {
      final parent = _recipeModel(
        'parent',
        variations: {
          'budget': _recipe('domain-variation', title: 'Budget version'),
        },
      );

      final variation = legacyRecipeVariationFromParent(
        parent: parent,
        variationId: const LegacyRecipeVariationId(
          parentId: 'parent',
          key: 'budget',
        ),
      );

      expect(variation?.id, 'parent_var_budget');
      expect(variation?.title, 'Budget version');
    });

    test('returns null when the embedded variation is missing', () {
      final parent = _recipeModel('parent');

      final variation = legacyRecipeVariationFromParent(
        parent: parent,
        variationId: const LegacyRecipeVariationId(
          parentId: 'parent',
          key: 'halal',
        ),
      );

      expect(variation, isNull);
    });
  });
}

Recipe _recipe(String id, {String title = 'Recipe'}) {
  return Recipe(
    id: id,
    title: title,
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

RecipeModel _recipeModel(
  String id, {
  String title = 'Recipe',
  Map<String, Recipe> variations = const {},
}) {
  return RecipeModel(
    id: id,
    title: title,
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'author-1',
    createdAt: DateTime.utc(2026),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
    variations: variations,
  );
}
