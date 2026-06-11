import 'package:bumbu/features/recipe/data/services/recipe_cost_sidecar_service.dart';
import 'package:bumbu/features/recipe/domain/entities/ingredient.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';
import 'package:bumbu/features/recipe/presentation/providers/recipe_cost_provider.dart';
import 'package:bumbu/features/shopping/domain/entities/generated_ingredient_price_estimate.dart';
import 'package:bumbu/features/shopping/domain/services/ingredient_cost_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecipeCostSidecarService', () {
    test('builds a deterministic recipe cost sidecar id', () {
      final id = RecipeCostSidecarService.sidecarId(
        recipeId: 'recipe-1',
        region: 'Indonesia',
        currency: 'IDR',
        servings: 4,
        ingredientRevision: 'a' * 64,
      );

      expect(id, 'recipe_1_indonesia_idr_4_${'a' * 64}');
    });

    test('ingredient revision changes when ingredient quantity changes', () {
      final first = RecipeCostSidecarService.ingredientRevisionFor(
        _recipe(quantity: 250),
      );
      final second = RecipeCostSidecarService.ingredientRevisionFor(
        _recipe(quantity: 500),
      );

      expect(first, isNot(second));
      expect(first.length, 64);
      expect(second.length, 64);
    });

    test(
      'recipe cost request key is stable for equivalent recipe revisions',
      () {
        final first = RecipeCostRequest.forRecipe(
          _recipe(quantity: 250),
          region: 'Indonesia',
          currency: 'IDR',
        );
        final second = RecipeCostRequest.forRecipe(
          _recipe(quantity: 250),
          region: 'Indonesia',
          currency: 'IDR',
        );
        final differentQuantity = RecipeCostRequest.forRecipe(
          _recipe(quantity: 500),
          region: 'Indonesia',
          currency: 'IDR',
        );
        final differentRegion = RecipeCostRequest.forRecipe(
          _recipe(quantity: 250),
          region: 'USA',
          currency: 'USD',
        );

        expect(first, second);
        expect(first.hashCode, second.hashCode);
        expect(first, isNot(differentQuantity));
        expect(first, isNot(differentRegion));
      },
    );

    test('builds sidecar snapshots from generated national estimates', () {
      final now = DateTime(2026, 6, 1);
      final recipe = _recipe(quantity: 250);
      final sidecar = RecipeCostSidecarService.buildFromGeneratedEstimates(
        userId: 'user-1',
        recipe: recipe,
        recipeId: 'recipe-1',
        region: 'Indonesia',
        currency: 'IDR',
        estimates: [
          GeneratedIngredientPriceEstimate(
            id: 'soy_sauce_indonesia_idr_250_ml',
            userId: 'user-1',
            ingredientId: 'soy_sauce',
            ingredient: 'Soy sauce',
            region: 'Indonesia',
            currency: 'IDR',
            quantity: 250,
            unit: 'ml',
            estimatedPrice: 8000,
            minPrice: 7000,
            maxPrice: 9000,
            confidence: 0.5,
            source: 'generated_national',
            generatedAt: now,
            expiresAt: now.add(const Duration(days: 14)),
            model: 'firebase_ai',
            templateVersion: 'recipe-price-estimator',
          ),
        ],
        now: now,
      );

      expect(sidecar, isNotNull);
      expect(sidecar!.recipeId, 'recipe-1');
      expect(sidecar.totalCost, 8000);
      expect(sidecar.pricePerServing, 2000);
      expect(sidecar.priceCount, 1);
      expect(sidecar.sources, ['generated_national']);
      expect(
        sidecar.resolutionsByIngredientRowId['ing-1']?.source,
        IngredientCostSource.generatedNational,
      );
    });

    test('resolves sidecar costs by ingredient id after row id changes', () {
      final now = DateTime(2026, 6, 1);
      final sidecar = RecipeCostSidecarService.buildFromGeneratedEstimates(
        userId: 'parser_import',
        recipe: _recipe(quantity: 250),
        recipeId: 'recipe-1',
        region: 'Indonesia',
        currency: 'IDR',
        estimates: [_estimate(now: now)],
        now: now,
      )!;

      final resolution = RecipeCostSidecarService.resolutionForIngredient(
        ingredient: const Ingredient(
          id: 'user-added-row',
          name: 'Soy sauce',
          displayName: '500 ml Soy sauce',
          quantity: 500,
          unit: 'ml',
          ingredientId: 'soy_sauce',
        ),
        sidecar: sidecar,
      );

      expect(resolution?.itemId, 'user-added-row');
      expect(resolution?.estimatedPrice, 16000);
      expect(resolution?.currency, 'IDR');
      expect(resolution?.source, IngredientCostSource.generatedNational);
    });

    test('resolves sidecar costs by normalized ingredient name', () {
      final now = DateTime(2026, 6, 1);
      final sidecar = RecipeCostSidecarService.buildFromGeneratedEstimates(
        userId: 'parser_import',
        recipe: _recipe(quantity: 250),
        recipeId: 'recipe-1',
        region: 'Indonesia',
        currency: 'IDR',
        estimates: [_estimate(now: now)],
        now: now,
      )!;

      final resolution = RecipeCostSidecarService.resolutionForIngredient(
        ingredient: const Ingredient(
          id: 'new-row',
          name: 'soy sauce premium',
          displayName: '250 ml soy sauce premium',
          quantity: 250,
          unit: 'ml',
        ),
        sidecar: sidecar,
      );

      expect(resolution?.itemId, 'new-row');
      expect(resolution?.estimatedPrice, 8000);
    });
  });
}

GeneratedIngredientPriceEstimate _estimate({required DateTime now}) {
  return GeneratedIngredientPriceEstimate(
    id: 'soy_sauce_indonesia_idr_250_ml',
    userId: 'user-1',
    ingredientId: 'soy_sauce',
    ingredient: 'Soy sauce',
    region: 'Indonesia',
    currency: 'IDR',
    quantity: 250,
    unit: 'ml',
    estimatedPrice: 8000,
    minPrice: 7000,
    maxPrice: 9000,
    confidence: 0.5,
    source: 'generated_national',
    generatedAt: now,
    expiresAt: now.add(const Duration(days: 14)),
    model: 'firebase_ai',
    templateVersion: 'recipe-price-estimator',
  );
}

Recipe _recipe({required double quantity}) {
  return Recipe(
    id: 'recipe-1',
    title: 'Soy Sauce Chicken',
    description: '',
    ingredients: [
      Ingredient(
        id: 'ing-1',
        name: 'Soy sauce',
        displayName: '$quantity ml Soy sauce',
        quantity: quantity,
        unit: 'ml',
        ingredientId: 'soy_sauce',
      ),
    ],
    steps: const [],
    authorId: 'external_source',
    createdAt: DateTime(2026, 6, 1),
    servings: 4,
    sourceType: 'imported',
    originalLanguage: 'en',
  );
}
