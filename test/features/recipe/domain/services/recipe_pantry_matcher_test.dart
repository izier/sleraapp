import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';

void main() {
  group('RecipePantryMatcher Tests', () {
    const matcher = RecipePantryMatcher();

    PantryLine mockPantryLine({
      required String id,
      required String ingredientId,
      required String displayName,
      double effectiveConfidence = 1.0,
    }) {
      return PantryLine(
        id: id,
        householdId: 'household_1',
        ingredientId: ingredientId,
        displayName: displayName,
        quantityValue: 1.0,
        quantityUnit: 'pcs',
        unitFamily: UnitFamily.count,
        quantityConfidence: effectiveConfidence,
        identityConfidence: 1.0,
        lastEventAt: DateTime.now(),
        lastUpdatedAt: DateTime.now(),
        status: 'in_stock',
      );
    }

    Ingredient mockIngredient({
      required String id,
      required String name,
      String? ingredientId,
    }) {
      return Ingredient(
        id: id,
        name: name,
        displayName: name,
        quantity: 1.0,
        unit: 'pcs',
        ingredientId: ingredientId,
      );
    }

    Recipe mockRecipe(List<Ingredient> ingredients) {
      return Recipe(
        id: 'recipe_1',
        title: 'Mock Recipe',
        description: 'Description',
        ingredients: ingredients,
        steps: const [],
        authorId: 'author_1',
        createdAt: DateTime.now(),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'en',
        tags: const [],
        imageUrls: const [],
        notes: null,
        portionSize: null,
        hardware: const [],
        originRegion: null,
        translations: const {},
      );
    }

    test('matches empty recipe or empty pantry cleanly', () {
      final recipe = mockRecipe([]);
      final pantry = [
        mockPantryLine(id: '1', ingredientId: 'egg', displayName: 'Egg'),
      ];

      expect(matcher.countMissing(recipe, pantry), 0);
      expect(matcher.isReadyToCook(recipe, pantry), true);

      final recipeWithIng = mockRecipe([mockIngredient(id: '1', name: 'Egg')]);
      expect(matcher.countMissing(recipeWithIng, []), 1);
      expect(matcher.isReadyToCook(recipeWithIng, []), false);
    });

    test('matches exactly using Firestore canonical ingredientId', () {
      final recipe = mockRecipe([
        mockIngredient(
          id: '1',
          name: 'Ayam Fillet',
          ingredientId: 'chicken_breast',
        ),
      ]);
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'chicken_breast',
          displayName: 'Chicken Breast',
        ),
      ];

      expect(matcher.countMissing(recipe, pantry), 0);
      expect(matcher.isReadyToCook(recipe, pantry), true);
    });

    test(
      'matches logical multilingual alias translation using local resolutions',
      () {
        // Recipe has "telur", pantry has "egg" -> both resolve to 'chicken_egg' locally
        final recipe = mockRecipe([
          mockIngredient(id: '1', name: 'telur ayam'),
        ]);
        final pantry = [
          mockPantryLine(id: 'p1', ingredientId: 'unknown', displayName: 'egg'),
        ];

        expect(matcher.countMissing(recipe, pantry), 0);
        expect(matcher.isReadyToCook(recipe, pantry), true);
      },
    );

    test('falls back to normalized display name substring check', () {
      final recipe = mockRecipe([mockIngredient(id: '1', name: 'red tomato')]);
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'unknown',
          displayName: 'tomato',
        ),
      ];

      expect(matcher.countMissing(recipe, pantry), 0);
      expect(matcher.isReadyToCook(recipe, pantry), true);
    });

    test('ignores low confidence pantry items', () {
      final recipe = mockRecipe([mockIngredient(id: '1', name: 'egg')]);
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'chicken_egg',
          displayName: 'egg',
          effectiveConfidence: 0.4,
        ),
      ];

      expect(matcher.countMissing(recipe, pantry), 1);
      expect(matcher.isReadyToCook(recipe, pantry), false);
    });

    test('properly identifies mismatching ingredients', () {
      final recipe = mockRecipe([
        mockIngredient(id: '1', name: 'salt'),
        mockIngredient(id: '2', name: 'pepper'),
      ]);
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'chicken_egg',
          displayName: 'egg',
        ),
        mockPantryLine(id: 'p2', ingredientId: 'unknown', displayName: 'salt'),
      ];

      expect(matcher.countMissing(recipe, pantry), 1); // Pepper is missing
      expect(matcher.isReadyToCook(recipe, pantry), false);
    });
  });
}
