import 'package:cloud_firestore/cloud_firestore.dart';

class RegionalPriceIndex {
  const RegionalPriceIndex({
    required this.id,
    required this.ingredientId,
    required this.ingredient,
    required this.region,
    this.city,
    this.storeType = 'unknown',
    required this.averagePrice,
    required this.minPrice,
    required this.maxPrice,
    required this.unit,
    required this.currency,
    required this.sampleCount,
    this.confidence = 'low',
    this.provenanceSource = '',
    this.provenanceKind = '',
    this.trustLevel = '',
    this.generated = false,
    this.updatedAt,
  });

  factory RegionalPriceIndex.fromMap(String id, Map<String, dynamic> data) {
    return RegionalPriceIndex(
      id: id,
      ingredientId: data['ingredientId']?.toString() ?? '',
      ingredient: data['ingredient']?.toString() ?? '',
      region: data['region']?.toString() ?? '',
      city: data['city']?.toString(),
      storeType: data['storeType']?.toString() ?? 'unknown',
      averagePrice: _double(data['averagePrice'] ?? data['price']),
      minPrice: _double(data['minPrice'] ?? data['price']),
      maxPrice: _double(data['maxPrice'] ?? data['price']),
      unit: data['unit']?.toString() ?? 'pcs',
      currency: data['currency']?.toString() ?? 'IDR',
      sampleCount: _int(data['sampleCount']),
      confidence: data['confidence']?.toString() ?? 'low',
      provenanceSource: data['provenanceSource']?.toString() ?? '',
      provenanceKind: data['provenanceKind']?.toString() ?? '',
      trustLevel: data['trustLevel']?.toString() ?? '',
      generated: data['generated'] == true,
      updatedAt: _dateTime(data['updatedAt']),
    );
  }

  final String id;
  final String ingredientId;
  final String ingredient;
  final String region;
  final String? city;
  final String storeType;
  final double averagePrice;
  final double minPrice;
  final double maxPrice;
  final String unit;
  final String currency;
  final int sampleCount;
  final String confidence;
  final String provenanceSource;
  final String provenanceKind;
  final String trustLevel;
  final bool generated;
  final DateTime? updatedAt;

  bool get fromCommunityContribution =>
      provenanceSource == 'community_price_contribution' ||
      provenanceKind == 'user_confirmed';

  static double _double(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static int _int(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _dateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

class ShoppingItemPriceEstimate {
  const ShoppingItemPriceEstimate({
    required this.itemId,
    required this.itemName,
    required this.estimatedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.currency,
    required this.source,
    this.index,
    this.confidence = 0,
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
  final String source;
  final RegionalPriceIndex? index;
  final double confidence;
  final double requestedQuantity;
  final String requestedUnit;
  final double pricedQuantity;
  final String pricedUnit;
  final double canonicalQuantity;
  final String canonicalUnit;
  final String conversionKind;
  final bool requiresReview;

  bool get fromRegionalIndex => index != null;

  bool get fromGeneratedNational => source == 'generated_national';

  bool get fromLocalIndex => source == 'local_index';

  bool get hasWideRange {
    if (estimatedPrice <= 0) return false;
    return (maxPrice - minPrice) / estimatedPrice >= 0.35;
  }
}

class ShoppingTripPriceEstimate {
  const ShoppingTripPriceEstimate({
    required this.items,
    required this.region,
    this.city,
    this.storeType = 'unknown',
    this.currency = 'IDR',
    this.missingItemCount = 0,
    this.budgetFocused = false,
  });

  const ShoppingTripPriceEstimate.empty()
    : items = const [],
      region = '',
      city = null,
      storeType = 'unknown',
      currency = 'IDR',
      missingItemCount = 0,
      budgetFocused = false;

  final List<ShoppingItemPriceEstimate> items;
  final String region;
  final String? city;
  final String storeType;
  final String currency;
  final int missingItemCount;
  final bool budgetFocused;

  int get manualItemCount =>
      items.where((item) => item.source == 'manual').length;

  int get indexedItemCount =>
      items.where((item) => item.fromRegionalIndex).length;

  int get generatedItemCount =>
      items.where((item) => item.fromGeneratedNational).length;

  int get estimatedItemCount =>
      manualItemCount + indexedItemCount + generatedItemCount;

  double get totalEstimated =>
      items.fold(0.0, (total, item) => total + item.estimatedPrice);

  double get totalMin =>
      items.fold(0.0, (total, item) => total + item.minPrice);

  double get totalMax =>
      items.fold(0.0, (total, item) => total + item.maxPrice);

  bool get hasPrices => items.isNotEmpty && totalEstimated > 0;

  bool get hasBudgetWarning {
    if (!hasPrices) return false;
    if (items.any((item) => item.hasWideRange)) return true;
    if (!budgetFocused) return false;
    return missingItemCount > 0 || totalMax > totalEstimated * 1.2;
  }
}
