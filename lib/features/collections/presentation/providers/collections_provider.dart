import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../social/presentation/providers/video_post_provider.dart';
import '../../domain/entities/collection_item.dart';
import '../../domain/entities/slera_collection.dart';

/// Stream of all collections the current user owns or collaborates on.
final userCollectionsProvider = StreamProvider<List<SleraCollection>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream.value([]);
  }

  final firestore = FirebaseFirestore.instance;

  // Stream collections where user is the creator or a collaborator
  return firestore
      .collection('collections')
      .where('collaboratorIds', arrayContains: user.id)
      .snapshots()
      .asyncMap((collabSnap) async {
        final ownedSnap = await firestore
            .collection('collections')
            .where('userId', isEqualTo: user.id)
            .get();

        final map = <String, SleraCollection>{};

        for (final doc in ownedSnap.docs) {
          map[doc.id] = SleraCollection.fromMap(doc.id, doc.data());
        }

        for (final doc in collabSnap.docs) {
          map[doc.id] = SleraCollection.fromMap(doc.id, doc.data());
        }

        final list = map.values.toList();
        list.sort((a, b) {
          final aDate = a.updatedAt ?? a.createdAt ?? DateTime(2000);
          final bDate = b.updatedAt ?? b.createdAt ?? DateTime(2000);
          return bDate.compareTo(aDate);
        });

        return list;
      });
});

/// Stream of a specific collection by its document ID.
final collectionDetailProvider =
    StreamProvider.family<SleraCollection?, String>((ref, collectionId) {
  if (collectionId.isEmpty) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('collections')
      .doc(collectionId)
      .snapshots()
      .map((doc) {
        if (!doc.exists || doc.data() == null) return null;
        return SleraCollection.fromMap(doc.id, doc.data()!);
      });
});

/// Stream of saved video bites for the current user.
final savedBitesProvider = StreamProvider<List<VideoPost>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  final firestore = FirebaseFirestore.instance;

  return firestore
      .collection('users')
      .doc(user.id)
      .collection('saved_bites')
      .orderBy('savedAt', descending: true)
      .snapshots()
      .asyncMap((snapshot) async {
        if (snapshot.docs.isEmpty) return <VideoPost>[];

        final biteIds = snapshot.docs.map((d) => d.id).toList();
        final posts = <VideoPost>[];

        for (final biteId in biteIds) {
          try {
            final postDoc =
                await firestore.collection('video_posts').doc(biteId).get();
            if (postDoc.exists && postDoc.data() != null) {
              posts.add(VideoPost.fromMap(postDoc.id, postDoc.data()!));
            }
          } catch (_) {}
        }

        return posts;
      });
});

/// Controller for creating, updating, and managing collaborative collections.
final collectionsControllerProvider =
    Provider<CollectionsController>((ref) => CollectionsController(ref));

class CollectionsController {
  CollectionsController(this.ref);
  final Ref ref;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Creates a new named collection.
  Future<String?> createCollection({
    required String title,
    String? description,
    bool isCollaborative = false,
    String? householdId,
    List<String> collaboratorIds = const [],
    Map<String, Map<String, dynamic>> collaborators = const {},
    String? coverImageUrl,
    CollectionItem? initialItem,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return null;

    final userName =
        user.displayName.isNotEmpty ? user.displayName : user.username;
    final docRef = _firestore.collection('collections').doc();

    final allCollabIds = <String>{user.id, ...collaboratorIds}.toList();
    final allCollabs = Map<String, Map<String, dynamic>>.from(collaborators);
    allCollabs[user.id] = {
      'name': userName,
      'avatarUrl': user.avatarUrl,
      'role': 'owner',
    };

    final items = initialItem != null ? [initialItem] : <CollectionItem>[];
    final recipeIds = initialItem != null &&
            initialItem.type == CollectionItemType.recipe
        ? [initialItem.refId]
        : <String>[];
    final biteIds = initialItem != null &&
            initialItem.type == CollectionItemType.bite
        ? [initialItem.refId]
        : <String>[];

    final collection = SleraCollection(
      id: docRef.id,
      userId: user.id,
      ownerName: userName,
      title: title.trim(),
      description: description?.trim(),
      coverImageUrl: coverImageUrl ?? initialItem?.thumbnailUrl,
      isCollaborative: isCollaborative || collaboratorIds.isNotEmpty,
      householdId: householdId,
      collaboratorIds: allCollabIds,
      collaborators: allCollabs,
      recipeIds: recipeIds,
      biteIds: biteIds,
      items: items,
      visibility: isCollaborative ? 'shared' : 'private',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await docRef.set(collection.toMap());
    return docRef.id;
  }

  /// Adds a recipe or video bite item to a collection with actor attribution.
  Future<void> addItemToCollection({
    required String collectionId,
    required CollectionItemType type,
    required String refId,
    required String title,
    String? thumbnailUrl,
    String? authorName,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final userName =
        user.displayName.isNotEmpty ? user.displayName : user.username;
    final docRef = _firestore.collection('collections').doc(collectionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final collection = SleraCollection.fromMap(snapshot.id, snapshot.data()!);

    // Check if item is already in collection
    final existingIndex = collection.items.indexWhere(
      (i) => i.refId == refId && i.type == type,
    );
    if (existingIndex >= 0) return;

    final newItem = CollectionItem(
      id: '${type.name}_${refId}_${DateTime.now().millisecondsSinceEpoch}',
      type: type,
      refId: refId,
      title: title,
      thumbnailUrl: thumbnailUrl,
      authorName: authorName,
      addedByUserId: user.id,
      addedByName: userName,
      addedAt: DateTime.now(),
    );

    final updatedItems = [newItem, ...collection.items];
    final updatedRecipeIds = type == CollectionItemType.recipe
        ? {...collection.recipeIds, refId}.toList()
        : collection.recipeIds;
    final updatedBiteIds = type == CollectionItemType.bite
        ? {...collection.biteIds, refId}.toList()
        : collection.biteIds;

    await docRef.update({
      'items': updatedItems.map((i) => i.toMap()).toList(),
      'recipeIds': updatedRecipeIds,
      'biteIds': updatedBiteIds,
      'coverImageUrl': collection.coverImageUrl ?? thumbnailUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Removes an item from a collection.
  Future<void> removeItemFromCollection({
    required String collectionId,
    required String itemId,
  }) async {
    final docRef = _firestore.collection('collections').doc(collectionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final collection = SleraCollection.fromMap(snapshot.id, snapshot.data()!);
    final itemToRemove =
        collection.items.where((i) => i.id == itemId).firstOrNull;
    if (itemToRemove == null) return;

    final updatedItems = collection.items.where((i) => i.id != itemId).toList();
    final updatedRecipeIds = itemToRemove.type == CollectionItemType.recipe
        ? collection.recipeIds.where((r) => r != itemToRemove.refId).toList()
        : collection.recipeIds;
    final updatedBiteIds = itemToRemove.type == CollectionItemType.bite
        ? collection.biteIds.where((b) => b != itemToRemove.refId).toList()
        : collection.biteIds;

    await docRef.update({
      'items': updatedItems.map((i) => i.toMap()).toList(),
      'recipeIds': updatedRecipeIds,
      'biteIds': updatedBiteIds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Adds a collaborator to the collection.
  Future<void> addCollaborator({
    required String collectionId,
    required String userId,
    required String name,
    String? avatarUrl,
  }) async {
    final docRef = _firestore.collection('collections').doc(collectionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final collection = SleraCollection.fromMap(snapshot.id, snapshot.data()!);
    final updatedCollabIds = {...collection.collaboratorIds, userId}.toList();
    final updatedCollabs =
        Map<String, Map<String, dynamic>>.from(collection.collaborators);
    updatedCollabs[userId] = {
      'name': name,
      'avatarUrl': avatarUrl ?? '',
      'role': 'editor',
    };

    await docRef.update({
      'isCollaborative': true,
      'visibility': 'shared',
      'collaboratorIds': updatedCollabIds,
      'collaborators': updatedCollabs,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Removes a collaborator from the collection.
  Future<void> removeCollaborator({
    required String collectionId,
    required String userId,
  }) async {
    final docRef = _firestore.collection('collections').doc(collectionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final collection = SleraCollection.fromMap(snapshot.id, snapshot.data()!);
    final updatedCollabIds =
        collection.collaboratorIds.where((id) => id != userId).toList();
    final updatedCollabs =
        Map<String, Map<String, dynamic>>.from(collection.collaborators)
          ..remove(userId);

    await docRef.update({
      'collaboratorIds': updatedCollabIds,
      'collaborators': updatedCollabs,
      'isCollaborative': updatedCollabIds.length > 1,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Updates collection details (title, description, cover).
  Future<void> updateCollectionDetails({
    required String collectionId,
    required String title,
    String? description,
    String? coverImageUrl,
  }) async {
    final docRef = _firestore.collection('collections').doc(collectionId);
    final updates = <String, dynamic>{
      'title': title.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (description != null) updates['description'] = description.trim();
    if (coverImageUrl != null) updates['coverImageUrl'] = coverImageUrl;
    await docRef.update(updates);
  }

  /// Deletes a collection (owner only).
  Future<void> deleteCollection(String collectionId) async {
    await _firestore.collection('collections').doc(collectionId).delete();
  }

  /// Toggles saving an individual video bite to the user's saved_bites.
  Future<bool> toggleSaveBite(VideoPost bite) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return false;

    final docRef = _firestore
        .collection('users')
        .doc(user.id)
        .collection('saved_bites')
        .doc(bite.id);

    final snapshot = await docRef.get();
    if (snapshot.exists) {
      await docRef.delete();
      return false;
    } else {
      await docRef.set({
        'biteId': bite.id,
        'recipeId': bite.recipeId ?? '',
        'savedAt': FieldValue.serverTimestamp(),
      });
      return true;
    }
  }
}
