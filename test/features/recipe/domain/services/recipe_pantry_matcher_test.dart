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
        // Recipe has "telur ayam", pantry has "egg" -> both resolve to 'chicken_egg' locally
        final recipe = mockRecipe([
          mockIngredient(id: '1', name: 'telur ayam'),
          mockIngredient(id: '2', name: 'chicken'),
          mockIngredient(id: '3', name: 'beef'),
          mockIngredient(id: '4', name: 'yellow onion'),
          mockIngredient(id: '5', name: 'carrot'),
        ]);
        final pantry = [
          mockPantryLine(id: 'p1', ingredientId: 'unknown', displayName: 'egg'),
          mockPantryLine(id: 'p2', ingredientId: 'unknown', displayName: 'ayam potong'),
          mockPantryLine(id: 'p3', ingredientId: 'unknown', displayName: 'daging sapi'),
          mockPantryLine(id: 'p4', ingredientId: 'unknown', displayName: 'bawang bombay'),
          mockPantryLine(id: 'p5', ingredientId: 'unknown', displayName: 'wortel segar'),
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

    test('PantryMatchIndex correctly precomputes indices and matches ingredients in O(1)', () {
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'chicken_breast',
          displayName: 'Chicken Breast',
        ),
        mockPantryLine(
          id: 'p2',
          ingredientId: 'unknown',
          displayName: 'egg',
        ),
        mockPantryLine(
          id: 'p3',
          ingredientId: 'ignored',
          displayName: 'low confidence item',
          effectiveConfidence: 0.2,
        ),
      ];

      final index = PantryMatchIndex.fromPantry(pantry);
      expect(index.isEmpty, false);
      expect(index.canonicalIds.contains('chicken_breast'), true);
      expect(index.localAliasIds.contains('chicken_egg'), true);

      final recipe = mockRecipe([
        mockIngredient(id: '1', name: 'Ayam Fillet', ingredientId: 'chicken_breast'),
        mockIngredient(id: '2', name: 'telur ayam'),
        mockIngredient(id: '3', name: 'garlic'),
      ]);

      expect(matcher.countMissingWithIndex(recipe, index), 1); // only garlic missing
      expect(matcher.calculateMatchPercentageWithIndex(recipe, index), closeTo(66.66, 0.1));
    });

    test('implicitly matches household staples (water, salt, oil) when assumeImplicitStaples is true', () {
      final recipe = mockRecipe([
        mockIngredient(id: '1', name: 'Ayam Fillet', ingredientId: 'chicken_breast'),
        mockIngredient(id: '2', name: 'Air'),
        mockIngredient(id: '3', name: 'Garam'),
        mockIngredient(id: '4', name: 'Minyak Goreng'),
      ]);

      // Pantry only has chicken
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'chicken_breast',
          displayName: 'Chicken Breast',
        ),
      ];

      // With default implicit staples assumption (true)
      expect(matcher.countMissing(recipe, pantry, assumeImplicitStaples: true), 0);
      expect(matcher.isReadyToCook(recipe, pantry, assumeImplicitStaples: true), true);
      expect(matcher.calculateMatchPercentage(recipe, pantry, assumeImplicitStaples: true), 100.0);

      // With strict mode (assumeImplicitStaples: false)
      expect(matcher.countMissing(recipe, pantry, assumeImplicitStaples: false), 3);
      expect(matcher.isReadyToCook(recipe, pantry, assumeImplicitStaples: false), false);
      expect(matcher.calculateMatchPercentage(recipe, pantry, assumeImplicitStaples: false), 25.0);
    });

    test('getMissingIngredients returns specific missing Ingredient objects', () {
      final recipe = mockRecipe([
        mockIngredient(id: '1', name: 'Ayam Fillet', ingredientId: 'chicken_breast'),
        mockIngredient(id: '2', name: 'Wortel'),
      ]);
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'chicken_breast',
          displayName: 'Chicken Breast',
        ),
      ];

      final missing = matcher.getMissingIngredients(recipe, pantry);
      expect(missing.length, 1);
      expect(missing.first.name, 'Wortel');
    });

    test('getRescuedPantryLines identifies decaying or perishable pantry items used in recipe', () {
      final recipe = mockRecipe([
        mockIngredient(id: '1', name: 'Bayam Segar', ingredientId: 'spinach'),
        mockIngredient(id: '2', name: 'Beras', ingredientId: 'rice'),
      ]);
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'spinach',
          displayName: 'Bayam',
          effectiveConfidence: 0.6, // decaying confidence
        ),
        mockPantryLine(
          id: 'p2',
          ingredientId: 'rice',
          displayName: 'Beras',
          effectiveConfidence: 1.0,
        ),
      ];

      final rescued = matcher.getRescuedPantryLines(recipe, pantry);
      expect(rescued.length, 1);
      expect(rescued.first.displayName, 'Bayam');
    });

    test('evaluateRecipeWithIndex matches individual matcher APIs in one pass', () {
      final recipe = mockRecipe([
        mockIngredient(id: '1', name: 'Bayam Segar', ingredientId: 'spinach'),
        mockIngredient(id: '2', name: 'Beras', ingredientId: 'rice'),
        mockIngredient(id: '3', name: 'Wortel', ingredientId: 'carrot'),
      ]);
      final pantry = [
        mockPantryLine(
          id: 'p1',
          ingredientId: 'spinach',
          displayName: 'Bayam',
          effectiveConfidence: 0.6,
        ),
        mockPantryLine(
          id: 'p2',
          ingredientId: 'rice',
          displayName: 'Beras',
          effectiveConfidence: 1.0,
        ),
      ];
      final index = PantryMatchIndex.fromPantry(pantry);

      final evaluation = matcher.evaluateRecipeWithIndex(
        recipe,
        index,
        maxMissingForRescue: 2,
      );

      expect(
        evaluation.missingIngredients.length,
        matcher.countMissingWithIndex(recipe, index),
      );
      expect(
        evaluation.matchPercentage,
        closeTo(matcher.calculateMatchPercentageWithIndex(recipe, index), 0.001),
      );
      expect(
        evaluation.rescuedIngredients.map((l) => l.id).toList(),
        matcher.getRescuedPantryLinesWithIndex(recipe, index).map((l) => l.id).toList(),
      );

      final blockedRescue = matcher.evaluateRecipeWithIndex(
        recipe,
        index,
        maxMissingForRescue: 0,
      );
      expect(blockedRescue.missingIngredients.length, 1);
      expect(blockedRescue.rescuedIngredients, isEmpty);
    });
  });
}
