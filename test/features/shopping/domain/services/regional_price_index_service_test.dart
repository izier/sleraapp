import 'package:slera/features/shopping/domain/entities/generated_ingredient_price_estimate.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/services/generated_ingredient_price_cache_service.dart';
import 'package:slera/features/shopping/domain/services/ingredient_cost_resolver.dart';
import 'package:slera/features/shopping/domain/services/regional_price_index_service.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RegionalPriceIndexService', () {
    test('builds store-aware candidate document ids in fallback order', () {
      final ids = RegionalPriceIndexService.candidateDocIds(
        ingredientId: 'Chicken Breast',
        region: 'Indonesia',
        city: 'Jakarta Selatan',
        venueId: 'Super Indo Duren Tiga',
        storeType: 'Supermarket',
        includeCanonicalIntelligence: false,
      );

      expect(ids, [
        'indonesia_jakarta_selatan_super_indo_duren_tiga_chicken_breast',
        'indonesia_jakarta_selatan_supermarket_chicken_breast',
        'indonesia_jakarta_selatan_chicken_breast',
        'indonesia_chicken_breast',
        'chicken_breast_indonesia_jakarta_selatan_supermarket',
        'chicken_breast_indonesia_jakarta_selatan',
        'chicken_breast_indonesia_supermarket',
        'chicken_breast_indonesia',
      ]);
    });

    test('appends grounded canonical food intelligence candidate document ids', () {
      final ids = RegionalPriceIndexService.candidateDocIds(
        ingredientId: 'shallot',
        region: 'Indonesia',
        city: 'Jakarta',
      );

      expect(ids, contains('id_dki_jakarta_jakarta_shallot'));
      expect(ids, contains('id_dki_jakarta_shallot'));
    });

    test('maps preferred store text to canonical store types', () {
      expect(
        RegionalPriceIndexService.storeTypeFromPreference('Pasar Minggu'),
        'traditional_market',
      );
      expect(
        RegionalPriceIndexService.storeTypeFromPreference('Hypermart'),
        'supermarket',
      );
      expect(
        RegionalPriceIndexService.storeTypeFromPreference('fish shop'),
        'specialty',
      );
      expect(
        RegionalPriceIndexService.storeTypeFromPreference('bulk warehouse'),
        'wholesale',
      );
    });

    test(
      'converts item quantity into the index unit before estimating cost',
      () {
        const index = RegionalPriceIndex(
          id: 'chicken_indonesia_jakarta_supermarket',
          ingredientId: 'chicken',
          ingredient: 'Chicken',
          region: 'Indonesia',
          city: 'Jakarta',
          storeType: 'supermarket',
          averagePrice: 40000,
          minPrice: 35000,
          maxPrice: 45000,
          unit: 'kg',
          currency: 'IDR',
          sampleCount: 5,
          confidence: 'medium',
        );

        final estimate = RegionalPriceIndexService.estimateFromIndex(
          itemId: '1',
          itemName: 'chicken',
          quantityLabel: '500 g',
          index: index,
        );

        expect(estimate?.estimatedPrice, 20000);
        expect(estimate?.minPrice, 17500);
        expect(estimate?.maxPrice, 22500);
        expect(estimate?.fromRegionalIndex, isTrue);
        expect(estimate?.source, 'local_index');
      },
    );

    test(
      'converts typed quantity into the index unit before estimating cost',
      () {
        const index = RegionalPriceIndex(
          id: 'soy_sauce_indonesia',
          ingredientId: 'soy_sauce',
          ingredient: 'Soy sauce',
          region: 'Indonesia',
          averagePrice: 24000,
          minPrice: 20000,
          maxPrice: 28000,
          unit: 'l',
          currency: 'IDR',
          sampleCount: 4,
        );

        final estimate = RegionalPriceIndexService.estimateFromQuantity(
          itemId: 'soy',
          itemName: 'soy sauce',
          quantity: 250,
          unit: 'ml',
          index: index,
        );

        expect(estimate?.estimatedPrice, 6000);
        expect(estimate?.minPrice, 5000);
        expect(estimate?.maxPrice, 7000);
        expect(estimate?.source, 'regional_index');
      },
    );

    test('reads community provenance from regional index documents', () {
      final index = RegionalPriceIndex.fromMap('rice_indonesia', {
        'ingredientId': 'rice',
        'ingredient': 'Rice',
        'region': 'Indonesia',
        'averagePrice': 15000,
        'minPrice': 14000,
        'maxPrice': 17000,
        'unit': 'kg',
        'currency': 'IDR',
        'sampleCount': 3,
        'confidence': 'medium',
        'provenanceSource': 'community_price_contribution',
        'provenanceKind': 'user_confirmed',
        'trustLevel': 'growing',
        'generated': false,
      });

      expect(index.fromCommunityContribution, isTrue);
      expect(index.trustLevel, 'growing');
      expect(index.generated, isFalse);
    });

    test('does not resolve generated index docs as community prices', () {
      const index = RegionalPriceIndex(
        id: 'rice_indonesia_generated',
        ingredientId: 'rice',
        ingredient: 'Rice',
        region: 'Indonesia',
        averagePrice: 15000,
        minPrice: 14000,
        maxPrice: 17000,
        unit: 'kg',
        currency: 'IDR',
        sampleCount: 3,
        generated: true,
      );

      final resolution = IngredientCostResolver.fromRegionalIndex(
        itemId: 'rice',
        itemName: 'Rice',
        quantity: 1,
        unit: 'kg',
        index: index,
      );

      expect(resolution, isNull);
    });

    test(
      'returns null instead of crashing when generated docs leak into index estimation',
      () {
        const index = RegionalPriceIndex(
          id: 'rice_indonesia_generated',
          ingredientId: 'rice',
          ingredient: 'Rice',
          region: 'Indonesia',
          averagePrice: 15000,
          minPrice: 14000,
          maxPrice: 17000,
          unit: 'kg',
          currency: 'IDR',
          sampleCount: 3,
          generated: true,
        );

        final estimate = RegionalPriceIndexService.estimateFromQuantity(
          itemId: 'rice',
          itemName: 'Rice',
          quantity: 1,
          unit: 'kg',
          index: index,
        );

        expect(estimate, isNull);
      },
    );

    test('builds stable generated national cache ids', () {
      final id = GeneratedIngredientPriceCacheService.estimateId(
        ingredientId: 'Soy Sauce',
        ingredient: 'Soy Sauce',
        region: 'Indonesia',
        currency: 'IDR',
        quantity: 250,
        unit: 'ml',
      );

      expect(id, 'soy_sauce_indonesia_idr_250_ml');
    });

    test(
      'resolves generated national cache estimates by requested quantity',
      () {
        final now = DateTime(2026, 6, 1);
        final cache = GeneratedIngredientPriceEstimate(
          id: 'soy_sauce_indonesia_idr_250_ml',
          userId: 'user_1',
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

        final resolution = IngredientCostResolver.fromGeneratedEstimate(
          itemId: 'soy',
          itemName: 'Soy sauce',
          quantity: 1,
          unit: 'l',
          estimate: cache,
        );

        expect(resolution?.estimatedPrice, 32000);
        expect(resolution?.minPrice, 28000);
        expect(resolution?.maxPrice, 36000);
        expect(resolution?.source, IngredientCostSource.generatedNational);
        expect(resolution?.requestedQuantity, 1);
        expect(resolution?.requestedUnit, 'l');
        expect(resolution?.pricedQuantity, 250);
        expect(resolution?.pricedUnit, 'ml');
        expect(resolution?.canonicalQuantity, 1);
        expect(resolution?.canonicalUnit, 'l');
        expect(resolution?.conversionKind, 'same_family');
        expect(resolution?.requiresReview, isFalse);
      },
    );

    test('converts spoon recipe-use prices without package yield guesses', () {
      final now = DateTime(2026, 6, 1);
      final cache = GeneratedIngredientPriceEstimate(
        id: 'lemon_juice_indonesia_idr_1_tbsp',
        userId: 'user_1',
        ingredientId: 'lemon_juice',
        ingredient: 'Lemon juice',
        region: 'Indonesia',
        currency: 'IDR',
        quantity: 1,
        unit: 'tbsp',
        estimatedPrice: 200,
        minPrice: 150,
        maxPrice: 250,
        confidence: 0.58,
        source: 'generated_national',
        generatedAt: now,
        expiresAt: now.add(const Duration(days: 14)),
        model: 'firebase_ai',
        templateVersion: 'recipe-price-estimator',
      );

      final resolution = IngredientCostResolver.fromGeneratedEstimate(
        itemId: 'lemon',
        itemName: 'Lemon juice',
        quantity: 15,
        unit: 'ml',
        estimate: cache,
      );

      expect(resolution?.estimatedPrice, 200);
      expect(resolution?.canonicalQuantity, 15);
      expect(resolution?.canonicalUnit, 'ml');
      expect(resolution?.conversionKind, 'same_family');
      expect(resolution?.confidence, 0.58);
    });

    test(
      'declines unsafe package yield conversions for reviewable fallback',
      () {
        final resolution = IngredientCostResolver.fromPricedQuantity(
          itemId: 'lemon',
          itemName: 'Lemon',
          quantity: 1,
          unit: 'tbsp',
          pricedQuantity: 1,
          pricedUnit: 'pcs',
          estimatedPrice: 3000,
          minPrice: 2500,
          maxPrice: 3500,
          currency: 'IDR',
          source: IngredientCostSource.generatedNational,
          confidence: 0.55,
        );

        expect(resolution, isNull);
      },
    );

    test('marks density-based mass and volume conversions for review', () {
      final resolution = IngredientCostResolver.fromPricedQuantity(
        itemId: 'oil',
        itemName: 'Oil',
        quantity: 100,
        unit: 'g',
        pricedQuantity: 100,
        pricedUnit: 'ml',
        estimatedPrice: 2000,
        minPrice: 1800,
        maxPrice: 2200,
        currency: 'IDR',
        source: IngredientCostSource.regionalIndex,
        confidence: 0.65,
      );

      expect(resolution?.estimatedPrice, 2000);
      expect(resolution?.conversionKind, 'density_heuristic');
      expect(resolution?.confidence, closeTo(0.455, 0.0001));
      expect(resolution?.requiresReview, isTrue);
    });

    test('resolves recipe cost from pantry last purchase quantity', () {
      final line = PantryLine(
        id: 'rice',
        householdId: 'household',
        ingredientId: 'rice',
        displayName: 'Rice',
        quantityValue: 5,
        quantityUnit: 'kg',
        unitFamily: UnitFamily.mass,
        identityConfidence: 1,
        quantityConfidence: 1,
        lastEventAt: DateTime(2026),
        lastUpdatedAt: DateTime(2026),
        lastPurchasePrice: 75000,
        currency: 'IDR',
      );

      final estimate = IngredientCostResolver.fromPantryLine(
        itemId: 'rice',
        itemName: 'rice',
        quantity: 500,
        unit: 'g',
        line: line,
      );

      expect(estimate?.estimatedPrice, 7500);
      expect(estimate?.source, IngredientCostSource.pantryLastPurchase);
    });

    test('detects budget-focused personalization terms', () {
      expect(
        RegionalPriceIndexService.isBudgetFocused(
          primaryGoals: const ['Save money'],
          shoppingHabits: const [],
        ),
        isTrue,
      );
      expect(
        RegionalPriceIndexService.isBudgetFocused(
          primaryGoals: const [],
          shoppingHabits: const ['Belanja hemat'],
        ),
        isTrue,
      );
      expect(
        RegionalPriceIndexService.isBudgetFocused(
          primaryGoals: const ['Try new cuisines'],
          shoppingHabits: const ['Weekly supermarket run'],
        ),
        isFalse,
      );
    });

    test('compareStoreSavings computes correct percentage savings across store formats', () {
      // e.g. Supermarket costs 100,000, Traditional market costs 78,000 -> 22.0% savings
      expect(
        RegionalPriceIndexService.compareStoreSavings(
          referenceCost: 100000,
          comparisonCost: 78000,
        ),
        22.0,
      );

      // Same cost -> 0.0% savings
      expect(
        RegionalPriceIndexService.compareStoreSavings(
          referenceCost: 50000,
          comparisonCost: 50000,
        ),
        0.0,
      );

      // Higher cost -> negative savings
      expect(
        RegionalPriceIndexService.compareStoreSavings(
          referenceCost: 50000,
          comparisonCost: 60000,
        ),
        -20.0,
      );

      // 0 reference cost -> 0.0
      expect(
        RegionalPriceIndexService.compareStoreSavings(
          referenceCost: 0,
          comparisonCost: 50000,
        ),
        0.0,
      );
    });
  });
}
