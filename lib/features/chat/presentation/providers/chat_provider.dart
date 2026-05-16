import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';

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
  return FirebaseFirestore.instance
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
        recipeId: data['recipeId'],
        recipeTitle: data['recipeTitle'],
      );
    }).toList();
  });
});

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

    final batch = FirebaseFirestore.instance.batch();
    
    final messageRef = FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc();

    final roomRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);

    final payload = {
      'senderId': user.id,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'recipeId': recipeId,
      'recipeTitle': recipeTitle,
    };

    batch.set(messageRef, payload);
    batch.update(roomRef, {
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    await batch.commit();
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
}

final chatControllerProvider = Provider((ref) => ChatController(ref));
