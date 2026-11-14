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

/// Caches referenced recipe IDs that failed to load due to missing or
/// restricted access so repeated stream emissions do not re-query Firestore
/// or spam logs during the same session.
class InaccessibleRecipeCache {
  InaccessibleRecipeCache({
    this.ttl = const Duration(minutes: 10),
    this.maxEntries = 500,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration ttl;
  final int maxEntries;
  final DateTime Function() _now;
  final Map<String, DateTime> _entries = <String, DateTime>{};

  String _key(String userId, String recipeId) => '$userId:$recipeId';

  /// Returns whether [recipeId] is currently marked inaccessible for [userId].
  bool contains(String userId, String recipeId) {
    final key = _key(userId, recipeId);
    final recordedAt = _entries[key];
    if (recordedAt == null) return false;
    if (_now().difference(recordedAt) >= ttl) {
      _entries.remove(key);
      return false;
    }
    return true;
  }

  /// Marks [recipeId] as temporarily inaccessible for [userId].
  void markInaccessible(String userId, String recipeId) {
    if (recipeId.isEmpty) return;
    if (_entries.length >= maxEntries) {
      _evictExpiredOrOldest();
    }
    _entries[_key(userId, recipeId)] = _now();
  }

  /// Clears a cached entry for [recipeId] (for example on explicit retry).
  void clear(String userId, String recipeId) {
    _entries.remove(_key(userId, recipeId));
  }

  void _evictExpiredOrOldest() {
    final currentTime = _now();
    _entries.removeWhere(
      (_, recordedAt) => currentTime.difference(recordedAt) >= ttl,
    );
    if (_entries.length >= maxEntries && _entries.isNotEmpty) {
      _entries.remove(_entries.keys.first);
    }
  }
}

final inaccessibleRecipeCacheProvider = Provider<InaccessibleRecipeCache>((
  ref,
) {
  return InaccessibleRecipeCache();
});

/// Safely fetches and hydrates a recipe referenced by a plan or bookmark.
///
/// Exposed for unit testing stream resilience when individual recipe documents
/// are deleted or transition to restricted visibility.
Future<Recipe?> safeFetchHydratedRecipe(
  FirebaseFirestore firestore, {
  required String recipeId,
  required String userId,
  InaccessibleRecipeCache? inaccessibleCache,
}) async {
  if (recipeId.isEmpty) return null;
  if (inaccessibleCache != null &&
      inaccessibleCache.contains(userId, recipeId)) {
    return null;
  }
  try {
    final recipeDoc = await firestore.collection('recipes').doc(recipeId).get();
    final data = recipeDoc.data();
    if (!recipeDoc.exists || data == null) {
      inaccessibleCache?.markInaccessible(userId, recipeId);
      return null;
    }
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
      inaccessibleCache?.markInaccessible(userId, recipeId);
      Logger.log(
        'Skipped inaccessible referenced recipe ($recipeId): ${e.code}',
      );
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
  final inaccessibleCache = ref.read(inaccessibleRecipeCacheProvider);
  return resilientFirestoreStream(
    firestore
        .collection('users')
        .doc(uid)
        .collection('cooking_plans')
        .orderBy('plannedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final resolved = await Future.wait(
            snapshot.docs.map((doc) async {
              final plan = MealPlanEntryModel.fromMap(doc.id, doc.data());
              final recipe = await safeFetchHydratedRecipe(
                firestore,
                recipeId: plan.recipeId,
                userId: uid,
                inaccessibleCache: inaccessibleCache,
              );
              if (recipe == null) return null;
              return PlannedRecipe(
                recipe: recipe.copyWith(isPlanned: true),
                plan: plan,
              );
            }),
          );
          return resolved.whereType<PlannedRecipe>().toList();
        }),
    fallback: const <PlannedRecipe>[],
    contextLabel: 'users/$uid/cooking_plans',
  );
});

final savedRecipesProvider = StreamProvider<List<Recipe>>((ref) {
  final uid = verifiedAuthenticatedUid(ref);
  if (uid == null) return Stream.value(const <Recipe>[]);

  final firestore = FirebaseFirestore.instance;
  final inaccessibleCache = ref.read(inaccessibleRecipeCacheProvider);
  return resilientFirestoreStream(
    firestore
        .collection('users')
        .doc(uid)
        .collection('saved_recipes')
        .orderBy('savedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final resolved = await Future.wait(
            snapshot.docs.map((doc) async {
              final recipeId = doc.data()['recipeId'] as String? ?? doc.id;
              final recipe = await safeFetchHydratedRecipe(
                firestore,
                recipeId: recipeId,
                userId: uid,
                inaccessibleCache: inaccessibleCache,
              );
              return recipe?.copyWith(isSavedByMe: true);
            }),
          );
          return resolved.whereType<Recipe>().toList();
        }),
    fallback: const <Recipe>[],
    contextLabel: 'users/$uid/saved_recipes',
  );
});

/// Streams whether [recipeId] (normalized to its parent ID) is saved by
/// [userId] without fetching every saved recipe document.
Stream<bool> watchRecipeSavedStatus(
  FirebaseFirestore firestore, {
  required String userId,
  required String recipeId,
}) {
  final parentId = RecipeSocialStateHydrator.parentRecipeId(recipeId);
  if (userId.isEmpty || parentId.isEmpty) {
    return Stream.value(false);
  }
  return resilientFirestoreStream(
    firestore
        .collection('users')
        .doc(userId)
        .collection('saved_recipes')
        .doc(parentId)
        .snapshots()
        .map((doc) => doc.exists),
    fallback: false,
    contextLabel: 'users/$userId/saved_recipes/$parentId',
  );
}

final isRecipeSavedProvider = StreamProvider.family<bool, String>((
  ref,
  recipeId,
) {
  final uid = verifiedAuthenticatedUid(ref);
  if (uid == null || recipeId.isEmpty) return Stream.value(false);
  return watchRecipeSavedStatus(
    FirebaseFirestore.instance,
    userId: uid,
    recipeId: recipeId,
  );
});
