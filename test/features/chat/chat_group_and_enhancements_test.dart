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

    test('ChatRoom supports pinnedByUsers, mutedByUsers, and deletedForUsers', () {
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
      const opt1 = PollOption(id: 'opt_1', text: 'Pizza', voterIds: ['user-1', 'user-2']);
      const opt2 = PollOption(id: 'opt_2', text: 'Burgers', voterIds: ['user-3']);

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

    test('ChatMessage supports starred messages, cooking session invites, and locations', () {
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
    });

    test('ChatMessage supports pantry items, shopping lists, bites, and history items', () {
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
    });
  });
}

