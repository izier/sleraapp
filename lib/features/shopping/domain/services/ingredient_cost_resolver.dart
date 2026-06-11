import '../../../pantry/domain/entities/pantry_line.dart';
import '../entities/generated_ingredient_price_estimate.dart';
import '../entities/regional_price_index.dart';

import '../../../../shared/utils/unit_converter.dart';

enum IngredientCostSource {
  pantryLastPurchase,
  manualShopping,
  localIndex,
  regionalIndex,
  generatedNational,
}

class IngredientCostResolution {
  const IngredientCostResolution({
    required this.itemId,
    required this.itemName,
    required this.estimatedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.currency,
    required this.source,
    this.confidence = 0,
    this.sourceId,
    this.pricedAt,
    this.expiresAt,
    this.index,
  });

  final String itemId;
  final String itemName;
  final double estimatedPrice;
  final double minPrice;
  final double maxPrice;
  final String currency;
  final IngredientCostSource source;
  final double confidence;
  final String? sourceId;
  final DateTime? pricedAt;
  final DateTime? expiresAt;
  final RegionalPriceIndex? index;

  ShoppingItemPriceEstimate toShoppingEstimate() {
    return ShoppingItemPriceEstimate(
      itemId: itemId,
      itemName: itemName,
      estimatedPrice: estimatedPrice,
      minPrice: minPrice,
      maxPrice: maxPrice,
      currency: currency,
      source: _sourceName(source),
      index: index,
    );
  }

  String _sourceName(IngredientCostSource source) {
    return switch (source) {
      IngredientCostSource.pantryLastPurchase => 'pantry_last_purchase',
      IngredientCostSource.manualShopping => 'manual',
      IngredientCostSource.localIndex => 'local_index',
      IngredientCostSource.regionalIndex => 'regional_index',
      IngredientCostSource.generatedNational => 'generated_national',
    };
  }
}

class IngredientCostResolver {
  const IngredientCostResolver._();

  static IngredientCostResolution manual({
    required String itemId,
    required String itemName,
    required double price,
    required String currency,
  }) {
    final resolvedPrice = price < 0 ? 0.0 : price;
    return IngredientCostResolution(
      itemId: itemId,
      itemName: itemName,
      estimatedPrice: resolvedPrice,
      minPrice: resolvedPrice,
      maxPrice: resolvedPrice,
      currency: currency.isEmpty ? 'IDR' : currency,
      source: IngredientCostSource.manualShopping,
      confidence: 1,
    );
  }

  static IngredientCostResolution? fromPantryLine({
    required String itemId,
    required String itemName,
    required double quantity,
    required String unit,
    required PantryLine line,
  }) {
    final price = line.lastPurchasePrice;
    if (price == null || price <= 0 || line.quantityValue <= 0) return null;

    return fromPricedQuantity(
      itemId: itemId,
      itemName: itemName,
      quantity: quantity,
      unit: unit,
      pricedQuantity: line.quantityValue,
      pricedUnit: line.quantityUnit,
      estimatedPrice: price,
      minPrice: price,
      maxPrice: price,
      currency: line.currency,
      source: IngredientCostSource.pantryLastPurchase,
      confidence: 0.9,
      sourceId: line.id,
      pricedAt: line.lastEventAt,
    );
  }

  static IngredientCostResolution? fromRegionalIndex({
    required String itemId,
    required String itemName,
    required double quantity,
    required String unit,
    required RegionalPriceIndex index,
  }) {
    if (index.generated) return null;

    final source = _indexSource(index);
    return fromPricedQuantity(
      itemId: itemId,
      itemName: itemName,
      quantity: quantity,
      unit: unit,
      pricedQuantity: 1,
      pricedUnit: index.unit,
      estimatedPrice: index.averagePrice,
      minPrice: index.minPrice,
      maxPrice: index.maxPrice,
      currency: index.currency,
      source: source,
      confidence: _confidenceFromIndex(index),
      sourceId: index.id,
      pricedAt: index.updatedAt,
      index: index,
    );
  }

  static IngredientCostResolution? fromGeneratedEstimate({
    required String itemId,
    required String itemName,
    required double quantity,
    required String unit,
    required GeneratedIngredientPriceEstimate estimate,
  }) {
    return fromPricedQuantity(
      itemId: itemId,
      itemName: itemName,
      quantity: quantity,
      unit: unit,
      pricedQuantity: estimate.quantity <= 0 ? 1 : estimate.quantity,
      pricedUnit: estimate.unit.isNotEmpty ? estimate.unit : 'pcs',
      estimatedPrice: estimate.estimatedPrice,
      minPrice: estimate.minPrice,
      maxPrice: estimate.maxPrice,
      currency: estimate.currency,
      source: IngredientCostSource.generatedNational,
      confidence: estimate.confidence,
      sourceId: estimate.id,
      pricedAt: estimate.generatedAt,
      expiresAt: estimate.expiresAt,
    );
  }

  static IngredientCostResolution? fromPricedQuantity({
    required String itemId,
    required String itemName,
    required double quantity,
    required String unit,
    required double pricedQuantity,
    required String pricedUnit,
    required double estimatedPrice,
    required double minPrice,
    required double maxPrice,
    required String currency,
    required IngredientCostSource source,
    double confidence = 0,
    String? sourceId,
    DateTime? pricedAt,
    DateTime? expiresAt,
    RegionalPriceIndex? index,
  }) {
    if (estimatedPrice <= 0 || pricedQuantity <= 0) return null;

    final safeQuantity = quantity > 0 ? quantity : 1.0;
    final safeUnit = unit.trim().isEmpty ? pricedUnit : unit;
    final safePricedUnit = pricedUnit.trim().isEmpty ? safeUnit : pricedUnit;
    final convertedQuantity =
        UnitConverter.convert(safeQuantity, safeUnit, safePricedUnit) ??
        safeQuantity;
    final scale = convertedQuantity / pricedQuantity;

    return IngredientCostResolution(
      itemId: itemId,
      itemName: itemName,
      estimatedPrice: _scale(estimatedPrice, scale),
      minPrice: _scale(minPrice <= 0 ? estimatedPrice : minPrice, scale),
      maxPrice: _scale(maxPrice <= 0 ? estimatedPrice : maxPrice, scale),
      currency: currency.isEmpty ? 'IDR' : currency,
      source: source,
      confidence: confidence.clamp(0, 1),
      sourceId: sourceId,
      pricedAt: pricedAt,
      expiresAt: expiresAt,
      index: index,
    );
  }

  static double _scale(double price, double scale) {
    if (price <= 0 || scale <= 0) return 0;
    return price * scale;
  }

  static IngredientCostSource _indexSource(RegionalPriceIndex index) {
    final hasLocalScope =
        (index.city?.trim().isNotEmpty ?? false) ||
        index.storeType.trim().isNotEmpty && index.storeType != 'unknown';
    return hasLocalScope
        ? IngredientCostSource.localIndex
        : IngredientCostSource.regionalIndex;
  }

  static double _confidenceFromIndex(RegionalPriceIndex index) {
    final normalized = index.confidence.toLowerCase().trim();
    if (normalized == 'high') return 0.85;
    if (normalized == 'medium') return 0.65;
    if (index.sampleCount >= 8) return 0.75;
    if (index.sampleCount >= 3) return 0.55;
    return 0.35;
  }
}
