import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';
import 'recipe_provider.dart';

const Object _unset = Object();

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
    Object? error = _unset,
  }) {
    return RecipeTranslationState(
      translatedRecipe: translatedRecipe ?? this.translatedRecipe,
      isTranslating: isTranslating ?? this.isTranslating,
      error: identical(error, _unset) ? this.error : error as String?,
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

    try {
      final parentRecipeId = _parentRecipeId(recipe.id);
      final user = ref.read(authStateProvider).value;
      final isAuthor = user != null && recipe.authorId == user.id;

      // 2. Double-check Firestore directly (in case another user translated it recently)
      final doc = await FirebaseFirestore.instance
          .collection('recipes')
          .doc(parentRecipeId)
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
          if (isAuthor) {
            ref
                .read(recipeControllerProvider.notifier)
                .updateRecipe(recipe.copyWith(translations: translations));
          }
          return;
        }
      }

      // 3. Request AI translation
      if (user == null) {
        state = state.copyWith(isTranslating: false, error: 'unauthenticated');
        return;
      }
      if (!isAuthor) {
        final cached = await _readUserTranslation(
          userId: user.id,
          recipe: recipe,
          targetLanguage: targetLanguage,
        );
        if (cached != null) {
          state = state.copyWith(
            translatedRecipe: cached,
            isTranslating: false,
            error: null,
          );
          return;
        }
      }

      final accessStatus = ref
          .read(featureFlagServiceProvider)
          .checkAccess(
            AppFeature.aiRecipeTranslation,
            userTier: user.subscriptionTier,
          );
      if (!accessStatus.isAvailable) {
        state = state.copyWith(
          isTranslating: false,
          error: accessStatus.isGloballyDisabled
              ? 'feature_unavailable'
              : 'tier_locked',
        );
        return;
      }

      final service = ref.read(recipeTranslationServiceProvider);
      final translated = await service.translateRecipe(recipe, targetLanguage);

      state = state.copyWith(
        translatedRecipe: translated,
        isTranslating: false,
        error: null,
      );

      // 4. Cache translation asynchronously; never fail a completed translation
      // if cache persistence hits a transient network/permission error.
      final cacheData = _mapToCache(translated);
      if (isAuthor) {
        final updatedTranslations = Map<String, dynamic>.from(
          recipe.translations,
        );
        updatedTranslations[targetLanguage] = cacheData;
        ref
            .read(recipeControllerProvider.notifier)
            .updateRecipe(recipe.copyWith(translations: updatedTranslations));

        try {
          await FirebaseFirestore.instance
              .collection('recipes')
              .doc(parentRecipeId)
              .update({
                'translations.$targetLanguage': cacheData,
                'visibility': recipe.visibility,
              });
        } catch (_) {}
      } else {
        try {
          await _userTranslationRef(
            userId: user.id,
            recipeId: parentRecipeId,
            targetLanguage: targetLanguage,
          ).set({
            'recipeId': recipe.id,
            'parentRecipeId': parentRecipeId,
            'targetLanguage': targetLanguage,
            'translation': cacheData,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }
    } catch (e) {
      state = state.copyWith(
        isTranslating: false,
        error: formatRecipeTranslationError(e),
      );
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
          id: val['id']?.toString() ?? fallback.id,
          name: val['name']?.toString() ?? fallback.name,
          displayName: val['displayName']?.toString() ?? fallback.displayName,
          quantity: val['quantity'] is num
              ? (val['quantity'] as num).toDouble()
              : fallback.quantity,
          unit: val['unit']?.toString() ?? fallback.unit,
          note: val['note']?.toString() ?? fallback.note,
          ingredientId:
              val['ingredientId']?.toString() ?? fallback.ingredientId,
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
          index: val['index'] is num ? (val['index'] as num).toInt() : i,
          instruction: val['instruction']?.toString() ?? fallback.instruction,
          timers: _intListFrom(val['timers']) ?? fallback.timers,
          videoTimestamp: val['videoTimestamp'] is num
              ? (val['videoTimestamp'] as num).toInt()
              : fallback.videoTimestamp,
          imageUrls: _stringListFrom(val['imageUrls']) ?? fallback.imageUrls,
          videoUrls: _stringListFrom(val['videoUrls']) ?? fallback.videoUrls,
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
              'id': i.id,
              'name': i.name,
              'displayName': i.displayName,
              'quantity': i.quantity,
              'unit': i.unit,
              'note': i.note,
              'ingredientId': i.ingredientId,
            },
          )
          .toList(),
      'steps': recipe.steps
          .map(
            (s) => {
              'index': s.index,
              'instruction': s.instruction,
              'timers': s.timers,
              'imageUrls': s.imageUrls,
              'videoUrls': s.videoUrls,
              'videoTimestamp': s.videoTimestamp,
            },
          )
          .toList(),
    };
  }

  List<int>? _intListFrom(dynamic raw) {
    if (raw is! List) return null;
    return raw
        .map((value) {
          if (value is num) return value.toInt();
          return int.tryParse(value.toString());
        })
        .whereType<int>()
        .where((value) => value > 0)
        .toList();
  }

  List<String>? _stringListFrom(dynamic raw) {
    if (raw is! List) return null;
    return raw.map((value) => value.toString()).toList();
  }

  String _parentRecipeId(String id) =>
      id.contains('_var_') ? id.split('_var_').first : id;

  String _cacheDocId(String recipeId, String targetLanguage) {
    final safeLanguage = targetLanguage.replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );
    return '${_parentRecipeId(recipeId)}_$safeLanguage';
  }

  DocumentReference<Map<String, dynamic>> _userTranslationRef({
    required String userId,
    required String recipeId,
    required String targetLanguage,
  }) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('recipe_translations')
        .doc(_cacheDocId(recipeId, targetLanguage));
  }

  Future<Recipe?> _readUserTranslation({
    required String userId,
    required Recipe recipe,
    required String targetLanguage,
  }) async {
    final doc = await _userTranslationRef(
      userId: userId,
      recipeId: recipe.id,
      targetLanguage: targetLanguage,
    ).get();
    final data = doc.data();
    final translation = data?['translation'];
    if (!doc.exists || translation is! Map) return null;

    return _mapFromCache(Map<String, dynamic>.from(translation), recipe);
  }

  void reset() {
    state = const RecipeTranslationState();
  }
}

/// Maps raw translation/Gemini errors into clear, non-misleading messages.
String formatRecipeTranslationError(Object error) {
  final raw = error.toString().trim();
  final lower = raw.toLowerCase();
  if (lower.contains('prepayment') ||
      lower.contains('credits are depleted') ||
      lower.contains('ai studio') ||
      lower.contains('resource_exhausted') ||
      lower.contains('quota') ||
      lower.contains('billing') ||
      lower.contains('429')) {
    return 'AI translation service is temporarily unavailable. Please try again later.';
  }
  return raw;
}
