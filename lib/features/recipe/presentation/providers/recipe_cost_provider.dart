import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/recipe_price_estimator_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../shared/utils/unit_converter.dart';
import 'package:flutter/foundation.dart';

class RegionalPPPService {
  static const Map<String, double> regionMultipliers = {
    'Indonesia': 0.3,
    'USA': 1.0,
    'UK': 0.85,
    'Europe': 0.8,
    'Japan': 0.9,
    'India': 0.25,
    'Mexico': 0.4,
  };

  static double getRatio({
    required String fromRegion,
    required String toRegion,
  }) {
    final from = regionMultipliers[fromRegion] ?? 1.0;
    final to = regionMultipliers[toRegion] ?? 1.0;
    return to / from;
  }
}

class RecipeCostState {
  const RecipeCostState({
    this.totalCost = 0,
    this.currency = 'IDR',
    this.priceCount = 0,
    this.isAiEstimated = false,
    this.isLoading = false,
    this.error,
    this.ingredientCosts = const {},
  });

  final double totalCost;
  final String currency;
  final int priceCount;
  final bool isAiEstimated;
  final bool isLoading;
  final String? error;
  final Map<String, double> ingredientCosts;

  RecipeCostState copyWith({
    double? totalCost,
    String? currency,
    int? priceCount,
    bool? isAiEstimated,
    bool? isLoading,
    String? error,
    Map<String, double>? ingredientCosts,
  }) {
    return RecipeCostState(
      totalCost: totalCost ?? this.totalCost,
      currency: currency ?? this.currency,
      priceCount: priceCount ?? this.priceCount,
      isAiEstimated: isAiEstimated ?? this.isAiEstimated,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      ingredientCosts: ingredientCosts ?? this.ingredientCosts,
    );
  }
}

final recipeCostProvider =
    StateNotifierProvider.family<RecipeCostController, RecipeCostState, Recipe>(
      (ref, recipe) {
        return RecipeCostController(ref, recipe);
      },
    );

class RecipeCostController extends StateNotifier<RecipeCostState> {
  RecipeCostController(this.ref, this.recipe) : super(const RecipeCostState()) {
    calculate();
  }

  final Ref ref;
  final Recipe recipe;

  Future<void> calculate() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final pantryLines = await ref.read(pantryLinesProvider.future);
      double total = 0;
      int count = 0;
      String currency = 'IDR';
      bool anyAi = false;
      final List<Ingredient> missingPriceIngredients = [];
      final Map<String, double> ingredientCosts = {};

      for (final ing in recipe.ingredients) {
        final ingredientId = PantryIngredientIds.localFromDisplayName(ing.name);
        final line = pantryLines.cast<PantryLine?>().firstWhere(
          (l) => l?.id == ingredientId,
          orElse: () => null,
        );

        if (line != null &&
            line.lastPurchasePrice != null &&
            line.quantityValue > 0) {
          double recipeQty = ing.quantity;
          final recipeUnit = ing.unit.toLowerCase();
          final pantryUnit = line.quantityUnit.toLowerCase();

          final convertedQty = UnitConverter.convert(
            recipeQty,
            recipeUnit,
            pantryUnit,
          );
          if (convertedQty != null) {
            recipeQty = convertedQty;
          }

          final ingCost =
              (line.lastPurchasePrice! / line.quantityValue) * recipeQty;
          total += ingCost;
          ingredientCosts[ing.id] = ingCost;
          currency = line.currency;
          count++;
        } else {
          missingPriceIngredients.add(ing);
        }
      }

      if (missingPriceIngredients.isNotEmpty) {
        final personalization =
            ref.read(personalizationProvider).asData?.value ??
            UserPersonalization.empty();
        final userRegion = personalization.region;
        final currencyCode = personalization.currency;

        final List<IngredientPriceEstimate> estimates = await _fetchEstimates(
          missingPriceIngredients,
          userRegion,
          currencyCode,
        );

        for (final est in estimates) {
          // Find matching ingredient in recipe to get its quantity
          final ing = recipe.ingredients.firstWhere(
            (i) =>
                i.name.toLowerCase().contains(est.name.toLowerCase()) ||
                est.name.toLowerCase().contains(i.name.toLowerCase()),
            orElse: () => recipe.ingredients.firstWhere(
              (i) =>
                  missingPriceIngredients.any((missing) => missing.id == i.id),
            ),
          );

          final ingCost = _costForEstimate(est, ing);
          if (ingCost == null) continue;
          total += ingCost;
          ingredientCosts[ing.id] = ingCost;
          currency = est.currency;
          anyAi = anyAi || est.kind == IngredientPriceKind.exactQuantity;
          count++;
        }
      }

      state = state.copyWith(
        totalCost: total,
        currency: currency,
        priceCount: count,
        isAiEstimated: anyAi,
        isLoading: false,
        ingredientCosts: ingredientCosts,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<List<IngredientPriceEstimate>> _fetchEstimates(
    List<Ingredient> ingredients,
    String location,
    String currency,
  ) async {
    final List<IngredientPriceEstimate> results = [];
    final List<IngredientPriceRequest> toFetchFromAi = [];

    final personalization =
        ref.read(personalizationProvider).value ?? UserPersonalization.empty();
    final city = personalization.city;

    final coll = FirebaseFirestore.instance.collection('ingredient_prices');

    for (final ingredient in ingredients) {
      final name = ingredient.name;
      final ingredientId = PantryIngredientIds.localFromDisplayName(name);

      // 1. Try granular match (Region + City)
      String? bestDocId;
      if (city != null && city.isNotEmpty) {
        final granularId =
            '${ingredientId}_${location}_${city.toLowerCase().replaceAll(' ', '_')}';
        bestDocId = granularId;
      }

      // 2. Fallback to Region match
      final regionalId = '${ingredientId}_$location';
      final checkedDocIds = [?bestDocId, regionalId];

      try {
        DocumentSnapshot<Map<String, dynamic>>? doc;
        if (bestDocId != null) {
          doc = await coll.doc(bestDocId).get();
        }

        if (doc == null || !doc.exists) {
          doc = await coll.doc(regionalId).get();
        }

        if (doc.exists) {
          final data = doc.data()!;
          final updatedAtVal = data['updatedAt'];
          final priceVal = data['price'];

          DateTime? updatedAt;
          if (updatedAtVal is Timestamp) {
            updatedAt = updatedAtVal.toDate();
          } else if (updatedAtVal is String) {
            updatedAt = DateTime.tryParse(updatedAtVal);
          }

          final double? price = priceVal is num
              ? priceVal.toDouble()
              : (priceVal is String ? double.tryParse(priceVal) : null);

          if (price != null) {
            // Default to now if timestamp is missing so we use the cached price
            final resolvedUpdatedAt = updatedAt ?? DateTime.now();
            if (DateTime.now().difference(resolvedUpdatedAt).inDays < 30) {
              results.add(
                IngredientPriceEstimate.unitPrice(
                  name: name,
                  price: price,
                  quantity: _cacheUnitQuantity(data['unit']?.toString()),
                  unit: _cacheUnitName(data['unit']?.toString()),
                  currency: data['currency']?.toString() ?? 'IDR',
                ),
              );
              continue;
            }
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print(
            'Error checking Firestore cache for ${checkedDocIds.join(', ')}: $e',
          );
        }
      }
      toFetchFromAi.add(
        IngredientPriceRequest(
          name: name,
          quantity: ingredient.quantity > 0 ? ingredient.quantity : 1,
          unit: ingredient.unit.isNotEmpty ? ingredient.unit : 'pcs',
        ),
      );
    }

    if (toFetchFromAi.isNotEmpty) {
      final user = ref.read(authStateProvider).value;
      if (user == null) return results;

      final creditResult = await ref
          .read(aiCreditServiceProvider)
          .spend(
            user: user,
            action: AiCreditAction.recipePriceEstimate,
            sourceId: 'recipe_cost_${recipe.id}_$location',
          );

      if (!creditResult.allowed) return results;

      final aiEstimates = await ref
          .read(recipePriceEstimatorServiceProvider)
          .estimatePrices(
            ingredients: toFetchFromAi,
            location: location,
            currency: currency,
            servings: recipe.servings,
          );

      if (aiEstimates.isEmpty) {
        await ref.read(aiCreditServiceProvider).refund(creditResult.spend);
      }

      for (final est in aiEstimates) {
        results.add(est);
      }
    }

    return results;
  }

  double? _costForEstimate(IngredientPriceEstimate estimate, Ingredient ing) {
    if (estimate.price <= 0) return null;
    if (estimate.kind == IngredientPriceKind.exactQuantity) {
      return estimate.price;
    }

    final estimateQuantity = estimate.quantity <= 0 ? 1.0 : estimate.quantity;
    final estimateUnit = estimate.unit.toLowerCase().trim();
    final recipeUnit = ing.unit.toLowerCase().trim();
    final convertedRecipeQuantity = UnitConverter.convert(
      ing.quantity > 0 ? ing.quantity : 1,
      recipeUnit.isNotEmpty ? recipeUnit : 'pcs',
      estimateUnit.isNotEmpty ? estimateUnit : 'pcs',
    );

    if (convertedRecipeQuantity == null) return estimate.price;
    return estimate.price * (convertedRecipeQuantity / estimateQuantity);
  }

  double _cacheUnitQuantity(String? rawUnit) {
    final raw = rawUnit?.trim() ?? '';
    final match = RegExp(r'^(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]+)$').firstMatch(raw);
    if (match == null) return 1;
    return double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 1;
  }

  String _cacheUnitName(String? rawUnit) {
    final raw = rawUnit?.trim() ?? '';
    final match = RegExp(r'^(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]+)$').firstMatch(raw);
    if (match == null) return raw.isEmpty ? 'pcs' : raw;
    return match.group(2) ?? 'pcs';
  }
}
