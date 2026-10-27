import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';

void main() {
  group('Chat Room & Message Enhancements Domain Tests', () {
    test(
      'ChatMessage supports emoji reactions, system messages, editing, and pinning',
      () {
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
      },
    );

    test('ChatRoom supports group attributes and typing status', () {
      const room = ChatRoom(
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
    });

    test('ChatMessage supports deletedForUserIds and voice notes', () {
      final msg = ChatMessage(
        id: 'voice-1',
        senderId: 'user-1',
        text: 'Voice message',
        type: 'voice',
        audioUrl: 'https://example.com/voice.m4a',
        audioDurationSeconds: 14,
        timestamp: DateTime(2026, 8, 18),
        deletedForUserIds: ['user-2'],
      );

      expect(msg.type, 'voice');
      expect(msg.audioUrl, isNotNull);
      expect(msg.audioDurationSeconds, 14);
      expect(msg.deletedForUserIds.contains('user-2'), isTrue);
    });

    test(
      'ChatRoom supports pinnedByUsers, mutedByUsers, and deletedForUsers',
      () {
        const room = ChatRoom(
          id: 'room-1',
          participantIds: ['user-1', 'user-2'],
          participantNames: {'user-1': 'Alice', 'user-2': 'Bob'},
          pinnedByUsers: ['user-1'],
          mutedByUsers: ['user-2'],
          deletedForUsers: ['user-3'],
          pinnedMessageSenderName: 'Alice',
        );

        expect(room.pinnedByUsers.contains('user-1'), isTrue);
        expect(room.mutedByUsers.contains('user-2'), isTrue);
        expect(room.deletedForUsers.contains('user-3'), isTrue);
        expect(room.pinnedMessageSenderName, 'Alice');
      },
    );

    test('ChatRoom isMutedFor respects duration and expiration', () {
      final now = DateTime.now();
      final room = ChatRoom(
        id: 'room-1',
        participantIds: ['user-1', 'user-2', 'user-3', 'user-4'],
        participantNames: {
          'user-1': 'Alice',
          'user-2': 'Bob',
          'user-3': 'Charlie',
          'user-4': 'Dave',
        },
        mutedByUsers: ['user-2', 'user-3', 'user-4'],
        mutedUntil: {
          'user-3': now.add(const Duration(hours: 8)),
          'user-4': now.subtract(const Duration(minutes: 5)), // already expired
        },
      );

      // user-1: not in mutedByUsers -> false
      expect(room.isMutedFor('user-1'), isFalse);
      // user-2: in mutedByUsers with no expiration (Always) -> true
      expect(room.isMutedFor('user-2'), isTrue);
      // user-3: muted until +8 hours -> true
      expect(room.isMutedFor('user-3'), isTrue);
      // user-4: muted until 5 mins ago -> expired -> false
      expect(room.isMutedFor('user-4'), isFalse);
    });

    test('CallSession entity supports audio/video and status transitions', () {
      final session = CallSession(
        id: 'call-1',
        roomId: 'room-1',
        callerId: 'user-1',
        callerName: 'Alice',
        receiverId: 'user-2',
        receiverName: 'Bob',
        type: CallType.video,
        status: CallStatus.connected,
        createdAt: DateTime.now(),
        durationSeconds: 125,
      );

      expect(session.type, CallType.video);
      expect(session.status, CallStatus.connected);
      expect(session.durationSeconds, 125);
    });

    test('ChatMessage supports interactive Polls and PollOption model', () {
      const opt1 = PollOption(
        id: 'opt_1',
        text: 'Pizza',
        voterIds: ['user-1', 'user-2'],
      );
      const opt2 = PollOption(
        id: 'opt_2',
        text: 'Burgers',
        voterIds: ['user-3'],
      );

      final pollMsg = ChatMessage(
        id: 'poll-1',
        senderId: 'user-1',
        text: '📊 Poll: What to eat?',
        type: 'poll',
        pollQuestion: 'What to eat?',
        pollOptions: const [opt1, opt2],
        isAnonymousPoll: false,
        allowMultipleAnswers: true,
        pollClosed: false,
        timestamp: DateTime(2026, 8, 18),
      );

      expect(pollMsg.type, 'poll');
      expect(pollMsg.pollQuestion, 'What to eat?');
      expect(pollMsg.pollOptions.length, 2);
      expect(pollMsg.pollOptions.first.voterIds.length, 2);
      expect(pollMsg.allowMultipleAnswers, isTrue);

      final map = opt1.toMap();
      expect(map['text'], 'Pizza');
      final restored = PollOption.fromMap(map);
      expect(restored.text, 'Pizza');
      expect(restored.voterIds, ['user-1', 'user-2']);
    });

    test(
      'ChatMessage supports starred messages, cooking session invites, and locations',
      () {
        final msg = ChatMessage(
          id: 'rich-1',
          senderId: 'user-1',
          text: 'Live Cooking',
          type: 'cooking_session',
          cookingSessionId: 'sess-100',
          cookingRecipeTitle: 'Creamy Carbonara',
          cookingStepCount: 6,
          starredByUserIds: ['user-1', 'user-2'],
          locationLatitude: -6.2088,
          locationLongitude: 106.8456,
          locationName: 'Central Market',
          timestamp: DateTime(2026, 8, 18),
        );

        expect(msg.type, 'cooking_session');
        expect(msg.cookingRecipeTitle, 'Creamy Carbonara');
        expect(msg.cookingStepCount, 6);
        expect(msg.starredByUserIds.contains('user-2'), isTrue);
        expect(msg.locationLatitude, -6.2088);
        expect(msg.locationName, 'Central Market');
      },
    );

    test(
      'ChatMessage supports pantry items, shopping lists, bites, and history items',
      () {
        final pantryMsg = ChatMessage(
          id: 'pantry-1',
          senderId: 'user-1',
          text: '🥕 Organic Carrots (500 g)',
          type: 'pantry_item',
          pantryItemName: 'Organic Carrots',
          pantryItemAmount: 500,
          pantryItemUnit: 'g',
          pantryItemLocation: 'Fridge',
          pantryItemExpiryDays: 3,
          timestamp: DateTime(2026, 8, 19),
        );
        expect(pantryMsg.type, 'pantry_item');
        expect(pantryMsg.pantryItemName, 'Organic Carrots');
        expect(pantryMsg.pantryItemAmount, 500);
        expect(pantryMsg.pantryItemLocation, 'Fridge');
        expect(pantryMsg.pantryItemExpiryDays, 3);

        final shoppingMsg = ChatMessage(
          id: 'shop-1',
          senderId: 'user-1',
          text: '🛒 Weekend Groceries',
          type: 'shopping_list',
          shoppingListTitle: 'Weekend Groceries',
          shoppingListItems: ['2x Whole Milk', '1kg Pasta', '6 Eggs'],
          shoppingListEstimatedCost: 14.50,
          shoppingListCurrency: '\$',
          timestamp: DateTime(2026, 8, 19),
        );
        expect(shoppingMsg.type, 'shopping_list');
        expect(shoppingMsg.shoppingListItems.length, 3);
        expect(shoppingMsg.shoppingListEstimatedCost, 14.50);

        final biteMsg = ChatMessage(
          id: 'bite-1',
          senderId: 'user-1',
          text: '🎬 Crispy Garlic Bread',
          type: 'video_post',
          videoPostId: 'bite-99',
          videoPostTitle: 'Crispy Garlic Bread',
          videoPostThumbnailUrl: 'https://example.com/thumb.jpg',
          videoPostAuthorName: 'chef_mario',
          videoPostDurationSeconds: 45,
          timestamp: DateTime(2026, 8, 19),
        );
        expect(biteMsg.type, 'video_post');
        expect(biteMsg.videoPostId, 'bite-99');
        expect(biteMsg.videoPostDurationSeconds, 45);

        final historyMsg = ChatMessage(
          id: 'hist-1',
          senderId: 'user-1',
          text: '📜 Cooked Spaghetti Bolognese',
          type: 'history_item',
          historyId: 'hist-55',
          historyType: 'cooking',
          historyTitle: 'Spaghetti Bolognese',
          historySubtitle: '4 servings · 35 mins',
          historyItems: ['Spaghetti', 'Minced Beef', 'Tomato Sauce'],
          timestamp: DateTime(2026, 8, 19),
        );
        expect(historyMsg.type, 'history_item');
        expect(historyMsg.historyType, 'cooking');
        expect(historyMsg.historyItems.length, 3);

        const checklistItem1 = ChecklistItem(
          id: 'chk-1',
          text: 'Buy charcoal',
          isCompleted: true,
          completedByUserId: 'user-2',
          completedByUserName: 'Bob',
        );
        const checklistItem2 = ChecklistItem(
          id: 'chk-2',
          text: 'Marinate chicken wings',
        );

        final checklistMsg = ChatMessage(
          id: 'chkmsg-1',
          senderId: 'user-1',
          text: '📝 Sunday BBQ Tasks',
          type: 'checklist',
          checklistTitle: 'Sunday BBQ Tasks',
          checklistItems: [checklistItem1, checklistItem2],
          isChecklistCompleted: false,
          timestamp: DateTime(2026, 8, 19),
        );

        expect(checklistMsg.type, 'checklist');
        expect(checklistMsg.checklistTitle, 'Sunday BBQ Tasks');
        expect(checklistMsg.checklistItems.length, 2);
        expect(checklistMsg.checklistItems.first.isCompleted, isTrue);
        expect(checklistMsg.checklistItems.first.completedByUserName, 'Bob');
        expect(checklistMsg.checklistItems.last.isCompleted, isFalse);
      },
    );

    test(
      'ChatRoom clearedAt properly filters lastMessage, lastMessageTime, and unreadCount per user',
      () {
        final messageTime = DateTime(2026, 9, 8, 10, 0);
        final user1ClearTime = DateTime(
          2026,
          9,
          8,
          10,
          30,
        ); // Cleared AFTER message
        final user2ClearTime = DateTime(
          2026,
          9,
          8,
          9,
          30,
        ); // Cleared BEFORE message

        final room = ChatRoom(
          id: 'room-1',
          participantIds: const ['user-1', 'user-2', 'user-3'],
          participantNames: const {
            'user-1': 'Alice',
            'user-2': 'Bob',
            'user-3': 'Charlie',
          },
          lastMessage: 'Hello everyone!',
          lastMessageTime: messageTime,
          unreadCounts: const {'user-1': 2, 'user-2': 1, 'user-3': 3},
          clearedAt: {'user-1': user1ClearTime, 'user-2': user2ClearTime},
        );

        // User 1 cleared after the message: should see no last message, no time, 0 unread
        expect(room.lastMessageFor('user-1'), isNull);
        expect(room.lastMessageTimeFor('user-1'), isNull);
        expect(room.unreadCountFor('user-1'), equals(0));

        // User 2 cleared before the message (new message arrived after deletion): should see message, time, and unread count
        expect(room.lastMessageFor('user-2'), equals('Hello everyone!'));
        expect(room.lastMessageTimeFor('user-2'), equals(messageTime));
        expect(room.unreadCountFor('user-2'), equals(1));

        // User 3 never cleared: sees everything intact
        expect(room.lastMessageFor('user-3'), equals('Hello everyone!'));
        expect(room.lastMessageTimeFor('user-3'), equals(messageTime));
        expect(room.unreadCountFor('user-3'), equals(3));
      },
    );

    test(
      'ChatRoom supports groupDescription, createdBy, and activeCallId with copyWith',
      () {
        const room = ChatRoom(
          id: 'group-2',
          participantIds: ['admin-1', 'member-1', 'member-2'],
          participantNames: {
            'admin-1': 'Chef Alex',
            'member-1': 'Sous Sam',
            'member-2': 'Baker Ben',
          },
          isGroup: true,
          groupName: 'Kitchen Team',
          groupAvatarUrl: 'https://example.com/avatar.jpg',
          groupDescription: 'Official group for weekend menu planning',
          createdBy: 'admin-1',
          adminUserIds: ['admin-1'],
          activeCallId: 'call-101',
        );

        expect(room.isGroup, isTrue);
        expect(room.groupName, 'Kitchen Team');
        expect(room.groupAvatarUrl, 'https://example.com/avatar.jpg');
        expect(
          room.groupDescription,
          'Official group for weekend menu planning',
        );
        expect(room.createdBy, 'admin-1');
        expect(room.adminUserIds, ['admin-1']);
        expect(room.activeCallId, 'call-101');

        // Test copyWith
        final updated = room.copyWith(
          groupName: 'Master Chefs',
          clearActiveCallId: true,
          adminUserIds: ['admin-1', 'member-1'],
        );

        expect(updated.groupName, 'Master Chefs');
        expect(updated.activeCallId, isNull);
        expect(updated.adminUserIds.contains('member-1'), isTrue);
        expect(
          updated.groupDescription,
          'Official group for weekend menu planning',
        );
        expect(updated.createdBy, 'admin-1');
      },
    );

    test(
      'CallSession supports group call fields and active participant tracking',
      () {
        final now = DateTime(2026, 9, 10, 14, 0);
        final session = CallSession(
          id: 'call-group-1',
          roomId: 'group-2',
          callerId: 'admin-1',
          callerName: 'Chef Alex',
          callerAvatarUrl: 'https://example.com/alex.jpg',
          receiverId: '',
          receiverName: 'Kitchen Team',
          type: CallType.video,
          status: CallStatus.calling,
          createdAt: now,
          isGroupCall: true,
          groupName: 'Kitchen Team',
          groupAvatarUrl: 'https://example.com/avatar.jpg',
          participantIds: const ['admin-1', 'member-1', 'member-2'],
          activeParticipantIds: const ['admin-1'],
        );

        expect(session.isGroupCall, isTrue);
        expect(session.groupName, 'Kitchen Team');
        expect(session.groupAvatarUrl, 'https://example.com/avatar.jpg');
        expect(session.participantIds.length, 3);
        expect(session.activeParticipantIds, ['admin-1']);
        expect(session.status, CallStatus.calling);

        // Connected with additional participant
        final connected = session.copyWith(
          status: CallStatus.connected,
          activeParticipantIds: ['admin-1', 'member-1'],
          connectedAt: now.add(const Duration(seconds: 5)),
        );

        expect(connected.status, CallStatus.connected);
        expect(connected.activeParticipantIds.length, 2);
        expect(connected.connectedAt, isNotNull);

        // Call ended
        final ended = connected.copyWith(
          status: CallStatus.ended,
          activeParticipantIds: [],
          endedAt: now.add(const Duration(minutes: 5)),
          durationSeconds: 295,
        );

        expect(ended.status, CallStatus.ended);
        expect(ended.activeParticipantIds, isEmpty);
        expect(ended.durationSeconds, 295);
      },
    );

    test(
      'ChatRoom supports lastMessageSenderId, lastMessageSenderName, and effective per-user last sender query',
      () {
        final messageTime = DateTime(2026, 9, 10, 14, 30);
        final room = ChatRoom(
          id: 'room-1',
          participantIds: const ['user-1', 'user-2'],
          participantNames: const {'user-1': 'Alice', 'user-2': 'Bob'},
          lastMessage: 'Sounds great!',
          lastMessageTime: messageTime,
          lastMessageSenderId: 'user-1',
          lastMessageSenderName: 'Alice',
          lastMessageStatus: 'sent',
          clearedAt: {
            'user-2': DateTime(
              2026,
              9,
              10,
              15,
              0,
            ), // Bob cleared after last message
          },
        );

        expect(room.lastMessageSenderId, 'user-1');
        expect(room.lastMessageSenderName, 'Alice');
        expect(room.lastMessageStatus, 'sent');

        // For Alice (not cleared)
        expect(room.lastMessageFor('user-1'), 'Sounds great!');
        expect(room.lastMessageSenderIdFor('user-1'), 'user-1');
        expect(room.lastMessageSenderNameFor('user-1'), 'Alice');

        // For Bob (cleared history after the message)
        expect(room.lastMessageFor('user-2'), isNull);
        expect(room.lastMessageSenderIdFor('user-2'), isNull);
        expect(room.lastMessageSenderNameFor('user-2'), isNull);

        // copyWith updates fields
        final updated = room.copyWith(
          lastMessage: 'See you tomorrow',
          lastMessageSenderId: 'user-2',
          lastMessageSenderName: 'Bob',
          lastMessageStatus: 'delivered',
        );
        expect(updated.lastMessageSenderId, 'user-2');
        expect(updated.lastMessageSenderName, 'Bob');
        expect(updated.lastMessageStatus, 'delivered');
      },
    );
  });
}
