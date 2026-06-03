import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';
import '../../../shopping/domain/services/ingredient_cost_resolver.dart';
import '../../../shopping/domain/services/regional_price_index_service.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/recipe_cost_sidecar.dart';

final recipeCostSidecarServiceProvider = Provider<RecipeCostSidecarService>(
  (ref) => RecipeCostSidecarService(FirebaseFirestore.instance),
);

class RecipeCostSidecarService {
  const RecipeCostSidecarService(this._db);

  final FirebaseFirestore _db;

  Future<RecipeCostSidecar?> getFreshSidecar({
    required String userId,
    required Recipe recipe,
    required String region,
    required String currency,
    int? servings,
  }) async {
    if (recipe.id.trim().isEmpty) return null;
    final revision = ingredientRevisionFor(recipe);
    final resolvedServings = servings ?? recipe.servings;
    final id = sidecarId(
      recipeId: recipe.id,
      region: region,
      currency: currency,
      servings: resolvedServings,
      ingredientRevision: revision,
    );

    final doc = await _collection(userId).doc(id).get();
    if (!doc.exists) return null;

    final sidecar = RecipeCostSidecar.fromMap(doc.id, doc.data()!);
    return sidecar.isFresh() ? sidecar : null;
  }

  Future<void> setSidecar(RecipeCostSidecar sidecar) async {
    if (sidecar.userId.isEmpty || sidecar.id.isEmpty) return;
    await _collection(sidecar.userId).doc(sidecar.id).set(sidecar.toMap());
  }

  static RecipeCostSidecar? buildFromGeneratedEstimates({
    required String userId,
    required Recipe recipe,
    required String recipeId,
    required String region,
    required String currency,
    required Iterable<GeneratedIngredientPriceEstimate> estimates,
    String? sourceJobId,
    String? sourceUrl,
    DateTime? now,
  }) {
    final resolvedRecipe = recipe.copyWith(id: recipeId);
    final byIngredient = _estimateMap(estimates);
    final ingredientCosts = <RecipeIngredientCostSnapshot>[];

    for (final ingredient in resolvedRecipe.ingredients) {
      final estimate = _matchEstimate(ingredient, byIngredient);
      if (estimate == null) continue;

      final resolution = IngredientCostResolver.fromGeneratedEstimate(
        itemId: ingredient.id,
        itemName: ingredient.name,
        quantity: ingredient.quantity > 0 ? ingredient.quantity : 1,
        unit: ingredient.unit.isNotEmpty ? ingredient.unit : 'pcs',
        estimate: estimate,
      );
      if (resolution == null || resolution.estimatedPrice <= 0) continue;

      ingredientCosts.add(
        RecipeIngredientCostSnapshot(
          ingredientRowId: ingredient.id,
          ingredientId: estimate.ingredientId,
          ingredient: ingredient.name,
          quantity: ingredient.quantity > 0 ? ingredient.quantity : 1,
          unit: ingredient.unit.isNotEmpty ? ingredient.unit : 'pcs',
          estimatedPrice: resolution.estimatedPrice,
          minPrice: resolution.minPrice,
          maxPrice: resolution.maxPrice,
          currency: resolution.currency,
          source: resolution.source,
          confidence: resolution.confidence,
          sourceId: resolution.sourceId,
        ),
      );
    }

    if (ingredientCosts.isEmpty) return null;

    final totalCost = ingredientCosts.fold<double>(
      0,
      (runningTotal, item) => runningTotal + item.estimatedPrice,
    );
    final totalMin = ingredientCosts.fold<double>(
      0,
      (runningTotal, item) => runningTotal + item.minPrice,
    );
    final totalMax = ingredientCosts.fold<double>(
      0,
      (runningTotal, item) => runningTotal + item.maxPrice,
    );
    final clock = now ?? DateTime.now();
    final revision = ingredientRevisionFor(resolvedRecipe);
    final resolvedServings = resolvedRecipe.servings <= 0
        ? 1
        : resolvedRecipe.servings;
    final id = sidecarId(
      recipeId: recipeId,
      region: region,
      currency: currency,
      servings: resolvedServings,
      ingredientRevision: revision,
    );

    return RecipeCostSidecar(
      id: id,
      userId: userId,
      recipeId: recipeId,
      region: region,
      currency: currency,
      servings: resolvedServings,
      ingredientRevision: revision,
      totalCost: totalCost,
      totalMin: totalMin,
      totalMax: totalMax,
      pricePerServing: totalCost / resolvedServings,
      priceCount: ingredientCosts.length,
      sources: ingredientCosts
          .map((item) => _sourceName(item.source))
          .toSet()
          .toList(growable: false),
      ingredientCosts: ingredientCosts,
      generatedAt: clock,
      updatedAt: clock,
      expiresAt: clock.add(const Duration(days: 14)),
      sourceJobId: sourceJobId,
      sourceUrl: sourceUrl,
    );
  }

  static String sidecarId({
    required String recipeId,
    required String region,
    required String currency,
    required int servings,
    required String ingredientRevision,
  }) {
    final parts = [
      RegionalPriceIndexService.normalizeIdPart(recipeId),
      RegionalPriceIndexService.normalizeIdPart(region),
      RegionalPriceIndexService.normalizeIdPart(currency),
      servings.toString(),
      ingredientRevision,
    ].where((part) => part.isNotEmpty);
    return parts.join('_');
  }

  static String ingredientRevisionFor(Recipe recipe) {
    final payload = recipe.ingredients.map((ingredient) {
      return {
        'id': ingredient.id,
        'ingredientId': ingredient.ingredientId,
        'name': ingredient.name.trim().toLowerCase(),
        'quantity': ingredient.quantity,
        'unit': ingredient.unit.trim().toLowerCase(),
      };
    }).toList();
    return sha256.convert(utf8.encode(jsonEncode(payload))).toString();
  }

  CollectionReference<Map<String, dynamic>> _collection(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('recipe_cost_sidecars');
  }

  static Map<String, GeneratedIngredientPriceEstimate> _estimateMap(
    Iterable<GeneratedIngredientPriceEstimate> estimates,
  ) {
    return {
      for (final estimate in estimates) estimate.id: estimate,
      for (final estimate in estimates)
        if (estimate.ingredientId.trim().isNotEmpty)
          estimate.ingredientId.trim().toLowerCase(): estimate,
      for (final estimate in estimates)
        estimate.ingredient.trim().toLowerCase(): estimate,
    };
  }

  static GeneratedIngredientPriceEstimate? _matchEstimate(
    Ingredient ingredient,
    Map<String, GeneratedIngredientPriceEstimate> estimates,
  ) {
    final ingredientId = ingredient.ingredientId?.trim().toLowerCase();
    if (ingredientId != null && ingredientId.isNotEmpty) {
      final estimate = estimates[ingredientId];
      if (estimate != null) return estimate;
    }
    return estimates[ingredient.name.trim().toLowerCase()];
  }

  static String _sourceName(IngredientCostSource source) {
    return switch (source) {
      IngredientCostSource.pantryLastPurchase => 'pantry_last_purchase',
      IngredientCostSource.manualShopping => 'manual',
      IngredientCostSource.localIndex => 'local_index',
      IngredientCostSource.regionalIndex => 'regional_index',
      IngredientCostSource.generatedNational => 'generated_national',
    };
  }
}
