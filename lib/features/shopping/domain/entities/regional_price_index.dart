import 'package:cloud_firestore/cloud_firestore.dart';

class RegionalPriceIndex {
  const RegionalPriceIndex({
    required this.id,
    required this.ingredientId,
    this.ingredient = '',
    this.names = const {},
    required this.region,
    this.city,
    this.storeType = 'unknown',
    required this.averagePrice,
    required this.minPrice,
    required this.maxPrice,
    required this.unit,
    this.currency = 'IDR',
    this.sampleCount = 0,
    this.category = '',
    this.venueId,
    this.venueName,
    this.district,
    this.volatilityTier = 'medium',
    this.referenceGrams,
    this.confidence = 'low',
    this.provenanceSource = '',
    this.provenanceKind = '',
    this.trustLevel = '',
    this.generated = false,
    this.lastPrice,
    this.updatedAt,
    this.placeRecommendations = const [],
    this.synonyms = const {},
    this.isFromCache = false,
  });

  factory RegionalPriceIndex.fromMap(String id, Map<String, dynamic> data, {bool isFromCache = false}) {
    final rawPlaces = data['placeRecommendations'];
    final placeRecs = (rawPlaces is List)
        ? rawPlaces
            .whereType<Map<String, dynamic>>()
            .map(PlaceRecommendation.fromMap)
            .toList()
        : const <PlaceRecommendation>[];

    final rawSynonyms = data['synonyms'];
    final parsedSynonyms = <String, List<String>>{};
    if (rawSynonyms is Map) {
      for (final entry in rawSynonyms.entries) {
        if (entry.value is List) {
          parsedSynonyms[entry.key.toString()] = (entry.value as List)
              .map((e) => e.toString())
              .toList();
        }
      }
    }

    final rawNames = data['names'];
    final parsedNames = <String, String>{};
    if (rawNames is Map) {
      for (final entry in rawNames.entries) {
        if (entry.value != null) {
          parsedNames[entry.key.toString()] = entry.value.toString();
        }
      }
    }

    final resolvedIngredient = parsedNames['id'] ??
        parsedNames['en'] ??
        data['ingredient']?.toString() ??
        data['englishName']?.toString() ??
        '';

    return RegionalPriceIndex(
      id: id,
      ingredientId: data['ingredientId']?.toString() ?? '',
      ingredient: resolvedIngredient,
      names: parsedNames,
      category: data['category']?.toString() ?? '',
      region: data['region']?.toString() ?? '',
      city: data['city']?.toString(),
      venueId: data['venueId']?.toString(),
      venueName: data['venueName']?.toString(),
      district: data['district']?.toString(),
      storeType: data['storeType']?.toString() ?? 'all_channels',
      volatilityTier: data['volatilityTier']?.toString() ?? 'medium',
      averagePrice: _double(data['averagePrice'] ?? data['price']),
      minPrice: _double(data['minPrice'] ?? data['price']),
      maxPrice: _double(data['maxPrice'] ?? data['price']),
      unit: data['unit']?.toString() ?? 'pcs',
      referenceGrams:
          data['referenceGrams'] != null ? _int(data['referenceGrams']) : null,
      currency: data['currency']?.toString() ?? 'IDR',
      sampleCount: _int(data['sampleCount']),
      confidence: data['confidence']?.toString() ?? 'low',
      provenanceSource: data['provenanceSource']?.toString() ?? '',
      provenanceKind: data['provenanceKind']?.toString() ?? '',
      trustLevel: data['trustLevel']?.toString() ?? '',
      generated: data['generated'] == true,
      lastPrice: data['lastPrice'] != null ? _double(data['lastPrice']) : null,
      updatedAt: _dateTime(data['updatedAt']),
      placeRecommendations: placeRecs,
      synonyms: parsedSynonyms,
      isFromCache: isFromCache,
    );
  }

  final String id;
  final String ingredientId;
  final String ingredient;
  final Map<String, String> names;
  final String category;
  final String region;
  final String? city;
  final String? venueId;
  final String? venueName;
  final String? district;
  final String storeType;
  final String volatilityTier;
  final double averagePrice;
  final double minPrice;
  final double maxPrice;
  final String unit;
  final int? referenceGrams;
  final String currency;
  final int sampleCount;
  final String confidence;
  final String provenanceSource;
  final String provenanceKind;
  final String trustLevel;
  final bool generated;
  final double? lastPrice;
  final DateTime? updatedAt;
  final List<PlaceRecommendation> placeRecommendations;
  final Map<String, List<String>> synonyms;
  final bool isFromCache;

  List<String> synonymsFor(String lang) => synonyms[lang] ?? const [];
  List<String> get allSynonyms => synonyms.values.expand((e) => e).toList();

  bool get fromCommunityContribution =>
      provenanceSource == 'community_price_contribution' ||
      provenanceKind == 'user_confirmed';

  bool get isKAnonymityMet => sampleCount >= 3;

  String get priceTrend {
    if (lastPrice == null || averagePrice <= 0) return 'stable';
    final delta = lastPrice! - averagePrice;
    final deltaPercent = (delta / averagePrice) * 100;
    if (deltaPercent > 5.0) return 'rising';
    if (deltaPercent < -5.0) return 'falling';
    return 'stable';
  }

  bool get isStrategic => const {
        'rice',
        'beras',
        'shallot',
        'bawang_merah',
        'garlic',
        'bawang_putih',
        'red_chili',
        'cabai',
        'bird_eye_chili',
        'cabai_rawit',
        'beef',
        'daging_sapi',
        'chicken',
        'ayam',
        'chicken_egg',
        'telur',
        'sugar',
        'gula',
        'cooking_oil',
        'minyak',
        'wheat_flour',
        'terigu',
      }.contains(ingredientId.toLowerCase());

  RegionalPriceIndex copyWith({
    String? id,
    String? ingredientId,
    String? ingredient,
    Map<String, String>? names,
    String? category,
    String? region,
    String? city,
    String? venueId,
    String? venueName,
    String? district,
    String? storeType,
    String? volatilityTier,
    double? averagePrice,
    double? minPrice,
    double? maxPrice,
    String? unit,
    int? referenceGrams,
    String? currency,
    int? sampleCount,
    String? confidence,
    String? provenanceSource,
    String? provenanceKind,
    String? trustLevel,
    bool? generated,
    double? lastPrice,
    DateTime? updatedAt,
    List<PlaceRecommendation>? placeRecommendations,
    Map<String, List<String>>? synonyms,
    bool? isFromCache,
  }) {
    return RegionalPriceIndex(
      id: id ?? this.id,
      ingredientId: ingredientId ?? this.ingredientId,
      ingredient: ingredient ?? this.ingredient,
      names: names ?? this.names,
      category: category ?? this.category,
      region: region ?? this.region,
      city: city ?? this.city,
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      district: district ?? this.district,
      storeType: storeType ?? this.storeType,
      volatilityTier: volatilityTier ?? this.volatilityTier,
      averagePrice: averagePrice ?? this.averagePrice,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      unit: unit ?? this.unit,
      referenceGrams: referenceGrams ?? this.referenceGrams,
      currency: currency ?? this.currency,
      sampleCount: sampleCount ?? this.sampleCount,
      confidence: confidence ?? this.confidence,
      provenanceSource: provenanceSource ?? this.provenanceSource,
      provenanceKind: provenanceKind ?? this.provenanceKind,
      trustLevel: trustLevel ?? this.trustLevel,
      generated: generated ?? this.generated,
      lastPrice: lastPrice ?? this.lastPrice,
      updatedAt: updatedAt ?? this.updatedAt,
      placeRecommendations: placeRecommendations ?? this.placeRecommendations,
      synonyms: synonyms ?? this.synonyms,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }

  double get priceTrendDeltaPercent {
    if (lastPrice == null || averagePrice <= 0) return 0.0;
    final delta = lastPrice! - averagePrice;
    return double.parse(((delta / averagePrice) * 100).toStringAsFixed(1));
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

class PlaceRecommendation {
  const PlaceRecommendation({
    required this.storeType,
    required this.typicalPrice,
    this.tagCode = '',
    this.tag = '',
    this.examples = const [],
  });

  factory PlaceRecommendation.fromMap(Map<String, dynamic> data) {
    return PlaceRecommendation(
      storeType: data['storeType']?.toString() ?? 'unknown',
      typicalPrice: RegionalPriceIndex._double(data['typicalPrice']),
      tagCode: data['tagCode']?.toString() ?? '',
      tag: data['tag']?.toString() ?? '',
      examples: (data['examples'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toMap() => {
    'storeType': storeType,
    'typicalPrice': typicalPrice,
    'tagCode': tagCode,
    'tag': tag,
    'examples': examples,
  };

  final String storeType;
  final double typicalPrice;
  final String tagCode;
  final String tag;
  final List<String> examples;
}
