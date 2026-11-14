import 'package:cloud_firestore/cloud_firestore.dart';

class CommodityTrendItem {
  const CommodityTrendItem({
    required this.ingredientId,
    required this.name,
    required this.baselineQuantity,
    required this.unit,
    required this.averagePrice,
    required this.minPrice,
    required this.maxPrice,
    this.lastPrice,
    required this.estimatedCost,
    required this.sampleCount,
    required this.kAnonymityMet,
    this.trend = 'stable',
    this.trendDeltaPercent = 0.0,
  });

  factory CommodityTrendItem.fromMap(Map<String, dynamic> data) {
    return CommodityTrendItem(
      ingredientId: data['ingredientId']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      baselineQuantity: _double(data['baselineQuantity']),
      unit: data['unit']?.toString() ?? 'pcs',
      averagePrice: _double(data['averagePrice']),
      minPrice: _double(data['minPrice']),
      maxPrice: _double(data['maxPrice']),
      lastPrice: data['lastPrice'] != null ? _double(data['lastPrice']) : null,
      estimatedCost: _double(data['estimatedCost']),
      sampleCount: _int(data['sampleCount']),
      kAnonymityMet: data['kAnonymityMet'] == true,
      trend: data['trend']?.toString() ?? 'stable',
      trendDeltaPercent: _double(data['trendDeltaPercent']),
    );
  }

  final String ingredientId;
  final String name;
  final double baselineQuantity;
  final String unit;
  final double averagePrice;
  final double minPrice;
  final double maxPrice;
  final double? lastPrice;
  final double estimatedCost;
  final int sampleCount;
  final bool kAnonymityMet;
  final String trend;
  final double trendDeltaPercent;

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
}

class StoreTypeBasketCost {
  const StoreTypeBasketCost({
    required this.storeType,
    required this.basketCost,
    required this.coveredCount,
    required this.sampleCount,
    required this.savingsVsSupermarketPercent,
  });

  factory StoreTypeBasketCost.fromMap(
    String storeType,
    Map<String, dynamic> data,
  ) {
    return StoreTypeBasketCost(
      storeType: storeType,
      basketCost: (data['basketCost'] as num?)?.toDouble() ?? 0.0,
      coveredCount: (data['coveredCount'] as num?)?.toInt() ?? 0,
      sampleCount: (data['sampleCount'] as num?)?.toInt() ?? 0,
      savingsVsSupermarketPercent:
          (data['savingsVsSupermarketPercent'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final String storeType;
  final double basketCost;
  final int coveredCount;
  final int sampleCount;
  final double savingsVsSupermarketPercent;
}

class MarketBasketTrend {
  const MarketBasketTrend({
    required this.id,
    required this.basketId,
    required this.basketName,
    required this.region,
    this.city,
    required this.currency,
    required this.basketCost,
    required this.minBasketCost,
    required this.maxBasketCost,
    required this.itemCount,
    required this.coveredItemCount,
    required this.coveragePercent,
    required this.totalSamples,
    required this.kAnonymityMet,
    this.trustLevel = 'provisional',
    this.commodities = const [],
    this.storeComparison = const {},
    this.generatedAt,
    this.isFromCache = false,
  });

  factory MarketBasketTrend.empty({
    String region = '',
    String? city,
    String currency = 'IDR',
  }) {
    return MarketBasketTrend(
      id: 'empty_basket',
      basketId: 'sembako',
      basketName: '9 Bahan Pokok',
      region: region,
      city: city,
      currency: currency,
      basketCost: 0,
      minBasketCost: 0,
      maxBasketCost: 0,
      itemCount: 0,
      coveredItemCount: 0,
      coveragePercent: 0,
      totalSamples: 0,
      kAnonymityMet: false,
      trustLevel: 'unverified',
      commodities: const [],
      storeComparison: const {},
      isFromCache: true,
    );
  }

  factory MarketBasketTrend.fromMap(
    String id,
    Map<String, dynamic> data, {
    bool isFromCache = false,
  }) {
    final rawCommodities = data['commodities'] as List? ?? const [];
    final commoditiesList = rawCommodities
        .whereType<Map>()
        .map((m) => CommodityTrendItem.fromMap(Map<String, dynamic>.from(m)))
        .toList(growable: false);

    final rawStoreComparison = data['storeComparison'] as Map? ?? const {};
    final storeMap = <String, StoreTypeBasketCost>{};
    for (final entry in rawStoreComparison.entries) {
      if (entry.value is Map) {
        storeMap[entry.key.toString()] = StoreTypeBasketCost.fromMap(
          entry.key.toString(),
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    }

    return MarketBasketTrend(
      id: id,
      basketId: data['basketId']?.toString() ?? '',
      basketName: data['basketName']?.toString() ?? '',
      region: data['region']?.toString() ?? '',
      city: data['city']?.toString(),
      currency: data['currency']?.toString() ?? 'IDR',
      basketCost: _double(data['basketCost']),
      minBasketCost: _double(data['minBasketCost']),
      maxBasketCost: _double(data['maxBasketCost']),
      itemCount: _int(data['itemCount']),
      coveredItemCount: _int(data['coveredItemCount']),
      coveragePercent: _double(data['coveragePercent']),
      totalSamples: _int(data['totalSamples']),
      kAnonymityMet: data['kAnonymityMet'] == true,
      trustLevel: data['trustLevel']?.toString() ?? 'provisional',
      commodities: commoditiesList,
      storeComparison: storeMap,
      generatedAt: _dateTime(data['generatedAt'] ?? data['updatedAt']),
      isFromCache: isFromCache,
    );
  }

  final String id;
  final String basketId;
  final String basketName;
  final String region;
  final String? city;
  final String currency;
  final double basketCost;
  final double minBasketCost;
  final double maxBasketCost;
  final int itemCount;
  final int coveredItemCount;
  final double coveragePercent;
  final int totalSamples;
  final bool kAnonymityMet;
  final String trustLevel;
  final List<CommodityTrendItem> commodities;
  final Map<String, StoreTypeBasketCost> storeComparison;
  final DateTime? generatedAt;
  final bool isFromCache;

  bool get isEmpty => commodities.isEmpty && basketCost == 0;
  bool get isNotEmpty => !isEmpty;

  MarketBasketTrend copyWith({
    String? id,
    String? basketId,
    String? basketName,
    String? region,
    String? city,
    String? currency,
    double? basketCost,
    double? minBasketCost,
    double? maxBasketCost,
    int? itemCount,
    int? coveredItemCount,
    double? coveragePercent,
    int? totalSamples,
    bool? kAnonymityMet,
    String? trustLevel,
    List<CommodityTrendItem>? commodities,
    Map<String, StoreTypeBasketCost>? storeComparison,
    DateTime? generatedAt,
    bool? isFromCache,
  }) {
    return MarketBasketTrend(
      id: id ?? this.id,
      basketId: basketId ?? this.basketId,
      basketName: basketName ?? this.basketName,
      region: region ?? this.region,
      city: city ?? this.city,
      currency: currency ?? this.currency,
      basketCost: basketCost ?? this.basketCost,
      minBasketCost: minBasketCost ?? this.minBasketCost,
      maxBasketCost: maxBasketCost ?? this.maxBasketCost,
      itemCount: itemCount ?? this.itemCount,
      coveredItemCount: coveredItemCount ?? this.coveredItemCount,
      coveragePercent: coveragePercent ?? this.coveragePercent,
      totalSamples: totalSamples ?? this.totalSamples,
      kAnonymityMet: kAnonymityMet ?? this.kAnonymityMet,
      trustLevel: trustLevel ?? this.trustLevel,
      commodities: commodities ?? this.commodities,
      storeComparison: storeComparison ?? this.storeComparison,
      generatedAt: generatedAt ?? this.generatedAt,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }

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
