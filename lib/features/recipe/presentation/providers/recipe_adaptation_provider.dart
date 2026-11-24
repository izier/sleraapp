import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/services/public_variation_service.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/services/variation_goal_catalog.dart';
import '../../data/models/recipe_model.dart';
import 'recipe_provider.dart';

const Object _unset = Object();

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
    Object? error = _unset,
  }) {
    return RecipeAdaptationState(
      adaptedRecipe: adaptedRecipe ?? this.adaptedRecipe,
      isAdapting: isAdapting ?? this.isAdapting,
      error: identical(error, _unset) ? this.error : error as String?,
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

  Future<void> adapt(
    Recipe recipe,
    String goal, {
    String? goalKey,
    String? visibility,
  }) async {
    if (state.isAdapting) return;

    final isVariationDerived =
        recipe.sourceType == 'variation' ||
        (recipe.parentRecipeId != null && recipe.parentRecipeId!.isNotEmpty) ||
        (recipe.inspiredByRecipeId != null &&
            recipe.inspiredByRecipeId!.isNotEmpty) ||
        recipe.variationKind != null;

    if (isVariationDerived) {
      state = state.copyWith(
        isAdapting: false,
        error: 'variation_ception_blocked',
      );
      return;
    }

    final normalizedKey = goalKey ?? normalizedVariationGoalKey(goal);
    final variationKind = isTemplateVariationGoal(normalizedKey)
        ? 'template'
        : 'custom';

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
      final parentRecipeId = _parentRecipeId(
        recipe.id.isNotEmpty ? recipe.id : recipeId,
      );
      final publicRecipe = recipe.visibility == 'public';
      final resolvedVisibility =
          (visibility == 'public' || visibility == 'private')
          ? visibility!
          : (publicRecipe ? 'public' : 'private');
      final publishPublicly = publicRecipe && resolvedVisibility == 'public';
      if (publishPublicly && variationKind == 'template') {
        final publicVariation = await _readPublicVariation(
          parentRecipeId: parentRecipeId,
          goalKey: normalizedKey,
        );
        if (publicVariation != null) {
          state = state.copyWith(
            adaptedRecipe: publicVariation,
            isAdapting: false,
            error: null,
          );
          return;
        }
      }

      final isAuthor = recipe.authorId == user.id;
      if (!isAuthor && !publishPublicly && variationKind == 'template') {
        final cached = await _readUserAdaptation(
          userId: user.id,
          recipeId: parentRecipeId,
          key: normalizedKey,
        );
        if (cached != null) {
          state = state.copyWith(
            adaptedRecipe: cached,
            isAdapting: false,
            error: null,
          );
          return;
        }
      }

      final accessStatus = ref
          .read(featureFlagServiceProvider)
          .checkAccess(
            AppFeature.aiRecipeAdaptation,
            userTier: user.subscriptionTier,
          );
      if (!accessStatus.isAvailable) {
        state = state.copyWith(
          isAdapting: false,
          error: accessStatus.isGloballyDisabled
              ? 'feature_unavailable'
              : 'tier_locked',
        );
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

      if (variationKind == 'custom') {
        final userOwnedAdapted = adapted.copyWith(
          authorId: user.id,
          sourceType: 'manual',
          parentRecipeId: null,
          variationKind: 'custom',
          goalKey: normalizedKey,
          generatedGoalSummary: goal,
          inspiredByRecipeId: parentRecipeId,
          inspiredByVariationRequest: goal,
          visibility: resolvedVisibility,
          createdAt: DateTime.now(),
        );

        final createdId = await ref.read(createRecipeProvider)(
          userOwnedAdapted,
        );
        final finalAdapted = userOwnedAdapted.copyWith(id: createdId);

        ref.invalidate(userRecipesProvider(user.id));

        state = state.copyWith(adaptedRecipe: finalAdapted, isAdapting: false);
        return;
      }

      final cacheData = RecipeModel.fromRecipe(
        adapted,
      ).toMap(includeSearchIndex: false);

      if (publishPublicly) {
        final published = await ref
            .read(publicVariationServiceProvider)
            .publishVariation(
              parentRecipe: recipe,
              variation: adapted.copyWith(
                parentRecipeId: parentRecipeId,
                variationKind: variationKind,
                goalKey: normalizedKey,
                generatedGoalSummary: goal,
                relationshipGrade:
                    adapted.relationshipGrade ??
                    (variationKind == 'template'
                        ? 'template_variation'
                        : 'custom_variation'),
                relationshipReason: adapted.relationshipReason,
                inspiredByVariationRequest:
                    adapted.relationshipGrade == 'new_recipe_candidate'
                    ? goal
                    : null,
              ),
              goal: goal,
              goalKey: normalizedKey,
              variationKind: variationKind,
            );
        state = state.copyWith(adaptedRecipe: published, isAdapting: false);
        return;
      }

      if (isAuthor) {
        // Authors can cache canonical variations on their own recipe document.
        await FirebaseFirestore.instance
            .collection('recipes')
            .doc(parentRecipeId)
            .update({
              'variations.$normalizedKey': cacheData,
              'visibility': recipe.visibility,
            });
      } else {
        // Viewers keep personal AI artifacts under their private user tree.
        await _userAdaptationRef(
          userId: user.id,
          recipeId: parentRecipeId,
          key: normalizedKey,
        ).set({
          'recipeId': recipe.id,
          'parentRecipeId': parentRecipeId,
          'key': normalizedKey,
          'goal': goal,
          'recipe': cacheData,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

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

  String _parentRecipeId(String id) =>
      id.contains('_var_') ? id.split('_var_').first : id;

  String _cacheDocId(String recipeId, String key) {
    final safeKey = key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return '${_parentRecipeId(recipeId)}_$safeKey';
  }

  DocumentReference<Map<String, dynamic>> _userAdaptationRef({
    required String userId,
    required String recipeId,
    required String key,
  }) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('recipe_adaptations')
        .doc(_cacheDocId(recipeId, key));
  }

  Future<Recipe?> _readUserAdaptation({
    required String userId,
    required String recipeId,
    required String key,
  }) async {
    final doc = await _userAdaptationRef(
      userId: userId,
      recipeId: recipeId,
      key: key,
    ).get();
    final data = doc.data();
    final recipeData = data?['recipe'];
    if (!doc.exists || recipeData is! Map) return null;

    return RecipeModel.fromMap(recipeId, Map<String, dynamic>.from(recipeData));
  }

  Future<Recipe?> _readPublicVariation({
    required String parentRecipeId,
    required String goalKey,
  }) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('recipes')
        .where('parentRecipeId', isEqualTo: parentRecipeId)
        .where('sourceType', isEqualTo: 'variation')
        .where('visibility', isEqualTo: 'public')
        .where('variationKind', isEqualTo: 'template')
        .where('goalKey', isEqualTo: goalKey)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return RecipeModel.fromMap(doc.id, doc.data());
  }
}

String normalizedVariationGoalKey(String goal) {
  return VariationGoalCatalog.normalizedGoalKey(goal);
}

bool isTemplateVariationGoal(String goalKey) {
  return VariationGoalCatalog.isTemplateGoalKey(goalKey);
}
