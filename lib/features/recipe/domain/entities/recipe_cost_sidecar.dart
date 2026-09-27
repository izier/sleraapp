import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shopping/domain/services/ingredient_cost_resolver.dart';

class RecipeIngredientCostSnapshot {
  const RecipeIngredientCostSnapshot({
    required this.ingredientRowId,
    required this.ingredientId,
    required this.ingredient,
    required this.quantity,
    required this.unit,
    required this.estimatedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.currency,
    required this.source,
    required this.confidence,
    this.sourceId,
  });

  factory RecipeIngredientCostSnapshot.fromMap(Map<String, dynamic> data) {
    return RecipeIngredientCostSnapshot(
      ingredientRowId: data['ingredientRowId']?.toString() ?? '',
      ingredientId: data['ingredientId']?.toString() ?? '',
      ingredient: data['ingredient']?.toString() ?? '',
      quantity: _double(data['quantity']),
      unit: data['unit']?.toString() ?? 'pcs',
      estimatedPrice: _double(data['estimatedPrice']),
      minPrice: _double(data['minPrice']),
      maxPrice: _double(data['maxPrice']),
      currency: data['currency']?.toString() ?? 'IDR',
      source: _source(data['source']),
      confidence: _double(data['confidence']).clamp(0, 1),
      sourceId: data['sourceId']?.toString(),
    );
  }

  final String ingredientRowId;
  final String ingredientId;
  final String ingredient;
  final double quantity;
  final String unit;
  final double estimatedPrice;
  final double minPrice;
  final double maxPrice;
  final String currency;
  final IngredientCostSource source;
  final double confidence;
  final String? sourceId;

  Map<String, dynamic> toMap() {
    return {
      'ingredientRowId': ingredientRowId,
      'ingredientId': ingredientId,
      'ingredient': ingredient,
      'quantity': quantity,
      'unit': unit,
      'estimatedPrice': estimatedPrice,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
      'currency': currency,
      'source': _sourceName(source),
      'confidence': confidence,
      'sourceId': sourceId,
    };
  }

  IngredientCostResolution toResolution() {
    return IngredientCostResolution(
      itemId: ingredientRowId,
      itemName: ingredient,
      estimatedPrice: estimatedPrice,
      minPrice: minPrice,
      maxPrice: maxPrice,
      currency: currency,
      source: source,
      confidence: confidence,
      sourceId: sourceId,
    );
  }
}

class RecipeCostSidecar {
  const RecipeCostSidecar({
    required this.id,
    required this.userId,
    required this.recipeId,
    required this.region,
    required this.currency,
    required this.servings,
    required this.ingredientRevision,
    required this.totalCost,
    required this.totalMin,
    required this.totalMax,
    required this.pricePerServing,
    required this.priceCount,
    required this.sources,
    required this.ingredientCosts,
    required this.generatedAt,
    required this.updatedAt,
    required this.expiresAt,
    this.sourceJobId,
    this.sourceUrl,
    this.schemaVersion = 1,
  });

  factory RecipeCostSidecar.fromMap(String id, Map<String, dynamic> data) {
    return RecipeCostSidecar(
      id: data['id']?.toString().isNotEmpty == true
          ? data['id'].toString()
          : id,
      userId: data['userId']?.toString() ?? '',
      recipeId: data['recipeId']?.toString() ?? '',
      region: data['region']?.toString() ?? '',
      currency: data['currency']?.toString() ?? 'IDR',
      servings: _int(data['servings'], fallback: 1),
      ingredientRevision: data['ingredientRevision']?.toString() ?? '',
      totalCost: _double(data['totalCost']),
      totalMin: _double(data['totalMin']),
      totalMax: _double(data['totalMax']),
      pricePerServing: _double(data['pricePerServing']),
      priceCount: _int(data['priceCount']),
      sources: (data['sources'] as List? ?? [])
          .map((source) => source.toString())
          .toList(),
      ingredientCosts: (data['ingredientCosts'] as List? ?? [])
          .whereType<Map>()
          .map((item) {
            return RecipeIngredientCostSnapshot.fromMap(
              Map<String, dynamic>.from(item),
            );
          })
          .toList(),
      generatedAt: _dateTime(data['generatedAt']) ?? DateTime.now(),
      updatedAt: _dateTime(data['updatedAt']) ?? DateTime.now(),
      expiresAt:
          _dateTime(data['expiresAt']) ??
          DateTime.now().add(const Duration(days: 14)),
      sourceJobId: data['sourceJobId']?.toString(),
      sourceUrl: data['sourceUrl']?.toString(),
      schemaVersion: _int(data['schemaVersion'], fallback: 1),
    );
  }

  final String id;
  final String userId;
  final String recipeId;
  final String region;
  final String currency;
  final int servings;
  final String ingredientRevision;
  final double totalCost;
  final double totalMin;
  final double totalMax;
  final double pricePerServing;
  final int priceCount;
  final List<String> sources;
  final List<RecipeIngredientCostSnapshot> ingredientCosts;
  final DateTime generatedAt;
  final DateTime updatedAt;
  final DateTime expiresAt;
  final String? sourceJobId;
  final String? sourceUrl;
  final int schemaVersion;

  bool isFresh([DateTime? now]) {
    final clock = now ?? DateTime.now();
    return totalCost > 0 &&
        priceCount > 0 &&
        ingredientCosts.isNotEmpty &&
        expiresAt.isAfter(clock);
  }

  Map<String, IngredientCostResolution> get resolutionsByIngredientRowId {
    return {
      for (final item in ingredientCosts)
        if (item.ingredientRowId.isNotEmpty)
          item.ingredientRowId: item.toResolution(),
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'recipeId': recipeId,
      'region': region,
      'currency': currency,
      'servings': servings,
      'ingredientRevision': ingredientRevision,
      'totalCost': totalCost,
      'totalMin': totalMin,
      'totalMax': totalMax,
      'pricePerServing': pricePerServing,
      'priceCount': priceCount,
      'sources': sources,
      'ingredientCosts': ingredientCosts.map((item) => item.toMap()).toList(),
      'generatedAt': Timestamp.fromDate(generatedAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'sourceJobId': sourceJobId,
      'sourceUrl': sourceUrl,
      'schemaVersion': schemaVersion,
    };
  }
}

IngredientCostSource _source(dynamic value) {
  return switch (value?.toString()) {
    'pantry_last_purchase' => IngredientCostSource.pantryLastPurchase,
    'manual' => IngredientCostSource.manualShopping,
    'local_index' => IngredientCostSource.localIndex,
    'regional_index' => IngredientCostSource.regionalIndex,
    'proxy_commodity_index' => IngredientCostSource.proxyCommodityIndex,
    'generated_national' => IngredientCostSource.generatedNational,
    _ => IngredientCostSource.generatedNational,
  };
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

double _double(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _int(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

DateTime? _dateTime(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
