import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/recipe_price_estimator_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/recipe.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../pantry/domain/services/pantry_canonical.dart';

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

  static double getRatio({required String fromRegion, required String toRegion}) {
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
  });

  final double totalCost;
  final String currency;
  final int priceCount;
  final bool isAiEstimated;
  final bool isLoading;
  final String? error;

  RecipeCostState copyWith({
    double? totalCost,
    String? currency,
    int? priceCount,
    bool? isAiEstimated,
    bool? isLoading,
    String? error,
  }) {
    return RecipeCostState(
      totalCost: totalCost ?? this.totalCost,
      currency: currency ?? this.currency,
      priceCount: priceCount ?? this.priceCount,
      isAiEstimated: isAiEstimated ?? this.isAiEstimated,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

final recipeCostProvider = StateNotifierProvider.family<RecipeCostController, RecipeCostState, Recipe>((ref, recipe) {
  return RecipeCostController(ref, recipe);
});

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
      final List<String> missingPriceIngredients = [];

      for (final ing in recipe.ingredients) {
        final canonicalId = PantryCanonicalIds.localFromDisplayName(ing.name);
        final line = pantryLines.cast<PantryLine?>().firstWhere((l) => l?.id == canonicalId, orElse: () => null);

        if (line != null &&
            line.lastPurchasePrice != null &&
            line.quantityValue > 0) {
          // Basic unit normalization within same family (g/kg, ml/l)
          double recipeQty = ing.quantity;
          final recipeUnit = ing.unit.toLowerCase();
          final pantryUnit = line.quantityUnit.toLowerCase();

          if (recipeUnit != pantryUnit) {
            if (recipeUnit == 'g' && pantryUnit == 'kg') {
              recipeQty /= 1000;
            } else if (recipeUnit == 'kg' && pantryUnit == 'g') {
              recipeQty *= 1000;
            } else if (recipeUnit == 'ml' && pantryUnit == 'l') {
              recipeQty /= 1000;
            } else if (recipeUnit == 'l' && pantryUnit == 'ml') {
              recipeQty *= 1000;
            }
          }

          total += (line.lastPurchasePrice! / line.quantityValue) * recipeQty;
          currency = line.currency;
          count++;
        } else {
          missingPriceIngredients.add(ing.name);
        }
      }

      if (missingPriceIngredients.isNotEmpty) {
        final user = ref.read(authStateProvider).value;
        final profile = user != null ? await ref.read(userProfileProvider(user.id).future) : null;
        final userRegion = profile?.location ?? 'Indonesia';
        final currencyCode = profile?.location == 'USA' ? 'USD' : 'IDR'; // Better currency logic needed

        final List<IngredientPriceEstimate> estimates = await _fetchEstimates(missingPriceIngredients, userRegion, currencyCode);
        
        final ratio = recipe.originRegion != null 
            ? RegionalPPPService.getRatio(fromRegion: recipe.originRegion!, toRegion: userRegion)
            : 1.0;

        for (final est in estimates) {
          // Find matching ingredient in recipe to get its quantity
          final ing = recipe.ingredients.firstWhere((i) => i.name.toLowerCase().contains(est.name.toLowerCase()) || est.name.toLowerCase().contains(i.name.toLowerCase()), orElse: () => recipe.ingredients.firstWhere((i) => missingPriceIngredients.contains(i.name)));
          
          total += (est.price * ratio) * ing.quantity;
          anyAi = true;
          count++;
        }
      }

      state = state.copyWith(
        totalCost: total,
        currency: currency,
        priceCount: count,
        isAiEstimated: anyAi,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<List<IngredientPriceEstimate>> _fetchEstimates(List<String> ingredients, String location, String currency) async {
    final List<IngredientPriceEstimate> results = [];
    final List<String> toFetchFromAi = [];

    final coll = FirebaseFirestore.instance.collection('ingredient_prices');

    for (final name in ingredients) {
      final normalized = name.toLowerCase().trim();
      final docId = '${normalized}_$location'.replaceAll(' ', '_');
      
      final doc = await coll.doc(docId).get();
      if (doc.exists) {
        final data = doc.data()!;
        final updatedAt = (data['updatedAt'] as Timestamp).toDate();
        if (DateTime.now().difference(updatedAt).inDays < 30) {
          results.add(IngredientPriceEstimate(
            name: name,
            price: (data['price'] as num).toDouble(),
            unit: data['unit'],
            currency: data['currency'],
          ));
          continue;
        }
      }
      toFetchFromAi.add(name);
    }

    if (toFetchFromAi.isNotEmpty) {
      final aiEstimates = await ref.read(recipePriceEstimatorServiceProvider).estimatePrices(
        ingredients: toFetchFromAi,
        location: location,
        currency: currency,
      );

      for (final est in aiEstimates) {
        results.add(est);
        
        // Cache in Firestore
        final docId = '${est.name.toLowerCase().trim()}_$location'.replaceAll(' ', '_');
        await coll.doc(docId).set({
          'ingredient': est.name,
          'region': location,
          'price': est.price,
          'unit': est.unit,
          'currency': est.currency,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    return results;
  }
}
