import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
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
    StateNotifierProvider.family<
      RecipeTranslationController,
      RecipeTranslationState,
      String
    >((ref, recipeId) {
      return RecipeTranslationController(ref);
    });

class RecipeTranslationController
    extends StateNotifier<RecipeTranslationState> {
  RecipeTranslationController(this.ref) : super(const RecipeTranslationState());
  final Ref ref;

  Future<void> translate(Recipe recipe, String targetLanguage) async {
    if (state.isTranslating) return;

    // 1. Check local object cache
    if (recipe.translations.containsKey(targetLanguage)) {
      final cached =
          recipe.translations[targetLanguage] as Map<String, dynamic>;
      final translated = _mapFromCache(cached, recipe);
      state = state.copyWith(
        translatedRecipe: translated,
        isTranslating: false,
      );
      return;
    }

    state = state.copyWith(isTranslating: true, error: null);

    AiCreditSpend? creditSpend;
    try {
      // 2. Double-check Firestore directly (in case another user translated it recently)
      final doc = await FirebaseFirestore.instance
          .collection('recipes')
          .doc(recipe.id)
          .get();
      final freshData = doc.data();
      if (freshData != null) {
        final translations = Map<String, dynamic>.from(
          freshData['translations'] ?? {},
        );
        if (translations.containsKey(targetLanguage)) {
          final cached = translations[targetLanguage] as Map<String, dynamic>;
          final translated = _mapFromCache(cached, recipe);

          // Update local state and the global recipe controller
          state = state.copyWith(
            translatedRecipe: translated,
            isTranslating: false,
          );
          ref
              .read(recipeControllerProvider.notifier)
              .updateRecipe(recipe.copyWith(translations: translations));
          return;
        }
      }

      // 3. Request AI translation
      final user = ref.read(authStateProvider).value;
      if (user == null) {
        state = state.copyWith(isTranslating: false, error: 'unauthenticated');
        return;
      }

      final creditResult = await ref
          .read(aiCreditServiceProvider)
          .spend(
            user: user,
            action: AiCreditAction.recipeTranslation,
            sourceId: 'recipe_translation_${recipe.id}_$targetLanguage',
          );
      if (!creditResult.allowed) {
        state = state.copyWith(
          isTranslating: false,
          error: creditResult.reason?.code ?? 'unknown',
        );
        return;
      }
      creditSpend = creditResult.spend;

      final service = ref.read(recipeTranslationServiceProvider);
      final translated = await service.translateRecipe(recipe, targetLanguage);

      // 4. Save to Firestore using dot notation to avoid overwriting other languages
      final cacheData = _mapToCache(translated);
      await FirebaseFirestore.instance
          .collection('recipes')
          .doc(recipe.id)
          .update({'translations.$targetLanguage': cacheData});

      state = state.copyWith(
        translatedRecipe: translated,
        isTranslating: false,
      );

      // Update local recipe controller state to reflect the new translation
      final updatedTranslations = Map<String, dynamic>.from(
        recipe.translations,
      );
      updatedTranslations[targetLanguage] = cacheData;
      ref
          .read(recipeControllerProvider.notifier)
          .updateRecipe(recipe.copyWith(translations: updatedTranslations));
    } catch (e) {
      await ref.read(aiCreditServiceProvider).refund(creditSpend);
      state = state.copyWith(isTranslating: false, error: e.toString());
    }
  }

  Recipe _mapFromCache(Map<String, dynamic> data, Recipe original) {
    return original.copyWith(
      title: data['title'] ?? original.title,
      description: data['description'] ?? original.description,
      ingredients: (data['ingredients'] as List? ?? []).asMap().entries.map((
        e,
      ) {
        final i = e.key;
        final val = e.value as Map;
        if (i >= original.ingredients.length) {
          return original.ingredients.last; // Should not happen
        }
        final fallback = original.ingredients[i];
        return Ingredient(
          id: fallback.id,
          name: val['name']?.toString() ?? fallback.name,
          displayName: val['displayName']?.toString() ?? fallback.displayName,
          quantity: fallback.quantity,
          unit: fallback.unit,
          note: val['note']?.toString() ?? fallback.note,
        );
      }).toList(),
      steps: (data['steps'] as List? ?? []).asMap().entries.map((e) {
        final i = e.key;
        final val = e.value as Map;
        if (i >= original.steps.length) {
          return original.steps.last; // Should not happen
        }
        final fallback = original.steps[i];
        return Step(
          index: i,
          instruction: val['instruction']?.toString() ?? fallback.instruction,
          timers: fallback.timers,
          videoTimestamp: fallback.videoTimestamp,
          imageUrls: fallback.imageUrls,
          videoUrl: fallback.videoUrl,
        );
      }).toList(),
    );
  }

  Map<String, dynamic> _mapToCache(Recipe recipe) {
    return {
      'title': recipe.title,
      'description': recipe.description,
      'ingredients': recipe.ingredients
          .map(
            (i) => {
              'name': i.name,
              'displayName': i.displayName,
              'note': i.note,
            },
          )
          .toList(),
      'steps': recipe.steps.map((s) => {'instruction': s.instruction}).toList(),
    };
  }

  void reset() {
    state = const RecipeTranslationState();
  }
}
