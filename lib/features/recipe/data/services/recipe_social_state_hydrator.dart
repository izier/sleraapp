import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/recipe.dart';

class RecipeSocialStateHydrator {
  const RecipeSocialStateHydrator._();

  static String parentRecipeId(String recipeId) {
    return recipeId.contains('_var_')
        ? recipeId.split('_var_').first
        : recipeId;
  }

  static Future<Recipe> hydrate({
    required Recipe recipe,
    required String? userId,
    FirebaseFirestore? firestore,
  }) async {
    final hydrated = await hydrateAll(
      recipes: [recipe],
      userId: userId,
      firestore: firestore,
    );
    return hydrated.first;
  }

  static Future<List<Recipe>> hydrateAll({
    required Iterable<Recipe> recipes,
    required String? userId,
    FirebaseFirestore? firestore,
  }) async {
    final recipeList = recipes.toList();
    if (recipeList.isEmpty || userId == null || userId.isEmpty) {
      return recipeList;
    }

    final db = firestore ?? FirebaseFirestore.instance;
    final parentIds = recipeList.map((r) => parentRecipeId(r.id)).toSet();

    final likedFuture = _existingLikeIds(db, userId, parentIds);
    final savedFuture = _existingUserDocIds(
      db,
      userId,
      'saved_recipes',
      parentIds,
    );
    final plannedFuture = _existingUserDocIds(
      db,
      userId,
      'cooking_plans',
      parentIds,
    );

    final likedIds = await likedFuture;
    final savedIds = await savedFuture;
    final plannedIds = await plannedFuture;

    return [
      for (final recipe in recipeList)
        recipe.copyWith(
          isLikedByMe: likedIds.contains(parentRecipeId(recipe.id)),
          isSavedByMe: savedIds.contains(parentRecipeId(recipe.id)),
          isPlanned: plannedIds.contains(parentRecipeId(recipe.id)),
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
