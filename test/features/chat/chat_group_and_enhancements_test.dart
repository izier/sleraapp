import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';

void main() {
  group('Chat Room & Message Enhancements Domain Tests', () {
    test('ChatMessage supports emoji reactions, system messages, editing, and pinning', () {
      final msg = ChatMessage(
        id: 'msg-1',
        senderId: 'user-1',
        text: 'Let\'s cook lasagna tonight!',
        timestamp: DateTime(2026, 7, 24),
        reactions: {
          '👍': ['user-2', 'user-3'],
          '❤️': ['user-2'],
        },
        isEdited: true,
        editedAt: DateTime(2026, 7, 24, 12, 0),
        isPinned: true,
      );

      expect(msg.id, 'msg-1');
      expect(msg.reactions['👍']?.length, 2);
      expect(msg.reactions['❤️']?.length, 1);
      expect(msg.isEdited, isTrue);
      expect(msg.isPinned, isTrue);
      expect(msg.isSystemMessage, isFalse);
    });

    test('ChatRoom supports group attributes and typing status', () {
      final room = ChatRoom(
        id: 'group-1',
        participantIds: ['user-1', 'user-2', 'user-3'],
        participantNames: {
          'user-1': 'Alice',
          'user-2': 'Bob',
          'user-3': 'Charlie',
        },
        isGroup: true,
        groupName: 'Sunday Barbecue',
        adminUserIds: ['user-1'],
        pinnedMessageId: 'msg-1',
        pinnedMessageText: 'Don\'t forget charcoal!',
        typingUserIds: ['user-2'],
      );

      expect(room.isGroup, isTrue);
      expect(room.groupName, 'Sunday Barbecue');
      expect(room.adminUserIds.contains('user-1'), isTrue);
      expect(room.participantIds.length, 3);
      expect(room.pinnedMessageText, 'Don\'t forget charcoal!');
      expect(room.typingUserIds.contains('user-2'), isTrue);
    });
  });
}
