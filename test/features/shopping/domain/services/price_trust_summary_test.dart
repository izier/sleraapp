import 'package:bumbu/features/shopping/domain/entities/regional_price_index.dart';
import 'package:bumbu/features/shopping/domain/services/ingredient_cost_resolver.dart';
import 'package:bumbu/features/shopping/domain/services/price_trust_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PriceTrustSummary', () {
    test('summarizes recipe resolution sources and confidence floor', () {
      final summary = PriceTrustSummary.fromRecipeResolutions(
        missingCount: 1,
        resolutions: const [
          IngredientCostResolution(
            itemId: 'rice',
            itemName: 'Rice',
            estimatedPrice: 12000,
            minPrice: 12000,
            maxPrice: 12000,
            currency: 'IDR',
            source: IngredientCostSource.manualShopping,
            confidence: 1,
          ),
          IngredientCostResolution(
            itemId: 'chili',
            itemName: 'Chili',
            estimatedPrice: 3000,
            minPrice: 2500,
            maxPrice: 3500,
            currency: 'IDR',
            source: IngredientCostSource.localIndex,
            confidence: 0.65,
          ),
          IngredientCostResolution(
            itemId: 'spice',
            itemName: 'Spice',
            estimatedPrice: 2000,
            minPrice: 1500,
            maxPrice: 2500,
            currency: 'IDR',
            source: IngredientCostSource.generatedNational,
            confidence: 0.42,
          ),
        ],
      );

      expect(summary.pricedCount, 3);
      expect(summary.missingCount, 1);
      expect(summary.userConfirmedCount, 1);
      expect(summary.indexedCount, 1);
      expect(summary.generatedCount, 1);
      expect(summary.confidencePercent, 42);
      expect(summary.hasGeneratedPrices, isTrue);
      expect(summary.hasMissingPrices, isTrue);
    });

    test('summarizes shopping estimate source mix', () {
      final summary = PriceTrustSummary.fromShoppingTrip(
        const ShoppingTripPriceEstimate(
          missingItemCount: 2,
          items: [
            ShoppingItemPriceEstimate(
              itemId: 'manual',
              itemName: 'Manual',
              estimatedPrice: 1000,
              minPrice: 1000,
              maxPrice: 1000,
              currency: 'IDR',
              source: 'manual',
            ),
            ShoppingItemPriceEstimate(
              itemId: 'index',
              itemName: 'Index',
              estimatedPrice: 2000,
              minPrice: 1800,
              maxPrice: 2400,
              currency: 'IDR',
              source: 'local_index',
              index: RegionalPriceIndex(
                id: 'idx',
                ingredientId: 'index',
                ingredient: 'Index',
                region: 'Indonesia',
                averagePrice: 2000,
                minPrice: 1800,
                maxPrice: 2400,
                unit: 'pcs',
                currency: 'IDR',
                sampleCount: 2,
                confidence: 'low',
              ),
            ),
            ShoppingItemPriceEstimate(
              itemId: 'ai',
              itemName: 'AI',
              estimatedPrice: 3000,
              minPrice: 2500,
              maxPrice: 3600,
              currency: 'IDR',
              source: 'generated_national',
            ),
          ],
          region: 'Indonesia',
        ),
      );

      expect(summary.pricedCount, 3);
      expect(summary.missingCount, 2);
      expect(summary.userConfirmedCount, 1);
      expect(summary.indexedCount, 1);
      expect(summary.generatedCount, 1);
      expect(summary.confidencePercent, 35);
    });
  });
}
