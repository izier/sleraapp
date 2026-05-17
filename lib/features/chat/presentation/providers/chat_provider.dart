import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../../../../features/activity/domain/entities/user_notification.dart';

final chatRoomsProvider = StreamProvider<List<ChatRoom>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('chat_rooms')
      .where('participantIds', arrayContains: user.id)
      .orderBy('lastMessageTime', descending: true)
      .snapshots()
      .handleError((e) {
        if (kDebugMode) {
          print('FIRESTORE ERROR (chat_rooms): $e');
        }
      })
      .map((snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      return ChatRoom(
        id: doc.id,
        participantIds: List<String>.from(data['participantIds'] ?? []),
        participantNames: Map<String, String>.from(data['participantNames'] ?? {}),
        lastMessage: data['lastMessage'],
        lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate(),
      );
    }).toList();
  });
});

final chatMessagesProvider = StreamProvider.family<List<ChatMessage>, String>((ref, roomId) {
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
        timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        isRead: data['isRead'] ?? false,
        recipeId: data['recipeId'],
        recipeTitle: data['recipeTitle'],
      );
    }).toList();
  });
  
  return messagesStream;
});

/// Tracks local message IDs that are currently being sent to Firestore.
final sendingMessageIdsProvider = StateProvider<Set<String>>((ref) => {});

class ChatController {
  const ChatController(this._ref);
  final Ref _ref;

  Future<void> sendMessage({
    required String roomId,
    required String text,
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
    _ref.read(sendingMessageIdsProvider.notifier).update((state) => {...state, tempId});

    try {
      final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);

      final payload = {
        'senderId': user.id,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
      };

      await messageRef.set(payload);

      // Get recipient ID for notification
      final roomDoc = await roomRef.get();
      final participants = List<String>.from(roomDoc.data()?['participantIds'] ?? []);
      final recipientId = participants.firstWhere((id) => id != user.id, orElse: () => '');
      
      if (recipientId.isNotEmpty) {
        // Logic to trigger notification on recipient side would usually be a Cloud Function
        // but for this task I'll save a notification doc for them directly.
        await FirebaseFirestore.instance.collection('notifications').add({
          'userId': recipientId,
          'title': 'New message from ${user.displayName.isNotEmpty ? user.displayName : user.username}',
          'body': text,
          'type': NotificationType.chat.name,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
          'metadata': {
            'roomId': roomId,
            'senderId': user.id,
          },
        });
      }

      await roomRef.update({
        'lastMessage': text,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });
    } finally {
      // Remove from sending state
      _ref.read(sendingMessageIdsProvider.notifier).update((state) => {...state}..remove(tempId));
    }
  }

  Future<String> getOrCreateRoom(String otherUserId, String otherUserName) async {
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

    final unreadMessages = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .where('senderId', isNotEqualTo: user.id)
        .where('isRead', isEqualTo: false)
        .get();

    if (unreadMessages.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in unreadMessages.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}

final chatControllerProvider = Provider((ref) => ChatController(ref));
