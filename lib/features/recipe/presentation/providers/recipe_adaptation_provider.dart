import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/recipe.dart';
import '../../data/models/recipe_model.dart';

class RecipeAdaptationState {
  const RecipeAdaptationState({
    this.adaptedRecipe,
    this.isAdapting = false,
    this.error,
  });

  final Recipe? adaptedRecipe;
  final bool isAdapting;
  final String? error;

  RecipeAdaptationState copyWith({
    Recipe? adaptedRecipe,
    bool? isAdapting,
    String? error,
  }) {
    return RecipeAdaptationState(
      adaptedRecipe: adaptedRecipe ?? this.adaptedRecipe,
      isAdapting: isAdapting ?? this.isAdapting,
      error: error ?? this.error,
    );
  }
}

final recipeAdaptationProvider =
    StateNotifierProvider.family<
      RecipeAdaptationController,
      RecipeAdaptationState,
      String
    >((ref, recipeId) {
      return RecipeAdaptationController(ref, recipeId);
    });

class RecipeAdaptationController extends StateNotifier<RecipeAdaptationState> {
  RecipeAdaptationController(this.ref, this.recipeId)
    : super(const RecipeAdaptationState());
  final Ref ref;
  final String recipeId;

  Future<void> adapt(Recipe recipe, String goal) async {
    if (state.isAdapting) return;

    // Normalize predefined goals for consistency as keys
    String normalizedKey = goal;
    final lowerGoal = goal.toLowerCase();
    if (lowerGoal.contains('halal')) {
      normalizedKey = 'halal';
    } else if (lowerGoal.contains('vegan')) {
      normalizedKey = 'vegan';
    } else if (lowerGoal.contains('calorie') || lowerGoal.contains('low cal')) {
      normalizedKey = 'low_cal';
    } else if (lowerGoal.contains('budget') || lowerGoal.contains('cheap')) {
      normalizedKey = 'budget';
    }

    // Check if variation already exists
    if (recipe.variations.containsKey(normalizedKey)) {
      state = state.copyWith(
        adaptedRecipe: recipe.variations[normalizedKey],
        isAdapting: false,
        error: null,
      );
      return;
    }

    state = state.copyWith(isAdapting: true, error: null);

    AiCreditSpend? creditSpend;
    try {
      final user = ref.read(authStateProvider).value;
      if (user == null) {
        state = state.copyWith(isAdapting: false, error: 'unauthenticated');
        return;
      }

      final creditResult = await ref
          .read(aiCreditServiceProvider)
          .spend(
            user: user,
            action: AiCreditAction.recipeAdaptation,
            sourceId: 'recipe_adaptation_${recipe.id}_$normalizedKey',
          );
      if (!creditResult.allowed) {
        state = state.copyWith(
          isAdapting: false,
          error: creditResult.reason?.code ?? 'unknown',
        );
        return;
      }
      creditSpend = creditResult.spend;

      final service = ref.read(recipeAdaptationServiceProvider);
      final adapted = await service.adaptRecipe(recipe, goal);

      // Save the new variation back to Firestore to the parent recipe
      final parentDoc = FirebaseFirestore.instance
          .collection('recipes')
          .doc(recipeId);

      // We need to convert the new variation (Recipe) to a Map
      // Using RecipeModel to reuse the toMap logic
      final varModel = RecipeModel(
        id: adapted.id,
        title: adapted.title,
        description: adapted.description,
        ingredients: adapted.ingredients,
        steps: adapted.steps,
        authorId: adapted.authorId,
        createdAt: adapted.createdAt,
        servings: adapted.servings,
        sourceType: adapted.sourceType,
        originalLanguage: adapted.originalLanguage,
      );

      await parentDoc.update({
        'variations.$normalizedKey': varModel.toMap(includeSearchIndex: false),
      });

      state = state.copyWith(adaptedRecipe: adapted, isAdapting: false);
    } catch (e) {
      await ref.read(aiCreditServiceProvider).refund(creditSpend);
      state = state.copyWith(isAdapting: false, error: e.toString());
    }
  }

  void selectVariation(Recipe variation) {
    state = state.copyWith(
      adaptedRecipe: variation,
      isAdapting: false,
      error: null,
    );
  }

  void reset() {
    state = const RecipeAdaptationState();
  }
}
