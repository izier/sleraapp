import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../entities/generated_ingredient_price_estimate.dart';
import 'regional_price_index_service.dart';

final generatedIngredientPriceCacheServiceProvider =
    Provider<GeneratedIngredientPriceCacheService>(
      (ref) => GeneratedIngredientPriceCacheService(FirebaseFirestore.instance),
    );

class GeneratedIngredientPriceCacheService {
  const GeneratedIngredientPriceCacheService(this._db);

  final FirebaseFirestore _db;

  Future<GeneratedIngredientPriceEstimate?> getFreshEstimate({
    required String userId,
    required String ingredientId,
    required String ingredient,
    required String region,
    required String currency,
    required double quantity,
    required String unit,
  }) async {
    final id = estimateId(
      ingredientId: ingredientId,
      ingredient: ingredient,
      region: region,
      currency: currency,
      quantity: quantity,
      unit: unit,
    );
    final doc = await _collection(userId).doc(id).get();
    if (!doc.exists) return null;

    final estimate = GeneratedIngredientPriceEstimate.fromMap(
      doc.id,
      doc.data()!,
    );
    return estimate.isFresh() ? estimate : null;
  }

  Future<void> setEstimates(
    String userId,
    Iterable<GeneratedIngredientPriceEstimate> estimates,
  ) async {
    final batch = _db.batch();
    var hasWrites = false;
    for (final estimate in estimates) {
      if (estimate.userId != userId || estimate.id.isEmpty) continue;
      batch.set(_collection(userId).doc(estimate.id), estimate.toMap());
      hasWrites = true;
    }
    if (hasWrites) {
      await batch.commit();
    }
  }

  static String estimateId({
    required String ingredientId,
    required String ingredient,
    required String region,
    required String currency,
    required double quantity,
    required String unit,
  }) {
    final resolvedIngredientId = ingredientId.trim().isNotEmpty
        ? ingredientId
        : ingredient;
    final parts = [
      RegionalPriceIndexService.normalizeIdPart(resolvedIngredientId),
      RegionalPriceIndexService.normalizeIdPart(region),
      RegionalPriceIndexService.normalizeIdPart(currency),
      _quantityToken(quantity),
      RegionalPriceIndexService.normalizeIdPart(unit.isEmpty ? 'pcs' : unit),
    ].where((part) => part.isNotEmpty);
    return parts.join('_');
  }

  CollectionReference<Map<String, dynamic>> _collection(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('generated_price_estimates');
  }

  static String _quantityToken(double quantity) {
    final safeQuantity = quantity > 0 ? quantity : 1.0;
    var value = safeQuantity.toStringAsFixed(3);
    value = value.replaceFirst(RegExp(r'0+$'), '');
    value = value.replaceFirst(RegExp(r'\.$'), '');
    return value.replaceAll('.', '_');
  }
}
