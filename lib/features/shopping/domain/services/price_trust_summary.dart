import '../entities/regional_price_index.dart';
import 'ingredient_cost_resolver.dart';

class PriceTrustSummary {
  const PriceTrustSummary({
    required this.pricedCount,
    required this.missingCount,
    required this.userConfirmedCount,
    required this.indexedCount,
    required this.generatedCount,
    required this.lowestConfidence,
  });

  factory PriceTrustSummary.fromRecipeResolutions({
    required Iterable<IngredientCostResolution> resolutions,
    required int missingCount,
  }) {
    var userConfirmedCount = 0;
    var indexedCount = 0;
    var generatedCount = 0;
    double? lowestConfidence;

    for (final resolution in resolutions) {
      switch (resolution.source) {
        case IngredientCostSource.pantryLastPurchase:
        case IngredientCostSource.manualShopping:
          userConfirmedCount++;
        case IngredientCostSource.localIndex:
        case IngredientCostSource.regionalIndex:
        case IngredientCostSource.proxyCommodityIndex:
          indexedCount++;
        case IngredientCostSource.generatedNational:
          generatedCount++;
      }
      lowestConfidence = _lowerConfidence(
        lowestConfidence,
        resolution.confidence,
      );
    }

    return PriceTrustSummary(
      pricedCount: userConfirmedCount + indexedCount + generatedCount,
      missingCount: missingCount < 0 ? 0 : missingCount,
      userConfirmedCount: userConfirmedCount,
      indexedCount: indexedCount,
      generatedCount: generatedCount,
      lowestConfidence: lowestConfidence ?? 0,
    );
  }

  factory PriceTrustSummary.fromShoppingTrip(
    ShoppingTripPriceEstimate estimate,
  ) {
    return PriceTrustSummary(
      pricedCount: estimate.estimatedItemCount,
      missingCount: estimate.missingItemCount < 0
          ? 0
          : estimate.missingItemCount,
      userConfirmedCount: estimate.manualItemCount,
      indexedCount: estimate.indexedItemCount,
      generatedCount: estimate.generatedItemCount,
      lowestConfidence: _lowestShoppingConfidence(estimate.items),
    );
  }

  final int pricedCount;
  final int missingCount;
  final int userConfirmedCount;
  final int indexedCount;
  final int generatedCount;
  final double lowestConfidence;

  bool get hasGeneratedPrices => generatedCount > 0;

  bool get hasMissingPrices => missingCount > 0;

  int get confidencePercent => (lowestConfidence * 100).round().clamp(0, 100);

  static double? _lowerConfidence(double? current, double next) {
    final safeNext = next.clamp(0, 1).toDouble();
    if (current == null || safeNext < current) return safeNext;
    return current;
  }

  static double _lowestShoppingConfidence(
    Iterable<ShoppingItemPriceEstimate> items,
  ) {
    double? lowest;
    for (final item in items) {
      final confidence = _shoppingConfidence(item);
      lowest = _lowerConfidence(lowest, confidence);
    }
    return lowest ?? 0;
  }

  static double _shoppingConfidence(ShoppingItemPriceEstimate item) {
    if (item.confidence > 0) return item.confidence.clamp(0, 1).toDouble();
    if (item.source == 'manual') return 1;
    if (item.fromGeneratedNational) return 0.45;
    final index = item.index;
    if (index == null) return 0;
    final normalized = index.confidence.toLowerCase().trim();
    if (normalized == 'high') return 0.85;
    if (normalized == 'medium') return 0.65;
    if (index.sampleCount >= 8) return 0.75;
    if (index.sampleCount >= 3) return 0.55;
    return 0.35;
  }
}
