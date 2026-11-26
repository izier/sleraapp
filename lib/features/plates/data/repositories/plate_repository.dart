import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../domain/entities/plate_post.dart';

const _whereInChunkSize = 30;

class PlateRepository {
  PlateRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('posts');

  Future<String> createPlate(PlatePost plate) async {
    final doc = await _collection.add(plate.toCreateMap());
    return doc.id;
  }

  Future<void> deletePlate(String plateId) async {
    if (plateId.trim().isEmpty) return;
    await _collection.doc(plateId.trim()).delete();
  }

  Future<void> updatePlate(
    String plateId, {
    String? recipeId,
    String? recipeTitle,
    required String caption,
    String? tweakNote,
    double? rating,
    required List<String> photoUrls,
    required String visibility,
  }) async {
    if (plateId.trim().isEmpty) return;
    final cleanPhotos = photoUrls
        .map((url) => url.trim())
        .where((url) => url.startsWith('https://') && url.length <= 1000)
        .toSet()
        .take(4)
        .toList(growable: false);
    final cleanTweak = tweakNote?.trim();
    final cleanRecipeId = recipeId?.trim();
    final cleanRecipeTitle = recipeTitle?.trim();

    await _collection.doc(plateId.trim()).update({
      'recipeId': cleanRecipeId == null || cleanRecipeId.isEmpty
          ? null
          : (cleanRecipeId.length > 128
                ? cleanRecipeId.substring(0, 128)
                : cleanRecipeId),
      'recipeTitle': cleanRecipeId == null || cleanRecipeId.isEmpty
          ? null
          : (cleanRecipeTitle != null && cleanRecipeTitle.isNotEmpty
                ? (cleanRecipeTitle.length > 300
                      ? cleanRecipeTitle.substring(0, 300)
                      : cleanRecipeTitle)
                : 'Recipe'),
      'caption': caption.trim().length > 1000
          ? caption.trim().substring(0, 1000)
          : caption.trim(),
      'tweakNote': cleanTweak == null || cleanTweak.isEmpty
          ? null
          : (cleanTweak.length > 500 ? cleanTweak.substring(0, 500) : cleanTweak),
      'rating': rating?.clamp(1.0, 5.0),
      'photoUrl': cleanPhotos.isNotEmpty ? cleanPhotos.first : null,
      'photoUrls': cleanPhotos,
      'visibility': visibility == 'private' ? 'private' : 'public',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<Set<String>> watchSavedPostIds(String? userId) {
    final cleanUser = userId?.trim() ?? '';
    if (cleanUser.isEmpty) return Stream.value(const <String>{});

    return _firestore
        .collection('users')
        .doc(cleanUser)
        .collection('saved_posts')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Future<void> toggleSavePost({
    required String postId,
    required String userId,
    required bool currentlySaved,
  }) async {
    final cleanId = postId.trim();
    final cleanUser = userId.trim();
    if (cleanId.isEmpty || cleanUser.isEmpty) return;

    final saveRef = _firestore
        .collection('users')
        .doc(cleanUser)
        .collection('saved_posts')
        .doc(cleanId);
    if (currentlySaved) {
      await saveRef.delete();
    } else {
      await saveRef.set({
        'postId': cleanId,
        'savedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<List<PlatePost>> fetchPostsByIds(
    List<String> postIds, {
    String? currentUserId,
  }) async {
    final uniqueIds = postIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (uniqueIds.isEmpty) return const <PlatePost>[];

    final chunks = <List<String>>[
      for (var i = 0; i < uniqueIds.length; i += _whereInChunkSize)
        uniqueIds.skip(i).take(_whereInChunkSize).toList(),
    ];

    final snapshots = await Future.wait(
      chunks.map(
        (chunk) => _collection
            .where(FieldPath.documentId, whereIn: chunk)
            .get(),
      ),
    );

    final posts = <PlatePost>[];
    for (final snapshot in snapshots) {
      for (final doc in snapshot.docs) {
        final post = PlatePost.fromMap(doc.id, doc.data());
        if (post.isPublic || (currentUserId != null && post.userId == currentUserId)) {
          posts.add(post);
        }
      }
    }
    posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return posts;
  }

  Stream<List<PlatePost>> watchRecipePlates(String recipeId) {
    final parentId = recipeId.contains('_var_')
        ? recipeId.split('_var_').first
        : recipeId.trim();
    if (parentId.isEmpty) return Stream.value(const <PlatePost>[]);

    return _collection
        .where('recipeId', isEqualTo: parentId)
        .where('visibility', isEqualTo: 'public')
        .limit(60)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => PlatePost.fromMap(doc.id, doc.data()))
              .toList();
          return sortPlatesNewestFirst(list);
        });
  }

  /// Streams the signed-in user's own cook log / plates for [recipeId].
  /// Intentionally omits Firestore `.orderBy('createdAt')` because
  /// `firestore.indexes.json` has no `(recipeId, userId, createdAt)` index;
  /// results are sorted client-side by `createdAt` descending.
  Stream<List<PlatePost>> watchUserRecipePlates(
    String recipeId,
    String userId,
  ) {
    final parentId = normalizeParentRecipeId(recipeId);
    final cleanUserId = userId.trim();
    if (parentId.isEmpty || cleanUserId.isEmpty) {
      return Stream.value(const <PlatePost>[]);
    }

    return _collection
        .where('recipeId', isEqualTo: parentId)
        .where('userId', isEqualTo: cleanUserId)
        .limit(30)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => PlatePost.fromMap(doc.id, doc.data()))
              .toList();
          return sortPlatesNewestFirst(list);
        });
  }

  @visibleForTesting
  static String normalizeParentRecipeId(String recipeId) {
    return recipeId.contains('_var_')
        ? recipeId.split('_var_').first.trim()
        : recipeId.trim();
  }

  @visibleForTesting
  static List<PlatePost> sortPlatesNewestFirst(List<PlatePost> plates) {
    final sorted = List<PlatePost>.from(plates);
    sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  Stream<bool> watchPlateLikedByMe(String plateId, String? userId) {
    final cleanId = plateId.trim();
    final cleanUser = userId?.trim() ?? '';
    if (cleanId.isEmpty || cleanUser.isEmpty) return Stream.value(false);

    return _collection
        .doc(cleanId)
        .collection('likes')
        .doc(cleanUser)
        .snapshots()
        .map((doc) => doc.exists);
  }

  Future<void> togglePlateLike({
    required String plateId,
    required String userId,
    required bool currentlyLiked,
  }) async {
    final cleanId = plateId.trim();
    final cleanUser = userId.trim();
    if (cleanId.isEmpty || cleanUser.isEmpty) return;

    final likeRef = _collection.doc(cleanId).collection('likes').doc(cleanUser);
    if (currentlyLiked) {
      await likeRef.delete();
    } else {
      await likeRef.set({
        'userId': cleanUser,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<List<PlatePost>> watchUserPlates(
    String userId, {
    required bool includePrivate,
  }) {
    final cleanUserId = userId.trim();
    if (cleanUserId.isEmpty) return Stream.value(const <PlatePost>[]);

    Query<Map<String, dynamic>> query = _collection.where(
      'userId',
      isEqualTo: cleanUserId,
    );
    if (!includePrivate) {
      query = query.where('visibility', isEqualTo: 'public');
    }

    return query.limit(50).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => PlatePost.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<List<PlatePost>> fetchPublicPlates({int limit = 20}) async {
    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await _collection
          .where('visibility', isEqualTo: 'public')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();
    } on FirebaseException catch (e) {
      if (e.code != 'failed-precondition' && e.code != 'unavailable') rethrow;
      snapshot = await _collection
          .where('visibility', isEqualTo: 'public')
          .limit(limit * 2)
          .get();
    }

    final plates = snapshot.docs
        .map((doc) => PlatePost.fromMap(doc.id, doc.data()))
        .toList();
    plates.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return plates.take(limit).toList(growable: false);
  }

  Future<List<PlatePost>> fetchFollowingPlates(
    List<String> followingIds, {
    int limit = 30,
  }) async {
    final uniqueIds = followingIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (uniqueIds.isEmpty) return const <PlatePost>[];

    final chunks = <List<String>>[
      for (var i = 0; i < uniqueIds.length; i += _whereInChunkSize)
        uniqueIds.skip(i).take(_whereInChunkSize).toList(),
    ];

    final snapshots = await Future.wait(
      chunks.map(
        (chunk) => _collection
            .where('userId', whereIn: chunk)
            .where('visibility', isEqualTo: 'public')
            .limit(limit)
            .get(),
      ),
    );

    final merged = <String, PlatePost>{};
    for (final snapshot in snapshots) {
      for (final doc in snapshot.docs) {
        merged[doc.id] = PlatePost.fromMap(doc.id, doc.data());
      }
    }

    final list = merged.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.take(limit).toList(growable: false);
  }
}
