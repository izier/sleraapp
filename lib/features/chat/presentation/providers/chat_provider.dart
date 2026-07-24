import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../domain/entities/chat_message.dart';

const _chatBatchWriteLimit = 450;
const _chatReadPageLimit = 400;
const _chatSearchRoomLimit = 20;
const _chatSearchMessageLimit = 50;

final chatRoomsProvider = StreamProvider.autoDispose<List<ChatRoom>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  // Use a slightly simpler query if possible, or handle potential hangs
  final query = FirebaseFirestore.instance
      .collection('chat_rooms')
      .where('participantIds', arrayContains: user.id);

  return query
      .snapshots()
      .handleError((e) {
        if (e is FirebaseException && e.code == 'permission-denied') {
          return const Stream.empty();
        }
        if (kDebugMode) {
          print('FIRESTORE ERROR (chat_rooms): $e');
        }
      })
      .map((snapshot) {
        final rooms = snapshot.docs.map((doc) {
          final data = doc.data();
          return ChatRoom(
            id: doc.id,
            participantIds: List<String>.from(data['participantIds'] ?? []),
            participantNames: Map<String, String>.from(
              data['participantNames'] ?? {},
            ),
            lastMessage: data['lastMessage'],
            lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate(),
            isHouseholdRoom: data['isHouseholdRoom'] == true,
            unreadCounts: (data['unreadCounts'] as Map? ?? {}).map(
              (key, value) =>
                  MapEntry(key.toString(), value is num ? value.toInt() : 0),
            ),
            isGroup: data['isGroup'] == true,
            groupName: data['groupName'],
            groupAvatarUrl: data['groupAvatarUrl'],
            adminUserIds: List<String>.from(data['adminUserIds'] ?? []),
            pinnedMessageId: data['pinnedMessageId'],
            pinnedMessageText: data['pinnedMessageText'],
            typingUserIds: List<String>.from(data['typingUserIds'] ?? []),
          );
        }).toList();

        // Sort in memory to avoid index requirements for simple queries
        // and to include rooms without lastMessageTime
        rooms.sort((a, b) {
          if (a.lastMessageTime == null && b.lastMessageTime == null) return 0;
          if (a.lastMessageTime == null) return 1;
          if (b.lastMessageTime == null) return -1;
          return b.lastMessageTime!.compareTo(a.lastMessageTime!);
        });

        return rooms;
      });
});

final chatMessagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, roomId) {
      final user = ref.watch(authStateProvider).value;
      if (user == null) return Stream.value([]);

      final messagesStream = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(100)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs.map((doc) {
              final data = doc.data();
              final reactionsRaw = data['reactions'] as Map? ?? {};
              final reactions = reactionsRaw.map(
                (key, value) => MapEntry(
                  key.toString(),
                  List<String>.from(value is List ? value : []),
                ),
              );

              return ChatMessage(
                id: doc.id,
                senderId: data['senderId'] ?? '',
                text: data['text'] ?? '',
                timestamp:
                    (data['timestamp'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
                isRead: data['isRead'] ?? false,
                type: data['type'] ?? 'text',
                imageUrl: data['imageUrl'],
                recipeId: data['recipeId'],
                recipeTitle: data['recipeTitle'],
                replyToId: data['replyToId'],
                replyToText: data['replyToText'],
                replyToSenderName: data['replyToSenderName'],
                reactions: reactions,
                isEdited: data['isEdited'] == true,
                editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
                isPinned: data['isPinned'] == true,
                isSystemMessage: data['isSystemMessage'] == true,
                audioUrl: data['audioUrl'],
                audioDurationSeconds: (data['audioDurationSeconds'] as num?)?.toInt(),
              );
            }).toList();
          });

      return messagesStream.handleError((e) {
        if (e is FirebaseException && e.code == 'permission-denied') {
          return const Stream.empty();
        }
        throw e;
      });
    });

final chatSearchResultsProvider = FutureProvider.autoDispose
    .family<List<ChatSearchResult>, String>((ref, query) async {
      final user = ref.watch(authStateProvider).value;
      final normalizedQuery = query.trim().toLowerCase();
      if (user == null || normalizedQuery.isEmpty) return [];

      final rooms = await FirebaseFirestore.instance
          .collection('chat_rooms')
          .where('participantIds', arrayContains: user.id)
          .orderBy('lastMessageTime', descending: true)
          .limit(_chatSearchRoomLimit)
          .get();

      final results = <ChatSearchResult>[];
      for (final roomDoc in rooms.docs) {
        final roomData = roomDoc.data();
        final participantIds = List<String>.from(
          roomData['participantIds'] ?? [],
        );
        final participantNames = Map<String, String>.from(
          roomData['participantNames'] ?? {},
        );
        final otherParticipantId = participantIds.firstWhere(
          (id) => id != user.id,
          orElse: () => '',
        );
        final otherParticipantName =
            participantNames[otherParticipantId] ?? 'Unknown';

        final messages = await roomDoc.reference
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(_chatSearchMessageLimit)
            .get();

        for (final messageDoc in messages.docs) {
          final data = messageDoc.data();
          final text = data['text']?.toString() ?? '';
          final recipeTitle = data['recipeTitle']?.toString() ?? '';
          final haystack = '$text $recipeTitle'.toLowerCase();
          if (!haystack.contains(normalizedQuery)) continue;

          results.add(
            ChatSearchResult(
              roomId: roomDoc.id,
              messageId: messageDoc.id,
              otherParticipantId: otherParticipantId,
              otherParticipantName: otherParticipantName,
              preview: text.isNotEmpty
                  ? text
                  : data['type'] == 'image'
                  ? 'Photo'
                  : recipeTitle,
              timestamp:
                  (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
            ),
          );
        }
      }

      results.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return results;
    });

/// Tracks local message IDs that are currently being sent to Firestore.
final sendingMessageIdsProvider = StateProvider<Set<String>>((ref) => {});

class ChatController {
  const ChatController(this._ref);
  final Ref _ref;

  Future<void> sendMessage({
    required String roomId,
    required String text,
    String type = 'text',
    String? imageUrl,
    String? recipeId,
    String? recipeTitle,
    String? replyToId,
    String? replyToText,
    String? replyToSenderName,
    String? audioUrl,
    int? audioDurationSeconds,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final messageRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc();

    final tempId = messageRef.id;

    // Add to sending state
    _ref
        .read(sendingMessageIdsProvider.notifier)
        .update((state) => {...state, tempId});

    try {
      final roomRef = FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(roomId);
      final roomSnapshot = await roomRef.get();
      final participantIds = List<String>.from(
        roomSnapshot.data()?['participantIds'] ?? [],
      );
      if (!participantIds.contains(user.id)) {
        throw StateError('not-room-participant');
      }
      final unreadCountUpdates = <String, Object>{'unreadCounts.${user.id}': 0};
      for (final participantId in participantIds) {
        if (participantId == user.id) continue;
        unreadCountUpdates['unreadCounts.$participantId'] =
            FieldValue.increment(1);
      }

      final payload = {
        'senderId': user.id,
        'text': text,
        'type': type,
        'imageUrl': imageUrl,
        'audioUrl': audioUrl,
        'audioDurationSeconds': audioDurationSeconds,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
        'replyToId': replyToId,
        'replyToText': replyToText,
        'replyToSenderName': replyToSenderName,
      };

      final batch = FirebaseFirestore.instance.batch();
      batch.set(messageRef, payload);
      batch.update(roomRef, {
        'lastMessage': text.isEmpty && type == 'image' ? 'Photo' : text,
        'lastMessageTime': FieldValue.serverTimestamp(),
        ...unreadCountUpdates,
      });
      await batch.commit();
    } finally {
      // Remove from sending state
      _ref
          .read(sendingMessageIdsProvider.notifier)
          .update((state) => {...state}..remove(tempId));
    }
  }

  /// Create a new group chat room
  Future<String> createGroup({
    required String name,
    required List<String> participantIds,
    String? avatarUrl,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) throw Exception('Not authenticated');

    final allParticipants = {...participantIds, user.id}.toList();
    final docRef = FirebaseFirestore.instance.collection('chat_rooms').doc();

    final participantNames = <String, String>{
      user.id: user.displayName.isNotEmpty ? user.displayName : user.username,
    };

    final unreadCounts = {for (final id in allParticipants) id: 0};

    await docRef.set({
      'isGroup': true,
      'groupName': name,
      'groupAvatarUrl': avatarUrl,
      'adminUserIds': [user.id],
      'participantIds': allParticipants,
      'participantNames': participantNames,
      'unreadCounts': unreadCounts,
      'lastMessage': '${user.displayName.isNotEmpty ? user.displayName : 'Admin'} created group "$name"',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    // Add initial system message
    await docRef.collection('messages').add({
      'senderId': user.id,
      'text': '${user.displayName.isNotEmpty ? user.displayName : 'Admin'} created group "$name"',
      'type': 'system',
      'isSystemMessage': true,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': true,
    });

    return docRef.id;
  }

  /// Leave a group chat room
  Future<void> leaveGroup({required String roomId}) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    final snapshot = await roomRef.get();
    if (!snapshot.exists) return;

    final data = snapshot.data()!;
    final participantIds = List<String>.from(data['participantIds'] ?? []);
    final participantNames = Map<String, String>.from(data['participantNames'] ?? {});
    final userName = user.displayName.isNotEmpty ? user.displayName : user.username;

    participantIds.remove(user.id);
    participantNames.remove(user.id);

    await roomRef.update({
      'participantIds': participantIds,
      'participantNames': participantNames,
      'unreadCounts.${user.id}': FieldValue.delete(),
    });

    await roomRef.collection('messages').add({
      'senderId': user.id,
      'text': '$userName left the group',
      'type': 'system',
      'isSystemMessage': true,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': true,
    });
  }

  /// Toggle an emoji reaction on a message
  Future<void> toggleReaction({
    required String roomId,
    required String messageId,
    required String emoji,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final messageRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    final snapshot = await messageRef.get();
    if (!snapshot.exists) return;

    final reactionsRaw = snapshot.data()?['reactions'] as Map? ?? {};
    final reactions = reactionsRaw.map(
      (key, value) => MapEntry(key.toString(), List<String>.from(value is List ? value : [])),
    );

    final usersForEmoji = List<String>.from(reactions[emoji] ?? []);
    if (usersForEmoji.contains(user.id)) {
      usersForEmoji.remove(user.id);
      if (usersForEmoji.isEmpty) {
        reactions.remove(emoji);
      } else {
        reactions[emoji] = usersForEmoji;
      }
    } else {
      usersForEmoji.add(user.id);
      reactions[emoji] = usersForEmoji;
    }

    await messageRef.update({'reactions': reactions});
  }

  /// Edit a sent text message
  Future<void> editMessage({
    required String roomId,
    required String messageId,
    required String newText,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || newText.trim().isEmpty) return;

    final messageRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    await messageRef.update({
      'text': newText.trim(),
      'isEdited': true,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Pin a message in the chat room
  Future<void> pinMessage({
    required String roomId,
    required String messageId,
    required String text,
  }) async {
    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    await roomRef.update({
      'pinnedMessageId': messageId,
      'pinnedMessageText': text,
    });

    final messageRef = roomRef.collection('messages').doc(messageId);
    await messageRef.update({'isPinned': true});
  }

  /// Unpin the current pinned message
  Future<void> unpinMessage({required String roomId}) async {
    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    final snapshot = await roomRef.get();
    final oldPinnedId = snapshot.data()?['pinnedMessageId'] as String?;

    await roomRef.update({
      'pinnedMessageId': null,
      'pinnedMessageText': null,
    });

    if (oldPinnedId != null) {
      await roomRef.collection('messages').doc(oldPinnedId).update({'isPinned': false});
    }
  }

  /// Set typing status indicator
  Future<void> setTypingStatus({
    required String roomId,
    required bool isTyping,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
    if (isTyping) {
      await roomRef.update({
        'typingUserIds': FieldValue.arrayUnion([user.id]),
      });
    } else {
      await roomRef.update({
        'typingUserIds': FieldValue.arrayRemove([user.id]),
      });
    }
  }

  Future<String> getOrCreateRoom(
    String otherUserId,
    String otherUserName,
  ) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) throw Exception('Not authenticated');

    final query = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .where('participantIds', arrayContains: user.id)
        .get();

    for (final doc in query.docs) {
      final ids = List<String>.from(doc.data()['participantIds'] ?? []);
      if (ids.contains(otherUserId) && ids.length == 2) {
        return doc.id;
      }
    }

    // Create new room
    final docRef = FirebaseFirestore.instance.collection('chat_rooms').doc();
    await docRef.set({
      'participantIds': [user.id, otherUserId],
      'participantNames': {
        user.id: user.displayName.isNotEmpty ? user.displayName : user.username,
        otherUserId: otherUserName,
      },
      'unreadCounts': {user.id: 0, otherUserId: 0},
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  Future<void> markAsRead(String roomId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final unreadMessages = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .where('senderId', isNotEqualTo: user.id)
        .where('isRead', isEqualTo: false);
    await _markQueryAsRead(unreadMessages);

    // Also mark notifications for this room as read
    final unreadNotifications = FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .where('type', isEqualTo: 'chat')
        .where('metadata.roomId', isEqualTo: roomId)
        .where('isRead', isEqualTo: false);
    await _markQueryAsRead(unreadNotifications);

    await _commitReadUpdates([
      FirebaseFirestore.instance.collection('chat_rooms').doc(roomId),
    ], user.id);
  }

  Future<void> deleteMessage({
    required String roomId,
    required ChatMessage message,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || message.senderId != user.id) return;

    final roomRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId);
    await roomRef.collection('messages').doc(message.id).delete();

    final latest = await roomRef
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .get();

    if (latest.docs.isEmpty) {
      await roomRef.update({
        'lastMessage': null,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });
      return;
    }

    final data = latest.docs.first.data();
    await roomRef.update({
      'lastMessage': (data['text'] as String?)?.isNotEmpty == true
          ? data['text']
          : data['type'] == 'image'
          ? 'Photo'
          : '',
      'lastMessageTime': data['timestamp'] ?? FieldValue.serverTimestamp(),
    });
  }

  Future<void> sendRecipe({
    required String roomId,
    required Recipe recipe,
  }) async {
    await sendMessage(
      roomId: roomId,
      text: 'Shared a recipe: ${recipe.title}',
      type: 'recipe',
      recipeId: recipe.id,
      recipeTitle: recipe.title,
      imageUrl:
          recipe.mainImageUrl ??
          (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null),
    );
  }
}

final chatControllerProvider = Provider((ref) => ChatController(ref));

Future<void> _markQueryAsRead(Query<Map<String, dynamic>> query) async {
  var snapshot = await query.limit(_chatReadPageLimit).get();
  while (snapshot.docs.isNotEmpty) {
    await _commitReadUpdates(
      snapshot.docs.map((doc) => doc.reference).toList(),
      '',
    );
    if (snapshot.docs.length < _chatReadPageLimit) return;
    snapshot = await query.limit(_chatReadPageLimit).get();
  }
}

Future<void> _commitReadUpdates(
  List<DocumentReference<Map<String, dynamic>>> refs,
  String userId,
) async {
  for (var i = 0; i < refs.length; i += _chatBatchWriteLimit) {
    final batch = FirebaseFirestore.instance.batch();
    for (final ref in refs.skip(i).take(_chatBatchWriteLimit)) {
      if (ref.parent.id == 'chat_rooms') {
        batch.update(ref, {'unreadCounts.$userId': 0});
      } else {
        batch.update(ref, {'isRead': true});
      }
    }
    await batch.commit();
  }
}

class ChatSearchResult {
  const ChatSearchResult({
    required this.roomId,
    required this.messageId,
    required this.otherParticipantId,
    required this.otherParticipantName,
    required this.preview,
    required this.timestamp,
  });

  final String roomId;
  final String messageId;
  final String otherParticipantId;
  final String otherParticipantName;
  final String preview;
  final DateTime timestamp;
}
