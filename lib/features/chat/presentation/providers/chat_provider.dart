import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../domain/entities/chat_message.dart';
import '../../../../features/activity/domain/entities/user_notification.dart';

final chatRoomsProvider = StreamProvider.autoDispose<List<ChatRoom>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  // Use a slightly simpler query if possible, or handle potential hangs
  final query = FirebaseFirestore.instance
      .collection('chat_rooms')
      .where('participantIds', arrayContains: user.id);

  return query.snapshots().handleError((e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const Stream.empty();
    }
    if (kDebugMode) {
      print('FIRESTORE ERROR (chat_rooms): $e');
    }
  }).map((snapshot) {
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

final unreadRoomCountProvider = StreamProvider.autoDispose.family<int, String>((
  ref,
  roomId,
) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(0);

  return FirebaseFirestore.instance
      .collection('chat_rooms')
      .doc(roomId)
      .collection('messages')
      .where('senderId', isNotEqualTo: user.id)
      .where('isRead', isEqualTo: false)
      .snapshots()
      .map((s) => s.docs.length)
      .handleError((e) => 0);
});

final chatMessagesProvider =
    StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, roomId) {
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
      return ChatMessage(
        id: doc.id,
        senderId: data['senderId'] ?? '',
        text: data['text'] ?? '',
        timestamp:
            (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        isRead: data['isRead'] ?? false,
        type: data['type'] ?? 'text',
        imageUrl: data['imageUrl'],
        recipeId: data['recipeId'],
        recipeTitle: data['recipeTitle'],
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
        .limit(100)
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
      final roomRef =
          FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);

      final payload = {
        'senderId': user.id,
        'text': text,
        'type': type,
        'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
      };

      await messageRef.set(payload);

      // Get recipient ID for notification
      final roomDoc = await roomRef.get();
      final participants = List<String>.from(
        roomDoc.data()?['participantIds'] ?? [],
      );
      final recipientId = participants.firstWhere(
        (id) => id != user.id,
        orElse: () => '',
      );

      if (recipientId.isNotEmpty) {
        // Logic to trigger notification on recipient side would usually be a Cloud Function
        // but for this task I'll save a notification doc for them directly.
        await FirebaseFirestore.instance.collection('notifications').add({
          'userId': recipientId,
          'title':
              'New message from ${user.displayName.isNotEmpty ? user.displayName : user.username}',
          'body': text,
          'type': NotificationType.chat.name,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
          'metadata': {'roomId': roomId, 'senderId': user.id},
        });
      }

      await roomRef.update({
        'lastMessage': text.isEmpty && type == 'image' ? 'Photo' : text,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });
    } finally {
      // Remove from sending state
      _ref
          .read(sendingMessageIdsProvider.notifier)
          .update((state) => {...state}..remove(tempId));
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
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  Future<void> markAsRead(String roomId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final batch = FirebaseFirestore.instance.batch();
    var hasUpdates = false;

    final unreadMessages = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .where('senderId', isNotEqualTo: user.id)
        .where('isRead', isEqualTo: false)
        .get();

    for (final doc in unreadMessages.docs) {
      batch.update(doc.reference, {'isRead': true});
      hasUpdates = true;
    }

    // Also mark notifications for this room as read
    final unreadNotifications = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .where('type', isEqualTo: 'chat')
        .where('metadata.roomId', isEqualTo: roomId)
        .where('isRead', isEqualTo: false)
        .get();

    for (final doc in unreadNotifications.docs) {
      batch.update(doc.reference, {'isRead': true});
      hasUpdates = true;
    }

    if (hasUpdates) {
      await batch.commit();
    }
  }

  Future<void> deleteMessage({
    required String roomId,
    required ChatMessage message,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || message.senderId != user.id) return;

    final roomRef =
        FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);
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
      imageUrl: recipe.mainImageUrl ?? (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null),
    );
  }
}

final chatControllerProvider = Provider((ref) => ChatController(ref));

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
