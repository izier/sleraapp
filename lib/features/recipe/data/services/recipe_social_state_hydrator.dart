import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../domain/entities/recipe.dart';

typedef _CachedStatus = ({bool value, DateTime fetchedAt});

class RecipeSocialStateHydrator {
  const RecipeSocialStateHydrator._();

  static const Duration _cacheTtl = Duration(seconds: 45);
  static const int _maxCacheEntries = 500;

  static final Map<String, _CachedStatus> _likeCache = {};
  static final Map<String, _CachedStatus> _savedCache = {};
  static final Map<String, _CachedStatus> _plannedCache = {};

  static DateTime Function() _clock = DateTime.now;

  @visibleForTesting
  static void setClockForTesting(DateTime Function()? clock) {
    _clock = clock ?? DateTime.now;
  }

  static String _cacheKey(String userId, String parentId) => '$userId:$parentId';

  /// Invalidates or optimistically updates cached social state for [recipeId].
  static void invalidateRecipeState({
    required String userId,
    required String recipeId,
    bool? isLiked,
    bool? isSaved,
    bool? isPlanned,
  }) {
    final parentId = parentRecipeId(recipeId);
    if (userId.isEmpty || parentId.isEmpty) return;
    final key = _cacheKey(userId, parentId);
    final now = _clock();

    if (isLiked != null) {
      _putCache(_likeCache, key, isLiked, now);
    } else if (isLiked == null && isSaved == null && isPlanned == null) {
      _likeCache.remove(key);
      _savedCache.remove(key);
      _plannedCache.remove(key);
      return;
    }

    if (isSaved != null) {
      _putCache(_savedCache, key, isSaved, now);
    }
    if (isPlanned != null) {
      _putCache(_plannedCache, key, isPlanned, now);
    }
  }

  /// Clears cached social hydration state (e.g., on sign-out or in tests).
  static void clearCache([String? userId]) {
    if (userId == null) {
      _likeCache.clear();
      _savedCache.clear();
      _plannedCache.clear();
      return;
    }
    final prefix = '$userId:';
    _likeCache.removeWhere((k, _) => k.startsWith(prefix));
    _savedCache.removeWhere((k, _) => k.startsWith(prefix));
    _plannedCache.removeWhere((k, _) => k.startsWith(prefix));
  }

  static void _putCache(
    Map<String, _CachedStatus> cache,
    String key,
    bool value,
    DateTime now,
  ) {
    if (cache.length >= _maxCacheEntries && !cache.containsKey(key)) {
      cache.removeWhere((_, entry) => now.difference(entry.fetchedAt) >= _cacheTtl);
      if (cache.length >= _maxCacheEntries && cache.isNotEmpty) {
        cache.remove(cache.keys.first);
      }
    }
    cache[key] = (value: value, fetchedAt: now);
  }

  static ({Set<String> positiveHits, List<String> misses}) _partitionCached(
    Map<String, _CachedStatus> cache,
    String userId,
    Iterable<String> parentIds, {
    required bool bypassCache,
  }) {
    if (bypassCache) {
      return (positiveHits: const <String>{}, misses: parentIds.toList());
    }
    final now = _clock();
    final hits = <String>{};
    final misses = <String>[];
    for (final id in parentIds) {
      final entry = cache[_cacheKey(userId, id)];
      if (entry != null && now.difference(entry.fetchedAt) < _cacheTtl) {
        if (entry.value) hits.add(id);
      } else {
        misses.add(id);
      }
    }
    return (positiveHits: hits, misses: misses);
  }

  static String parentRecipeId(String recipeId) {
    return recipeId.contains('_var_')
        ? recipeId.split('_var_').first
        : recipeId;
  }

  static Future<Recipe> hydrate({
    required Recipe recipe,
    required String? userId,
    FirebaseFirestore? firestore,
    bool skipSavedCheck = false,
    bool skipPlannedCheck = false,
    bool bypassCache = false,
  }) async {
    final hydrated = await hydrateAll(
      recipes: [recipe],
      userId: userId,
      firestore: firestore,
      skipSavedCheck: skipSavedCheck,
      skipPlannedCheck: skipPlannedCheck,
      bypassCache: bypassCache,
    );
    return hydrated.first;
  }

  static Future<List<Recipe>> hydrateAll({
    required Iterable<Recipe> recipes,
    required String? userId,
    FirebaseFirestore? firestore,
    bool skipSavedCheck = false,
    bool skipPlannedCheck = false,
    bool bypassCache = false,
  }) async {
    final recipeList = recipes.toList();
    if (recipeList.isEmpty || userId == null || userId.isEmpty) {
      return recipeList;
    }

    final db = firestore ?? FirebaseFirestore.instance;
    final parentIds = recipeList.map((r) => parentRecipeId(r.id)).toSet();

    final likePartition = _partitionCached(
      _likeCache,
      userId,
      parentIds,
      bypassCache: bypassCache,
    );
    final savedPartition = skipSavedCheck
        ? (positiveHits: const <String>{}, misses: const <String>[])
        : _partitionCached(
            _savedCache,
            userId,
            parentIds,
            bypassCache: bypassCache,
          );
    final plannedPartition = skipPlannedCheck
        ? (positiveHits: const <String>{}, misses: const <String>[])
        : _partitionCached(
            _plannedCache,
            userId,
            parentIds,
            bypassCache: bypassCache,
          );

    final likedFuture = likePartition.misses.isEmpty
        ? Future.value(const <String>{})
        : _existingLikeIds(db, userId, likePartition.misses);
    final savedFuture = savedPartition.misses.isEmpty
        ? Future.value(const <String>{})
        : _existingUserDocIds(db, userId, 'saved_recipes', savedPartition.misses);
    final plannedFuture = plannedPartition.misses.isEmpty
        ? Future.value(const <String>{})
        : _existingUserDocIds(
            db,
            userId,
            'cooking_plans',
            plannedPartition.misses,
          );

    final results = await Future.wait([likedFuture, savedFuture, plannedFuture]);
    final fetchedLiked = results[0];
    final fetchedSaved = results[1];
    final fetchedPlanned = results[2];

    final now = _clock();
    for (final id in likePartition.misses) {
      _putCache(_likeCache, _cacheKey(userId, id), fetchedLiked.contains(id), now);
    }
    if (!skipSavedCheck) {
      for (final id in savedPartition.misses) {
        _putCache(
          _savedCache,
          _cacheKey(userId, id),
          fetchedSaved.contains(id),
          now,
        );
      }
    }
    if (!skipPlannedCheck) {
      for (final id in plannedPartition.misses) {
        _putCache(
          _plannedCache,
          _cacheKey(userId, id),
          fetchedPlanned.contains(id),
          now,
        );
      }
    }

    final likedIds = {...likePartition.positiveHits, ...fetchedLiked};
    final savedIds = {...savedPartition.positiveHits, ...fetchedSaved};
    final plannedIds = {...plannedPartition.positiveHits, ...fetchedPlanned};

    return [
      for (final recipe in recipeList)
        recipe.copyWith(
          isLikedByMe: likedIds.contains(parentRecipeId(recipe.id)),
          isSavedByMe: skipSavedCheck
              ? recipe.isSavedByMe
              : savedIds.contains(parentRecipeId(recipe.id)),
          isPlanned: skipPlannedCheck
              ? recipe.isPlanned
              : plannedIds.contains(parentRecipeId(recipe.id)),
        ),
    ];
  }

  static Future<Set<String>> _existingLikeIds(
    FirebaseFirestore db,
    String userId,
    Iterable<String> parentIds,
  ) async {
    final ids = parentIds.toList();
    if (ids.isEmpty) return {};

    final result = <String>{};
    final snapshots = await Future.wait(
      ids.map(
        (id) async {
          try {
            return await db
                .collection('recipes')
                .doc(id)
                .collection('likes')
                .doc(userId)
                .get();
          } on FirebaseException {
            return null;
          }
        },
      ),
    );
    for (var i = 0; i < snapshots.length; i++) {
      final snap = snapshots[i];
      if (snap != null && snap.exists) result.add(ids[i]);
    }

    return result;
  }

  static Future<Set<String>> _existingUserDocIds(
    FirebaseFirestore db,
    String userId,
    String collection,
    Iterable<String> parentIds,
  ) async {
    final ids = parentIds.toList();
    if (ids.isEmpty) return {};

    // Firestore supports up to 30 elements in a whereIn filter
    const chunkSize = 30;
    final futures = <Future<QuerySnapshot<Map<String, dynamic>>?>>[];

    for (var i = 0; i < ids.length; i += chunkSize) {
      final end = i + chunkSize > ids.length ? ids.length : i + chunkSize;
      final chunk = ids.sublist(i, end);
      futures.add(
        db
            .collection('users')
            .doc(userId)
            .collection(collection)
            .where(FieldPath.documentId, whereIn: chunk)
            .get()
            .then<QuerySnapshot<Map<String, dynamic>>?>(
              (snap) => snap,
              onError: (_) => null,
            ),
      );
    }

    final snapshots = await Future.wait(futures);
    final result = <String>{};
    for (final snapshot in snapshots) {
      if (snapshot == null) continue;
      result.addAll(snapshot.docs.map((doc) => doc.id));
    }
    return result;
  }
}
