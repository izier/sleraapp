import '../../../pantry/domain/entities/pantry_line.dart';
import '../entities/generated_ingredient_price_estimate.dart';
import '../entities/regional_price_index.dart';

import '../../../../shared/utils/culinary_quantity_terms.dart';
import '../../../../shared/utils/unit_converter.dart';

enum IngredientCostSource {
  pantryLastPurchase,
  manualShopping,
  localIndex,
  regionalIndex,
  proxyCommodityIndex,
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
    this.requestedQuantity = 0,
    this.requestedUnit = '',
    this.pricedQuantity = 0,
    this.pricedUnit = '',
    this.canonicalQuantity = 0,
    this.canonicalUnit = '',
    this.conversionKind = 'unknown',
    this.requiresReview = false,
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
  final double requestedQuantity;
  final String requestedUnit;
  final double pricedQuantity;
  final String pricedUnit;
  final double canonicalQuantity;
  final String canonicalUnit;
  final String conversionKind;
  final bool requiresReview;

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
      confidence: confidence,
      requestedQuantity: requestedQuantity,
      requestedUnit: requestedUnit,
      pricedQuantity: pricedQuantity,
      pricedUnit: pricedUnit,
      canonicalQuantity: canonicalQuantity,
      canonicalUnit: canonicalUnit,
      conversionKind: conversionKind,
      requiresReview: requiresReview,
    );
  }

  String _sourceName(IngredientCostSource source) {
    return switch (source) {
      IngredientCostSource.pantryLastPurchase => 'pantry_last_purchase',
      IngredientCostSource.manualShopping => 'manual',
      IngredientCostSource.localIndex => 'local_index',
      IngredientCostSource.regionalIndex => 'regional_index',
      IngredientCostSource.proxyCommodityIndex => 'proxy_commodity_index',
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
      currency: currency.trim().toUpperCase(),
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
    // Do not divide original lastPurchasePrice by a depleted/uncertain remaining quantity,
    // which inflates unit cost dramatically as pantry stock is consumed.
    if (price == null ||
        price <= 0 ||
        line.quantityValue <= 0 ||
        line.status == 'empty' ||
        line.quantityConfidence < 0.7) {
      return null;
    }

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
      referenceGrams: index.referenceGrams?.toDouble(),
    );
  }

  static IngredientCostResolution? fromProxyCommodityIndex({
    required String itemId,
    required String itemName,
    required double quantity,
    required String unit,
    required RegionalPriceIndex parentIndex,
    double priceMultiplier = 1.0,
    double confidenceDiscount = 0.85,
  }) {
    if (parentIndex.generated) return null;

    final baseConfidence =
        _confidenceFromIndex(parentIndex) * confidenceDiscount;
    final adjustedAverage = parentIndex.averagePrice * priceMultiplier;
    final adjustedMin = parentIndex.minPrice * priceMultiplier;
    final adjustedMax = parentIndex.maxPrice * priceMultiplier;

    final resolution = fromPricedQuantity(
      itemId: itemId,
      itemName: itemName,
      quantity: quantity,
      unit: unit,
      pricedQuantity: 1,
      pricedUnit: parentIndex.unit,
      estimatedPrice: adjustedAverage,
      minPrice: adjustedMin,
      maxPrice: adjustedMax,
      currency: parentIndex.currency,
      source: IngredientCostSource.proxyCommodityIndex,
      confidence: double.parse(baseConfidence.toStringAsFixed(2)),
      sourceId: parentIndex.id,
      pricedAt: parentIndex.updatedAt,
      index: parentIndex,
      referenceGrams: parentIndex.referenceGrams?.toDouble(),
    );

    if (resolution == null) return null;

    return IngredientCostResolution(
      itemId: resolution.itemId,
      itemName: resolution.itemName,
      estimatedPrice: resolution.estimatedPrice,
      minPrice: resolution.minPrice,
      maxPrice: resolution.maxPrice,
      currency: resolution.currency,
      source: resolution.source,
      confidence: resolution.confidence,
      sourceId: resolution.sourceId,
      pricedAt: resolution.pricedAt,
      expiresAt: resolution.expiresAt,
      index: resolution.index,
      requestedQuantity: resolution.requestedQuantity,
      requestedUnit: resolution.requestedUnit,
      pricedQuantity: resolution.pricedQuantity,
      pricedUnit: resolution.pricedUnit,
      canonicalQuantity: resolution.canonicalQuantity,
      canonicalUnit: resolution.canonicalUnit,
      conversionKind: resolution.conversionKind,
      requiresReview: true,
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
    double? referenceGrams,
  }) {
    if (estimatedPrice <= 0 || pricedQuantity <= 0) return null;

    final safeQuantity = quantity > 0 ? quantity : 1.0;
    final safeUnit = unit.trim().isEmpty ? pricedUnit : unit;
    final safePricedUnit = pricedUnit.trim().isEmpty ? safeUnit : pricedUnit;
    final conversion = _conversionForPricing(
      requestedQuantity: safeQuantity,
      requestedUnit: safeUnit,
      pricedQuantity: pricedQuantity,
      pricedUnit: safePricedUnit,
      confidence: confidence,
      referenceGrams: referenceGrams,
    );
    if (conversion == null) return null;

    return IngredientCostResolution(
      itemId: itemId,
      itemName: itemName,
      estimatedPrice: _scale(estimatedPrice, conversion.scale),
      minPrice: _scale(
        minPrice <= 0 ? estimatedPrice : minPrice,
        conversion.scale,
      ),
      maxPrice: _scale(
        maxPrice <= 0 ? estimatedPrice : maxPrice,
        conversion.scale,
      ),
      currency: currency.trim().toUpperCase(),
      source: source,
      confidence: conversion.confidence,
      sourceId: sourceId,
      pricedAt: pricedAt,
      expiresAt: expiresAt,
      index: index,
      requestedQuantity: safeQuantity,
      requestedUnit: safeUnit,
      pricedQuantity: pricedQuantity,
      pricedUnit: safePricedUnit,
      canonicalQuantity: conversion.canonicalQuantity,
      canonicalUnit: conversion.canonicalUnit,
      conversionKind: conversion.kind,
      requiresReview: conversion.requiresReview,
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

  static _IngredientPricingConversion? _conversionForPricing({
    required double requestedQuantity,
    required String requestedUnit,
    required double pricedQuantity,
    required String pricedUnit,
    required double confidence,
    double? referenceGrams,
  }) {
    final requested = requestedUnit.toLowerCase().trim();
    final priced = pricedUnit.toLowerCase().trim();
    final requestedFamily = UnitConverter.unitFamily(requested);
    final pricedFamily = UnitConverter.unitFamily(priced);

    if (requested == priced || requested.isEmpty || priced.isEmpty) {
      return _IngredientPricingConversion(
        scale: requestedQuantity / pricedQuantity,
        canonicalQuantity: requestedQuantity,
        canonicalUnit: requestedUnit,
        kind: requested == priced ? 'direct' : 'unit_unspecified',
        confidence: confidence.clamp(0, 1).toDouble(),
      );
    }

    if (CulinaryQuantityTerms.isAsNeededUnit(requested) ||
        requested == 'secukupnya' ||
        requested == 'to taste' ||
        requested == 'as needed') {
      final nominalScale = priced == 'kg' ? 0.01 : 0.05;
      return _IngredientPricingConversion(
        scale: nominalScale,
        canonicalQuantity: 1,
        canonicalUnit: 'pinch',
        kind: 'as_needed_nominal',
        confidence: (confidence * 0.70).clamp(0, 1).toDouble(),
        requiresReview: false,
      );
    }

    if (requestedFamily == null || pricedFamily == null) return null;

    // Cross-family count <-> mass conversion using referenceGrams (or culinary produce defaults)
    final effectiveReferenceGrams =
        referenceGrams ?? _fallbackReferenceGrams(requested, priced);
    if (effectiveReferenceGrams != null && effectiveReferenceGrams > 0) {
      if (requestedFamily == 'count' && pricedFamily == 'mass') {
        final totalGrams = requestedQuantity * effectiveReferenceGrams;
        final convertedToPriced = UnitConverter.convert(
          totalGrams,
          'g',
          priced,
        );
        if (convertedToPriced != null && convertedToPriced > 0) {
          final normalized = UnitConverter.normalize(
            requestedQuantity,
            requestedUnit,
          );
          final adjustedConfidence = (confidence * 0.85).clamp(0, 1).toDouble();
          return _IngredientPricingConversion(
            scale: convertedToPriced / pricedQuantity,
            canonicalQuantity: normalized.quantity,
            canonicalUnit: normalized.unit,
            kind: 'reference_grams_scaling',
            confidence: adjustedConfidence,
            requiresReview: adjustedConfidence < 0.6,
          );
        }
      } else if (requestedFamily == 'mass' && pricedFamily == 'count') {
        final requestedGrams = UnitConverter.convert(
          requestedQuantity,
          requested,
          'g',
        );
        if (requestedGrams != null && requestedGrams > 0) {
          final countUnits = requestedGrams / effectiveReferenceGrams;
          final normalized = UnitConverter.normalize(
            requestedQuantity,
            requestedUnit,
          );
          final adjustedConfidence = (confidence * 0.85).clamp(0, 1).toDouble();
          return _IngredientPricingConversion(
            scale: countUnits / pricedQuantity,
            canonicalQuantity: normalized.quantity,
            canonicalUnit: normalized.unit,
            kind: 'reference_grams_scaling',
            confidence: adjustedConfidence,
            requiresReview: adjustedConfidence < 0.6,
          );
        }
      }
    }

    // Cross-family mass <-> volume conversion (culinary density ~1.0 g/ml)
    if ((requestedFamily == 'mass' && pricedFamily == 'volume') ||
        (requestedFamily == 'volume' && pricedFamily == 'mass')) {
      final double? convertedGramsOrMl = requestedFamily == 'volume'
          ? UnitConverter.convert(requestedQuantity, requestedUnit, 'ml')
          : UnitConverter.convert(requestedQuantity, requestedUnit, 'g');
      if (convertedGramsOrMl != null && convertedGramsOrMl > 0) {
        final double? convertedToPriced = pricedFamily == 'mass'
            ? UnitConverter.convert(convertedGramsOrMl, 'g', pricedUnit)
            : UnitConverter.convert(convertedGramsOrMl, 'ml', pricedUnit);
        if (convertedToPriced != null && convertedToPriced > 0) {
          final normalized = UnitConverter.normalize(
            requestedQuantity,
            requestedUnit,
          );
          final adjustedConfidence = (confidence * 0.7).clamp(0, 1).toDouble();
          return _IngredientPricingConversion(
            scale: convertedToPriced / pricedQuantity,
            canonicalQuantity: normalized.quantity,
            canonicalUnit: normalized.unit,
            kind: 'density_heuristic',
            confidence: adjustedConfidence,
            requiresReview: adjustedConfidence < 0.6,
          );
        }
      }
    }

    // Volume <-> Pack / Bungkus conversion (e.g. 1.5 tbsp butter against 200g pack)
    if (requestedFamily == 'volume' &&
        (priced == 'pack' || priced == 'bungkus' || priced == 'kotak')) {
      final ml = UnitConverter.convert(requestedQuantity, requestedUnit, 'ml');
      if (ml != null && ml > 0) {
        const standardPackMl = 200.0;
        final scale = (ml / standardPackMl) / pricedQuantity;
        final normalized = UnitConverter.normalize(
          requestedQuantity,
          requestedUnit,
        );
        return _IngredientPricingConversion(
          scale: scale,
          canonicalQuantity: normalized.quantity,
          canonicalUnit: normalized.unit,
          kind: 'pack_volume_heuristic',
          confidence: (confidence * 0.75).clamp(0, 1).toDouble(),
          requiresReview: true,
        );
      }
    }

    if (requestedFamily == 'count' || pricedFamily == 'count') {
      if (!_canScaleCountUnits(requested, priced)) return null;
    }

    final convertedQuantity = UnitConverter.convert(
      requestedQuantity,
      requestedUnit,
      pricedUnit,
    );
    if (convertedQuantity == null || convertedQuantity <= 0) return null;

    final normalized = UnitConverter.normalize(
      requestedQuantity,
      requestedUnit,
    );
    if (requestedFamily == pricedFamily) {
      return _IngredientPricingConversion(
        scale: convertedQuantity / pricedQuantity,
        canonicalQuantity: normalized.quantity,
        canonicalUnit: normalized.unit,
        kind: 'same_family',
        confidence: confidence.clamp(0, 1).toDouble(),
      );
    }

    return null;
  }

  static double? _fallbackReferenceGrams(String requested, String priced) {
    switch (requested) {
      case 'pcs':
      case 'piece':
      case 'pieces':
      case 'buah':
      case 'butir':
      case 'item':
      case 'items':
        return 120.0;
      case 'clove':
      case 'cloves':
      case 'siung':
        return 5.0;
      case 'plate':
      case 'plates':
      case 'piring':
      case 'bowl':
      case 'bowls':
      case 'mangkok':
      case 'mangkuk':
        return 150.0;
      case 'bulb':
      case 'bonggol':
      case 'head':
        return 40.0;
      case 'leaf':
      case 'leaves':
      case 'lembar':
        return 2.0;
      case 'stalk':
      case 'stalks':
      case 'batang':
        return 20.0;
      case 'ruas':
        return 15.0;
      case 'sprig':
      case 'sprigs':
      case 'tangkai':
        return 5.0;
      case 'slice':
      case 'potong':
        return 50.0;
      case 'papan':
        return 200.0;
      case 'ikat':
      case 'bunch':
      case 'cluster':
      case 'dompolan':
        return 150.0;
      case 'ekor':
        return 250.0;
      case 'tongkol':
      case 'ear':
        return 200.0;
      case 'sisir':
      case 'comb':
        return 1000.0;
      case 'pack':
      case 'bungkus':
      case 'pouch':
      case 'sachet':
      case 'can':
      case 'kaleng':
      case 'bottle':
      case 'botol':
      case 'jar':
      case 'toples':
      case 'box':
      case 'kotak':
        return 250.0;
      default:
        return null;
    }
  }

  static bool _canScaleCountUnits(String requested, String priced) {
    if (requested == priced) return true;
    const eachUnits = {
      'pcs',
      'piece',
      'pieces',
      'buah',
      'butir',
      'item',
      'items',
      'siung',
      'clove',
      'stalk',
      'batang',
      'lembar',
      'leaf',
      'leaves',
      'cluster',
      'dompolan',
      'ruas',
      'tangkai',
      'sprig',
      'sprigs',
      'papan',
      'sisir',
      'comb',
      'tongkol',
      'ear',
      'bulb',
      'bonggol',
      'head',
      'slice',
      'potong',
      'ekor',
      'whole',
      'pack',
      'bungkus',
      'ikat',
      'bunch',
    };
    const dozenUnits = {'dozen', 'lusin'};
    const trayUnits = {'tray', 'rak'};

    final isEachR = eachUnits.contains(requested);
    final isEachP = eachUnits.contains(priced);
    final isDozenR = dozenUnits.contains(requested);
    final isDozenP = dozenUnits.contains(priced);
    final isTrayR = trayUnits.contains(requested);
    final isTrayP = trayUnits.contains(priced);

    return (isEachR && isEachP) ||
        (isEachR && isDozenP) ||
        (isDozenR && isEachP) ||
        (isEachR && isTrayP) ||
        (isTrayR && isEachP) ||
        (isDozenR && isTrayP) ||
        (isTrayR && isDozenP);
  }
}

class _IngredientPricingConversion {
  const _IngredientPricingConversion({
    required this.scale,
    required this.canonicalQuantity,
    required this.canonicalUnit,
    required this.kind,
    required this.confidence,
    this.requiresReview = false,
  });

  final double scale;
  final double canonicalQuantity;
  final String canonicalUnit;
  final String kind;
  final double confidence;
  final bool requiresReview;
}
