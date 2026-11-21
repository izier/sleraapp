import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../social/presentation/providers/video_post_provider.dart';
import '../../domain/entities/slera_list_item.dart';
import '../../domain/entities/slera_list.dart';

final _listsEpochFallback = DateTime(2000);

/// Stream of all public lists for discovery and search.
final allPublicListsProvider = StreamProvider<List<SleraList>>((ref) {
  return FirebaseFirestore.instance
      .collection('lists')
      .where('visibility', isEqualTo: 'public')
      .limit(60)
      .snapshots()
      .map((snap) {
    final list = snap.docs
        .map((doc) => SleraList.fromMap(doc.id, doc.data()))
        .toList();
    list.sort((a, b) {
      final aDate = a.updatedAt ?? a.createdAt ?? _listsEpochFallback;
      final bDate = b.updatedAt ?? b.createdAt ?? _listsEpochFallback;
      return bDate.compareTo(aDate);
    });
    return list;
  });
});

/// Stream of all lists the current user owns or collaborates on.
final userListsProvider = StreamProvider<List<SleraList>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value([]);
  }

  final firestore = FirebaseFirestore.instance;

  // Stream lists where user is the creator or a collaborator
  return firestore
      .collection('lists')
      .where('collaboratorIds', arrayContains: userId)
      .limit(100)
      .snapshots()
      .asyncMap((collabSnap) async {
        final ownedSnap = await firestore
            .collection('lists')
            .where('userId', isEqualTo: userId)
            .limit(100)
            .get();

        final map = <String, SleraList>{};

        for (final doc in ownedSnap.docs) {
          map[doc.id] = SleraList.fromMap(doc.id, doc.data());
        }

        for (final doc in collabSnap.docs) {
          map[doc.id] = SleraList.fromMap(doc.id, doc.data());
        }

        final list = map.values.toList();
        list.sort((a, b) {
          final aDate = a.updatedAt ?? a.createdAt ?? _listsEpochFallback;
          final bDate = b.updatedAt ?? b.createdAt ?? _listsEpochFallback;
          return bDate.compareTo(aDate);
        });

        return list;
      });
});

/// Stream of a specific list by its document ID.
final listDetailProvider =
    StreamProvider.autoDispose.family<SleraList?, String>((ref, listId) {
  if (listId.isEmpty) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('lists')
      .doc(listId)
      .snapshots()
      .map((doc) {
        if (!doc.exists || doc.data() == null) return null;
        return SleraList.fromMap(doc.id, doc.data()!);
      });
});

/// Stream of saved video bites for the current user.
final savedBitesProvider = StreamProvider<List<VideoPost>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value([]);

  final firestore = FirebaseFirestore.instance;

  return firestore
      .collection('users')
      .doc(userId)
      .collection('saved_bites')
      .orderBy('savedAt', descending: true)
      .limit(100)
      .snapshots()
      .asyncMap((snapshot) async {
        if (snapshot.docs.isEmpty) return <VideoPost>[];

        final biteIds = snapshot.docs.map((d) => d.id).toList();
        final uniqueIds = biteIds
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList(growable: false);
        if (uniqueIds.isEmpty) return <VideoPost>[];

        final postsById = <String, VideoPost>{};
        final chunks = <List<String>>[
          for (var i = 0; i < uniqueIds.length; i += 30)
            uniqueIds.sublist(
              i,
              (i + 30) < uniqueIds.length ? (i + 30) : uniqueIds.length,
            ),
        ];

        try {
          final snapshots = await Future.wait(
            chunks.map(
              (chunk) => firestore
                  .collection('video_posts')
                  .where(FieldPath.documentId, whereIn: chunk)
                  .get(),
            ),
          );
          for (final snap in snapshots) {
            for (final doc in snap.docs) {
              postsById[doc.id] = VideoPost.fromMap(doc.id, doc.data());
            }
          }
        } catch (_) {}

        return [
          for (final biteId in biteIds)
            if (postsById[biteId] != null) postsById[biteId]!,
        ];
      });
});

/// Controller for creating, updating, and managing collaborative lists.
final listsControllerProvider =
    Provider<ListsController>((ref) => ListsController(ref));

class ListsController {
  ListsController(this.ref);
  final Ref ref;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Creates a new named list.
  Future<String?> createList({
    required String title,
    String? description,
    bool isCollaborative = false,
    String? householdId,
    List<String> collaboratorIds = const [],
    Map<String, Map<String, dynamic>> collaborators = const {},
    String? coverImageUrl,
    SleraListItem? initialItem,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return null;

    final userName =
        user.displayName.isNotEmpty ? user.displayName : user.username;
    final docRef = _firestore.collection('lists').doc();

    final allCollabIds = <String>{user.id, ...collaboratorIds}.toList();
    final allCollabs = Map<String, Map<String, dynamic>>.from(collaborators);
    allCollabs[user.id] = {
      'name': userName,
      'avatarUrl': user.avatarUrl,
      'role': 'owner',
    };

    final items = initialItem != null ? [initialItem] : <SleraListItem>[];
    final recipeIds = initialItem != null &&
            initialItem.type == SleraListItemType.recipe
        ? [initialItem.refId]
        : <String>[];
    final biteIds = initialItem != null &&
            initialItem.type == SleraListItemType.bite
        ? [initialItem.refId]
        : <String>[];

    final list = SleraList(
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

    await docRef.set(list.toMap());
    return docRef.id;
  }

  /// Adds a recipe or video bite item to a list with actor attribution.
  Future<void> addItemToList({
    required String listId,
    required SleraListItemType type,
    required String refId,
    required String title,
    String? thumbnailUrl,
    String? authorName,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final userName =
        user.displayName.isNotEmpty ? user.displayName : user.username;
    final docRef = _firestore.collection('lists').doc(listId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final list = SleraList.fromMap(snapshot.id, snapshot.data()!);

    // Check if item is already in list
    final existingIndex = list.items.indexWhere(
      (i) => i.refId == refId && i.type == type,
    );
    if (existingIndex >= 0) return;

    final newItem = SleraListItem(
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

    final updatedItems = [newItem, ...list.items];
    final updatedRecipeIds = type == SleraListItemType.recipe
        ? {...list.recipeIds, refId}.toList()
        : list.recipeIds;
    final updatedBiteIds = type == SleraListItemType.bite
        ? {...list.biteIds, refId}.toList()
        : list.biteIds;

    await docRef.update({
      'items': updatedItems.map((i) => i.toMap()).toList(),
      'recipeIds': updatedRecipeIds,
      'biteIds': updatedBiteIds,
      'coverImageUrl': list.coverImageUrl ?? thumbnailUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Removes an item from a list.
  Future<void> removeItemFromList({
    required String listId,
    required String itemId,
  }) async {
    final docRef = _firestore.collection('lists').doc(listId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final list = SleraList.fromMap(snapshot.id, snapshot.data()!);
    final itemToRemove =
        list.items.where((i) => i.id == itemId).firstOrNull;
    if (itemToRemove == null) return;

    final updatedItems = list.items.where((i) => i.id != itemId).toList();
    final updatedRecipeIds = itemToRemove.type == SleraListItemType.recipe
        ? list.recipeIds.where((r) => r != itemToRemove.refId).toList()
        : list.recipeIds;
    final updatedBiteIds = itemToRemove.type == SleraListItemType.bite
        ? list.biteIds.where((b) => b != itemToRemove.refId).toList()
        : list.biteIds;

    await docRef.update({
      'items': updatedItems.map((i) => i.toMap()).toList(),
      'recipeIds': updatedRecipeIds,
      'biteIds': updatedBiteIds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Adds a collaborator to the list.
  Future<void> addCollaborator({
    required String listId,
    required String userId,
    required String name,
    String? avatarUrl,
  }) async {
    final docRef = _firestore.collection('lists').doc(listId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final list = SleraList.fromMap(snapshot.id, snapshot.data()!);
    final updatedCollabIds = {...list.collaboratorIds, userId}.toList();
    final updatedCollabs =
        Map<String, Map<String, dynamic>>.from(list.collaborators);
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

  /// Removes a collaborator from the list.
  Future<void> removeCollaborator({
    required String listId,
    required String userId,
  }) async {
    final docRef = _firestore.collection('lists').doc(listId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) return;

    final list = SleraList.fromMap(snapshot.id, snapshot.data()!);
    final updatedCollabIds =
        list.collaboratorIds.where((id) => id != userId).toList();
    final updatedCollabs =
        Map<String, Map<String, dynamic>>.from(list.collaborators)
          ..remove(userId);

    await docRef.update({
      'collaboratorIds': updatedCollabIds,
      'collaborators': updatedCollabs,
      'isCollaborative': updatedCollabIds.length > 1,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Updates list details (title, description, cover).
  Future<void> updateListDetails({
    required String listId,
    required String title,
    String? description,
    String? coverImageUrl,
  }) async {
    final docRef = _firestore.collection('lists').doc(listId);
    final updates = <String, dynamic>{
      'title': title.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (description != null) updates['description'] = description.trim();
    if (coverImageUrl != null) updates['coverImageUrl'] = coverImageUrl;
    await docRef.update(updates);
  }

  /// Deletes a list (owner only).
  Future<void> deleteList(String listId) async {
    await _firestore.collection('lists').doc(listId).delete();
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
