import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../domain/entities/recipe.dart';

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
    StateNotifierProvider.family<RecipeAdaptationController, RecipeAdaptationState, String>(
        (ref, recipeId) {
  return RecipeAdaptationController(ref);
});

class RecipeAdaptationController extends StateNotifier<RecipeAdaptationState> {
  RecipeAdaptationController(this.ref) : super(const RecipeAdaptationState());
  final Ref ref;

  Future<void> adapt(Recipe recipe, String goal) async {
    if (state.isAdapting) return;

    state = state.copyWith(isAdapting: true, error: null);

    try {
      final service = ref.read(recipeAdaptationServiceProvider);
      final adapted = await service.adaptRecipe(recipe, goal);
      
      state = state.copyWith(adaptedRecipe: adapted, isAdapting: false);
    } catch (e) {
      state = state.copyWith(isAdapting: false, error: e.toString());
    }
  }

  void reset() {
    state = const RecipeAdaptationState();
  }
}
