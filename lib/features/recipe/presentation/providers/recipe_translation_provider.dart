import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../domain/entities/recipe.dart';

class RecipeTranslationState {
  const RecipeTranslationState({
    this.translatedRecipe,
    this.isTranslating = false,
    this.error,
  });

  final Recipe? translatedRecipe;
  final bool isTranslating;
  final String? error;

  RecipeTranslationState copyWith({
    Recipe? translatedRecipe,
    bool? isTranslating,
    String? error,
  }) {
    return RecipeTranslationState(
      translatedRecipe: translatedRecipe ?? this.translatedRecipe,
      isTranslating: isTranslating ?? this.isTranslating,
      error: error ?? this.error,
    );
  }
}

final recipeTranslationProvider =
    StateNotifierProvider.family<RecipeTranslationController, RecipeTranslationState, String>(
        (ref, recipeId) {
  return RecipeTranslationController(ref);
});

class RecipeTranslationController extends StateNotifier<RecipeTranslationState> {
  RecipeTranslationController(this.ref) : super(const RecipeTranslationState());
  final Ref ref;

  Future<void> translate(Recipe recipe, String targetLanguage) async {
    if (state.isTranslating) return;

    state = state.copyWith(isTranslating: true, error: null);

    try {
      final service = ref.read(recipeTranslationServiceProvider);
      final translated = await service.translateRecipe(recipe, targetLanguage);
      state = state.copyWith(translatedRecipe: translated, isTranslating: false);
    } catch (e) {
      state = state.copyWith(isTranslating: false, error: e.toString());
    }
  }

  void reset() {
    state = const RecipeTranslationState();
  }
}
