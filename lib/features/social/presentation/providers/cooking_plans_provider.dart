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

/// Safely fetches a raw recipe document without running per-recipe social
/// hydration so callers can batch-hydrate via [RecipeSocialStateHydrator.hydrateAll].
Future<Recipe?> _safeFetchRawRecipe(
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
    return RecipeModel.fromMap(
      recipeDoc.id,
      data,
      currentUserId: userId,
    );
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
  final parsed = await _safeFetchRawRecipe(
    firestore,
    recipeId: recipeId,
    userId: userId,
    inaccessibleCache: inaccessibleCache,
  );
  if (parsed == null) return null;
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
}

const _rawRecipeCacheTtl = Duration(seconds: 60);
const _rawRecipeCacheMaxEntries = 200;

/// Batch-fetches raw recipes via `whereIn` chunks of 30, falling back to
/// per-document reads ONLY for a chunk that raises a [FirebaseException] so a
/// single deleted/private recipe never breaks the rest of the batch.
Future<Map<String, Recipe>> safeFetchRawRecipesBatch(
  FirebaseFirestore firestore, {
  required Iterable<String> recipeIds,
  required String userId,
  InaccessibleRecipeCache? inaccessibleCache,
  Map<String, ({Recipe recipe, DateTime fetchedAt})>? reuseCache,
  DateTime Function()? now,
}) async {
  final clock = now ?? DateTime.now;
  final currentTime = clock();
  final result = <String, Recipe>{};
  final toFetch = <String>[];

  for (final rawId in recipeIds) {
    final id = rawId.trim();
    if (id.isEmpty || result.containsKey(id)) continue;
    if (inaccessibleCache != null && inaccessibleCache.contains(userId, id)) {
      continue;
    }
    final cached = reuseCache?[id];
    if (cached != null &&
        currentTime.difference(cached.fetchedAt) < _rawRecipeCacheTtl) {
      result[id] = cached.recipe;
      continue;
    }
    toFetch.add(id);
  }

  if (toFetch.isEmpty) return result;

  const chunkSize = 30;
  final chunks = <List<String>>[
    for (var i = 0; i < toFetch.length; i += chunkSize)
      toFetch.sublist(
        i,
        (i + chunkSize) < toFetch.length ? (i + chunkSize) : toFetch.length,
      ),
  ];

  final chunkResults = await Future.wait(
    chunks.map((chunk) async {
      try {
        final snapshot = await firestore
            .collection('recipes')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        final fetched = <String, Recipe>{};
        for (final doc in snapshot.docs) {
          fetched[doc.id] = RecipeModel.fromMap(
            doc.id,
            doc.data(),
            currentUserId: userId,
          );
        }
        for (final requestedId in chunk) {
          if (!fetched.containsKey(requestedId)) {
            inaccessibleCache?.markInaccessible(userId, requestedId);
          }
        }
        return fetched;
      } on FirebaseException {
        final fallbackList = await Future.wait(
          chunk.map(
            (id) => _safeFetchRawRecipe(
              firestore,
              recipeId: id,
              userId: userId,
              inaccessibleCache: inaccessibleCache,
            ),
          ),
        );
        return <String, Recipe>{
          for (final recipe in fallbackList.whereType<Recipe>())
            recipe.id: recipe,
        };
      }
    }),
  );

  for (final chunkMap in chunkResults) {
    for (final entry in chunkMap.entries) {
      result[entry.key] = entry.value;
      if (reuseCache != null) {
        if (reuseCache.length >= _rawRecipeCacheMaxEntries &&
            !reuseCache.containsKey(entry.key)) {
          reuseCache.removeWhere(
            (_, v) => currentTime.difference(v.fetchedAt) >= _rawRecipeCacheTtl,
          );
          if (reuseCache.length >= _rawRecipeCacheMaxEntries &&
              reuseCache.isNotEmpty) {
            reuseCache.remove(reuseCache.keys.first);
          }
        }
        reuseCache[entry.key] = (recipe: entry.value, fetchedAt: currentTime);
      }
    }
  }

  return result;
}

final cookingPlansProvider = StreamProvider<List<PlannedRecipe>>((ref) {
  final uid = verifiedAuthenticatedUid(ref);
  if (uid == null) return Stream.value(const <PlannedRecipe>[]);

  final firestore = FirebaseFirestore.instance;
  final inaccessibleCache = ref.read(inaccessibleRecipeCacheProvider);
  final rawRecipeCache = <String, ({Recipe recipe, DateTime fetchedAt})>{};
  return resilientFirestoreStream(
    firestore
        .collection('users')
        .doc(uid)
        .collection('cooking_plans')
        .orderBy('plannedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final plans = snapshot.docs
              .map((doc) => MealPlanEntryModel.fromMap(doc.id, doc.data()))
              .toList(growable: false);
          if (plans.isEmpty) return const <PlannedRecipe>[];

          final rawById = await safeFetchRawRecipesBatch(
            firestore,
            recipeIds: plans.map((p) => p.recipeId),
            userId: uid,
            inaccessibleCache: inaccessibleCache,
            reuseCache: rawRecipeCache,
          );
          final validRaw = rawById.values.toList(growable: false);
          List<Recipe> hydratedList = validRaw;
          try {
            hydratedList = await RecipeSocialStateHydrator.hydrateAll(
              recipes: validRaw,
              userId: uid,
              firestore: firestore,
              skipPlannedCheck: true,
            );
          } on FirebaseException catch (e, st) {
            Logger.warn(
              'Batch recipe social state hydration failed: ${e.code}',
              e,
              st,
            );
          }
          final byId = {for (final r in hydratedList) r.id: r};

          return [
            for (final plan in plans)
              if (byId[plan.recipeId] != null)
                PlannedRecipe(
                  recipe: byId[plan.recipeId]!.copyWith(isPlanned: true),
                  plan: plan,
                ),
          ];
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
  final rawRecipeCache = <String, ({Recipe recipe, DateTime fetchedAt})>{};
  return resilientFirestoreStream(
    firestore
        .collection('users')
        .doc(uid)
        .collection('saved_recipes')
        .orderBy('savedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final recipeIds = snapshot.docs
              .map((doc) => doc.data()['recipeId'] as String? ?? doc.id)
              .toList(growable: false);
          if (recipeIds.isEmpty) return const <Recipe>[];

          final rawById = await safeFetchRawRecipesBatch(
            firestore,
            recipeIds: recipeIds,
            userId: uid,
            inaccessibleCache: inaccessibleCache,
            reuseCache: rawRecipeCache,
          );
          final validRaw = rawById.values.toList(growable: false);
          List<Recipe> hydratedList = validRaw;
          try {
            hydratedList = await RecipeSocialStateHydrator.hydrateAll(
              recipes: validRaw,
              userId: uid,
              firestore: firestore,
              skipSavedCheck: true,
            );
          } on FirebaseException catch (e, st) {
            Logger.warn(
              'Batch saved recipe hydration failed: ${e.code}',
              e,
              st,
            );
          }
          final byId = {
            for (final r in hydratedList)
              r.id: r.copyWith(isSavedByMe: true),
          };

          return [
            for (final id in recipeIds)
              if (byId[id] != null) byId[id]!,
          ];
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

final isRecipeSavedProvider =
    StreamProvider.autoDispose.family<bool, String>((ref, recipeId) {
  final uid = verifiedAuthenticatedUid(ref);
  if (uid == null || recipeId.isEmpty) return Stream.value(false);
  return watchRecipeSavedStatus(
    FirebaseFirestore.instance,
    userId: uid,
    recipeId: recipeId,
  );
});
