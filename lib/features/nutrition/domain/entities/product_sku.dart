import 'package:equatable/equatable.dart';

final RegExp _skuNonAlnumRegex = RegExp(r'[^a-z0-9]+');
final RegExp _skuEdgeUnderscoreRegex = RegExp(r'^_+|_+$');
final RegExp _skuPosLineBreakRegex = RegExp(r'[\r\n\t]+');
final RegExp _skuPosPunctRegex = RegExp(r'[^\w\s\.\,\-]');
final RegExp _skuPosMultiDotRegex = RegExp(r'\.{2,}');
final RegExp _skuMultiWhitespaceRegex = RegExp(r'\s+');

/// Price observation for a specific retail chain within a geographical region.
class SkuPriceObservation extends Equatable {
  const SkuPriceObservation({
    required this.lastPrice,
    this.minPrice,
    this.maxPrice,
    this.sampleCount = 1,
    this.lastObservedAt,
  });

  factory SkuPriceObservation.fromJson(Map<String, dynamic> json) {
    DateTime? observedAt;
    final rawDate = json['lastObservedAt'] ?? json['updatedAt'];
    if (rawDate is String) {
      observedAt = DateTime.tryParse(rawDate);
    } else if (rawDate != null && rawDate.toString().contains('Timestamp')) {
      try {
        observedAt = (rawDate as dynamic).toDate() as DateTime;
      } catch (_) {
        observedAt = null;
      }
    }

    return SkuPriceObservation(
      lastPrice: (json['lastPrice'] as num?)?.toDouble() ?? 0.0,
      minPrice:
          (json['minPrice'] as num?)?.toDouble() ??
          (json['min'] as num?)?.toDouble(),
      maxPrice:
          (json['maxPrice'] as num?)?.toDouble() ??
          (json['max'] as num?)?.toDouble(),
      sampleCount: (json['sampleCount'] as num?)?.toInt() ?? 1,
      lastObservedAt: observedAt,
    );
  }

  final double lastPrice;
  final double? minPrice;
  final double? maxPrice;
  final int sampleCount;
  final DateTime? lastObservedAt;

  Map<String, dynamic> toJson() {
    return {
      'lastPrice': lastPrice,
      if (minPrice != null) 'minPrice': minPrice,
      if (maxPrice != null) 'maxPrice': maxPrice,
      'sampleCount': sampleCount,
      if (lastObservedAt != null)
        'lastObservedAt': lastObservedAt!.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
    lastPrice,
    minPrice,
    maxPrice,
    sampleCount,
    lastObservedAt,
  ];
}

/// Canonical FMCG commercial SKU in the Slera food intelligence catalog.
class ProductSku extends Equatable {
  const ProductSku({
    required this.id,
    required this.productId,
    this.barcode,
    required this.displayName,
    required this.name,
    required this.brand,
    this.brandTier = 'standard',
    required this.ingredientId,
    this.category = 'Other',
    this.packageSize,
    this.packageGrams,
    this.netWeightUnit,
    this.edibleYieldPercent = 100,
    this.storePosAliases = const {},
    this.pricingMatrix = const {},
    this.nationalAveragePrice,
    this.lastObservedPrice,
    this.lastObservedAt,
    this.lastObservedChain,
    this.lastObservedStoreId,
    this.dataSource = 'slera_intelligence',
    this.moderationStatus = 'accepted',
    this.generated = false,
  });

  factory ProductSku.fromJson(Map<String, dynamic> json) {
    // Parse store POS aliases: Map<String, List<String>>
    final rawAliases = json['storePosAliases'];
    final storePosAliases = <String, List<String>>{};
    if (rawAliases is Map) {
      for (final entry in rawAliases.entries) {
        final chain = entry.key.toString().toLowerCase().trim();
        if (entry.value is List) {
          storePosAliases[chain] = (entry.value as List)
              .map((e) => e.toString().toUpperCase().trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
    }

    // Parse pricingMatrix: Map<String, Map<String, SkuPriceObservation>>
    // Shape: { region: { chain: SkuPriceObservation } }
    final rawMatrix = json['pricingMatrix'];
    final pricingMatrix = <String, Map<String, SkuPriceObservation>>{};
    if (rawMatrix is Map) {
      for (final regionEntry in rawMatrix.entries) {
        final regionKey = regionEntry.key.toString().toLowerCase().trim();
        if (regionEntry.value is Map) {
          final chainMap = <String, SkuPriceObservation>{};
          for (final chainEntry in (regionEntry.value as Map).entries) {
            final chainKey = chainEntry.key.toString().toLowerCase().trim();
            if (chainEntry.value is Map) {
              chainMap[chainKey] = SkuPriceObservation.fromJson(
                Map<String, dynamic>.from(chainEntry.value as Map),
              );
            }
          }
          if (chainMap.isNotEmpty) {
            pricingMatrix[regionKey] = chainMap;
          }
        }
      }
    }

    DateTime? lastObservedDate;
    final rawDate = json['lastObservedAt'] ?? json['updatedAt'];
    if (rawDate is String) {
      lastObservedDate = DateTime.tryParse(rawDate);
    } else if (rawDate != null && rawDate.toString().contains('Timestamp')) {
      try {
        lastObservedDate = (rawDate as dynamic).toDate() as DateTime;
      } catch (_) {
        lastObservedDate = null;
      }
    }

    final id = json['id']?.toString() ?? json['productId']?.toString() ?? '';
    final displayName =
        json['displayName']?.toString() ?? json['name']?.toString() ?? '';

    return ProductSku(
      id: id,
      productId: json['productId']?.toString() ?? id,
      barcode: json['barcode']?.toString(),
      displayName: displayName,
      name: json['name']?.toString() ?? displayName.toLowerCase().trim(),
      brand: json['brand']?.toString() ?? 'Generic',
      brandTier: json['brandTier']?.toString() ?? 'standard',
      ingredientId: json['ingredientId']?.toString() ?? 'unknown',
      category: json['category']?.toString() ?? 'Other',
      packageSize: json['packageSize']?.toString(),
      packageGrams:
          (json['packageGrams'] as num?)?.toDouble() ??
          (json['packageG'] as num?)?.toDouble(),
      netWeightUnit: json['netWeightUnit']?.toString(),
      edibleYieldPercent:
          (json['edibleYieldPercent'] as num?)?.toDouble() ?? 100,
      storePosAliases: storePosAliases,
      pricingMatrix: pricingMatrix,
      nationalAveragePrice:
          (json['nationalAveragePrice'] as num?)?.toDouble() ??
          (json['averagePrice'] as num?)?.toDouble(),
      lastObservedPrice: (json['lastObservedPrice'] as num?)?.toDouble(),
      lastObservedAt: lastObservedDate,
      lastObservedChain: json['lastObservedChain']?.toString(),
      lastObservedStoreId: json['lastObservedStoreId']?.toString(),
      dataSource: json['dataSource']?.toString() ?? 'slera_intelligence',
      moderationStatus: json['moderationStatus']?.toString() ?? 'accepted',
      generated: json['generated'] == true,
    );
  }

  final String id;
  final String productId;
  final String? barcode;
  final String displayName;
  final String name;
  final String brand;
  final String brandTier;
  final String ingredientId;
  final String category;
  final String? packageSize;
  final double? packageGrams;
  final String? netWeightUnit;
  final double edibleYieldPercent;
  final Map<String, List<String>> storePosAliases;
  final Map<String, Map<String, SkuPriceObservation>> pricingMatrix;
  final double? nationalAveragePrice;
  final double? lastObservedPrice;
  final DateTime? lastObservedAt;
  final String? lastObservedChain;
  final String? lastObservedStoreId;
  final String dataSource;
  final String moderationStatus;
  final bool generated;

  /// Checks whether a normalized POS line matches any alias for a corporate chain.
  bool matchesPosLine(String storeChain, String rawLine) {
    final cleanChain = normalizeStoreChain(storeChain);
    final cleanLine = normalizePosText(rawLine);
    if (cleanChain.isEmpty || cleanLine.isEmpty) return false;

    final aliases = storePosAliases[cleanChain];
    if (aliases == null || aliases.isEmpty) return false;

    return aliases.any((alias) => normalizePosText(alias) == cleanLine);
  }

  /// Retrieves the observed price for a specific region and corporate store chain.
  SkuPriceObservation? priceFor(String region, String storeChain) {
    final cleanRegion = region.toLowerCase().trim();
    final cleanChain = normalizeStoreChain(storeChain);
    return pricingMatrix[cleanRegion]?[cleanChain];
  }

  /// Normalizes store chain names (e.g. "INDOMARET TEBET" -> "indomaret").
  static String normalizeStoreChain(String raw) {
    final s = raw.toLowerCase().trim();
    if (s.contains('indomaret') ||
        s.contains('indomarco') ||
        s.contains('point')) {
      return 'indomaret';
    }
    if (s.contains('alfamart') ||
        s.contains('alfa midi') ||
        s.contains('alfamidi') ||
        s.contains('sumber alfaria')) {
      return 'alfamart';
    }
    if (s.contains('super indo') ||
        s.contains('superindo') ||
        s.contains('lion super indo')) {
      return 'super_indo';
    }
    if (s.contains('hypermart') || s.contains('matahari')) {
      return 'hypermart';
    }
    if (s.contains('transmart') || s.contains('carrefour')) {
      return 'transmart';
    }
    if (s.contains('hero') || s.contains('giant')) {
      return 'hero';
    }
    if (s.contains('grand lucky') || s.contains('grandlucky')) {
      return 'grand_lucky';
    }
    if (s.contains('farmer') || s.contains('farmers market')) {
      return 'farmers_market';
    }
    // Fallback: replace non-alphanumeric with underscore
    return s
        .replaceAll(_skuNonAlnumRegex, '_')
        .replaceAll(_skuEdgeUnderscoreRegex, '');
  }

  /// Normalizes POS receipt text: removes erratic punctuation, collapses spaces, converts to uppercase.
  static String normalizePosText(String text) {
    return text
        .toUpperCase()
        .replaceAll(_skuPosLineBreakRegex, ' ')
        .replaceAll(_skuPosPunctRegex, '')
        .replaceAll(_skuPosMultiDotRegex, '.')
        .replaceAll(_skuMultiWhitespaceRegex, ' ')
        .trim();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      if (barcode != null) 'barcode': barcode,
      'displayName': displayName,
      'name': name,
      'brand': brand,
      'brandTier': brandTier,
      'ingredientId': ingredientId,
      'category': category,
      if (packageSize != null) 'packageSize': packageSize,
      if (packageGrams != null) 'packageGrams': packageGrams,
      if (netWeightUnit != null) 'netWeightUnit': netWeightUnit,
      'edibleYieldPercent': edibleYieldPercent,
      'storePosAliases': storePosAliases,
      'pricingMatrix': pricingMatrix.map(
        (region, chains) => MapEntry(
          region,
          chains.map((chain, obs) => MapEntry(chain, obs.toJson())),
        ),
      ),
      if (nationalAveragePrice != null)
        'nationalAveragePrice': nationalAveragePrice,
      if (lastObservedPrice != null) 'lastObservedPrice': lastObservedPrice,
      if (lastObservedAt != null)
        'lastObservedAt': lastObservedAt!.toIso8601String(),
      if (lastObservedChain != null) 'lastObservedChain': lastObservedChain,
      if (lastObservedStoreId != null)
        'lastObservedStoreId': lastObservedStoreId,
      'dataSource': dataSource,
      'moderationStatus': moderationStatus,
      'generated': generated,
    };
  }

  ProductSku copyWith({
    String? id,
    String? productId,
    String? barcode,
    String? displayName,
    String? name,
    String? brand,
    String? brandTier,
    String? ingredientId,
    String? category,
    String? packageSize,
    double? packageGrams,
    String? netWeightUnit,
    double? edibleYieldPercent,
    Map<String, List<String>>? storePosAliases,
    Map<String, Map<String, SkuPriceObservation>>? pricingMatrix,
    double? nationalAveragePrice,
    double? lastObservedPrice,
    DateTime? lastObservedAt,
    String? lastObservedChain,
    String? lastObservedStoreId,
    String? dataSource,
    String? moderationStatus,
    bool? generated,
  }) {
    return ProductSku(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      barcode: barcode ?? this.barcode,
      displayName: displayName ?? this.displayName,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      brandTier: brandTier ?? this.brandTier,
      ingredientId: ingredientId ?? this.ingredientId,
      category: category ?? this.category,
      packageSize: packageSize ?? this.packageSize,
      packageGrams: packageGrams ?? this.packageGrams,
      netWeightUnit: netWeightUnit ?? this.netWeightUnit,
      edibleYieldPercent: edibleYieldPercent ?? this.edibleYieldPercent,
      storePosAliases: storePosAliases ?? this.storePosAliases,
      pricingMatrix: pricingMatrix ?? this.pricingMatrix,
      nationalAveragePrice: nationalAveragePrice ?? this.nationalAveragePrice,
      lastObservedPrice: lastObservedPrice ?? this.lastObservedPrice,
      lastObservedAt: lastObservedAt ?? this.lastObservedAt,
      lastObservedChain: lastObservedChain ?? this.lastObservedChain,
      lastObservedStoreId: lastObservedStoreId ?? this.lastObservedStoreId,
      dataSource: dataSource ?? this.dataSource,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      generated: generated ?? this.generated,
    );
  }

  @override
  List<Object?> get props => [
    id,
    productId,
    barcode,
    displayName,
    name,
    brand,
    brandTier,
    ingredientId,
    category,
    packageSize,
    packageGrams,
    netWeightUnit,
    edibleYieldPercent,
    storePosAliases,
    pricingMatrix,
    nationalAveragePrice,
    lastObservedPrice,
    lastObservedAt,
    lastObservedChain,
    lastObservedStoreId,
    dataSource,
    moderationStatus,
    generated,
  ];
}
