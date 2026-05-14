import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';
import 'recipe_provider.dart';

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

    // Check Firestore Cache First
    if (recipe.translations.containsKey(targetLanguage)) {
      final cached = recipe.translations[targetLanguage] as Map<String, dynamic>;
      final translated = _mapFromCache(cached, recipe);
      state = state.copyWith(translatedRecipe: translated, isTranslating: false);
      return;
    }

    state = state.copyWith(isTranslating: true, error: null);

    try {
      final service = ref.read(recipeTranslationServiceProvider);
      final translated = await service.translateRecipe(recipe, targetLanguage);
      
      // Save to Firestore
      final cacheData = _mapToCache(translated);
      final updatedTranslations = Map<String, dynamic>.from(recipe.translations);
      updatedTranslations[targetLanguage] = cacheData;
      
      await FirebaseFirestore.instance.collection('recipes').doc(recipe.id).update({
        'translations': updatedTranslations,
      });
      
      state = state.copyWith(translatedRecipe: translated, isTranslating: false);
      
      // Update local recipe controller state to avoid re-fetch
      final controller = ref.read(recipeControllerProvider.notifier);
      controller.updateRecipe(recipe.copyWith(translations: updatedTranslations));
      
    } catch (e) {
      state = state.copyWith(isTranslating: false, error: e.toString());
    }
  }

  Recipe _mapFromCache(Map<String, dynamic> data, Recipe original) {
    return original.copyWith(
      title: data['title'] ?? original.title,
      description: data['description'] ?? original.description,
      ingredients: (data['ingredients'] as List? ?? []).asMap().entries.map((e) {
        final i = e.key;
        final val = e.value as Map;
        final fallback = original.ingredients[i];
        return Ingredient(
          id: fallback.id,
          name: val['name'] ?? fallback.name,
          displayName: val['displayName'] ?? fallback.displayName,
          quantity: fallback.quantity,
          unit: fallback.unit,
        );
      }).toList(),
      steps: (data['steps'] as List? ?? []).asMap().entries.map((e) {
        final i = e.key;
        final val = e.value as Map;
        final fallback = original.steps[i];
        return Step(
          index: i,
          instruction: val['instruction'] ?? fallback.instruction,
          duration: fallback.duration,
          videoTimestamp: fallback.videoTimestamp,
          imageUrl: fallback.imageUrl,
          videoUrl: fallback.videoUrl,
        );
      }).toList(),
    );
  }

  Map<String, dynamic> _mapToCache(Recipe recipe) {
    return {
      'title': recipe.title,
      'description': recipe.description,
      'ingredients': recipe.ingredients.map((i) => {
        'name': i.name,
        'displayName': i.displayName,
      }).toList(),
      'steps': recipe.steps.map((s) => {
        'instruction': s.instruction,
      }).toList(),
    };
  }

  void reset() {
    state = const RecipeTranslationState();
  }
}
