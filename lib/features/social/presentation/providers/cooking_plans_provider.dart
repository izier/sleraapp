import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../../../core/utils/logger.dart';
import '../../../meal_planning/data/models/meal_plan_entry_model.dart';
import '../../../meal_planning/domain/entities/meal_plan_entry.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';

class PlannedRecipe {
  PlannedRecipe({required this.recipe, required this.plan});
  final Recipe recipe;
  final MealPlanEntry plan;

  String get type => plan.type;
  DateTime get plannedAt => plan.plannedAt;
  int get servings => plan.servings;
  DateTime? get plannedFor => plan.plannedFor;
  bool get leftoversPlanned => plan.leftoversPlanned;
  int get leftoverServings => plan.leftoverServings;
}

/// Safely fetches and hydrates a recipe referenced by a plan or bookmark.
///
/// Exposed for unit testing stream resilience when individual recipe documents
/// are deleted or transition to restricted visibility.
Future<Recipe?> safeFetchHydratedRecipe(
  FirebaseFirestore firestore, {
  required String recipeId,
  required String userId,
}) async {
  if (recipeId.isEmpty) return null;
  try {
    final recipeDoc = await firestore.collection('recipes').doc(recipeId).get();
    final data = recipeDoc.data();
    if (!recipeDoc.exists || data == null) return null;
    final parsed = RecipeModel.fromMap(
      recipeDoc.id,
      data,
      currentUserId: userId,
    );
    try {
      return await RecipeSocialStateHydrator.hydrate(
        recipe: parsed,
        userId: userId,
        firestore: firestore,
      );
    } on FirebaseException catch (e, st) {
      Logger.warn(
        'Recipe social state hydration failed ($recipeId): ${e.code}',
        e,
        st,
      );
      return parsed;
    }
  } on FirebaseException catch (e, st) {
    if (e.code == 'permission-denied' || e.code == 'not-found') {
      Logger.log('Skipped inaccessible referenced recipe ($recipeId): ${e.code}');
    } else {
      Logger.warn(
        'Skipping inaccessible referenced recipe ($recipeId): ${e.code}',
        e,
        st,
      );
    }
    return null;
  }
}

final cookingPlansProvider = StreamProvider<List<PlannedRecipe>>((ref) {
  final uid = verifiedAuthenticatedUid(ref);
  if (uid == null) return Stream.value(const <PlannedRecipe>[]);

  final firestore = FirebaseFirestore.instance;
  return resilientFirestoreStream(
    firestore
        .collection('users')
        .doc(uid)
        .collection('cooking_plans')
        .orderBy('plannedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final plans = <PlannedRecipe>[];
          for (final doc in snapshot.docs) {
            final plan = MealPlanEntryModel.fromMap(doc.id, doc.data());
            final recipe = await safeFetchHydratedRecipe(
              firestore,
              recipeId: plan.recipeId,
              userId: uid,
            );
            if (recipe != null) {
              plans.add(
                PlannedRecipe(
                  recipe: recipe.copyWith(isPlanned: true),
                  plan: plan,
                ),
              );
            }
          }
          return plans;
        }),
    fallback: const <PlannedRecipe>[],
    contextLabel: 'users/$uid/cooking_plans',
  );
});

final savedRecipesProvider = StreamProvider<List<Recipe>>((ref) {
  final uid = verifiedAuthenticatedUid(ref);
  if (uid == null) return Stream.value(const <Recipe>[]);

  final firestore = FirebaseFirestore.instance;
  return resilientFirestoreStream(
    firestore
        .collection('users')
        .doc(uid)
        .collection('saved_recipes')
        .orderBy('savedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final recipes = <Recipe>[];
          for (final doc in snapshot.docs) {
            final recipeId = doc.data()['recipeId'] as String? ?? doc.id;
            final recipe = await safeFetchHydratedRecipe(
              firestore,
              recipeId: recipeId,
              userId: uid,
            );
            if (recipe != null) {
              recipes.add(recipe.copyWith(isSavedByMe: true));
            }
          }
          return recipes;
        }),
    fallback: const <Recipe>[],
    contextLabel: 'users/$uid/saved_recipes',
  );
});
