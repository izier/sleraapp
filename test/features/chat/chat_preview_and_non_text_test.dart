import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';

void main() {
  group('ChatMessage previewSnippet and previewImageUrl Tests', () {
    test('formats text message correctly', () {
      final msg = ChatMessage(
        id: '1',
        senderId: 'user1',
        text: 'Hello world!',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(msg.previewSnippet, 'Hello world!');
      expect(msg.previewImageUrl, isNull);
    });

    test('formats image message with and without caption', () {
      final msgNoCaption = ChatMessage(
        id: '2',
        senderId: 'user1',
        text: '',
        type: 'image',
        imageUrl: 'https://example.com/pic.jpg',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(msgNoCaption.previewSnippet, '📷 Photo');
      expect(msgNoCaption.previewImageUrl, 'https://example.com/pic.jpg');

      final msgWithCaption = ChatMessage(
        id: '3',
        senderId: 'user1',
        text: 'Dinner tonight',
        type: 'image',
        imageUrl: 'https://example.com/pic.jpg',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(msgWithCaption.previewSnippet, '📷 Dinner tonight');
    });

    test('formats video, voice, recipe, location, and poll messages', () {
      final videoMsg = ChatMessage(
        id: '4',
        senderId: 'user1',
        text: '',
        type: 'video',
        videoUrl: 'https://example.com/vid.mp4',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(videoMsg.previewSnippet, '🎥 Video');

      final voiceMsg = ChatMessage(
        id: '5',
        senderId: 'user1',
        text: '',
        type: 'voice',
        audioUrl: 'https://example.com/audio.m4a',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(voiceMsg.previewSnippet, '🎤 Voice note');

      final recipeMsg = ChatMessage(
        id: '6',
        senderId: 'user1',
        text: '',
        type: 'recipe',
        recipeId: 'rec-123',
        recipeTitle: 'Beef Rendang',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(recipeMsg.previewSnippet, '🍳 Recipe: Beef Rendang');

      final locationMsg = ChatMessage(
        id: '7',
        senderId: 'user1',
        text: '',
        type: 'location',
        locationName: 'Central Park',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(locationMsg.previewSnippet, '📍 Location: Central Park');

      final pollMsg = ChatMessage(
        id: '8',
        senderId: 'user1',
        text: '',
        type: 'poll',
        pollQuestion: 'What should we cook?',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(pollMsg.previewSnippet, '📊 Poll: What should we cook?');
    });

    test('formats ephemeral and view once messages', () {
      final viewOnceMsg = ChatMessage(
        id: '9',
        senderId: 'user1',
        text: '',
        type: 'image',
        isViewOnce: true,
        timestamp: DateTime(2026, 9, 8),
      );
      expect(viewOnceMsg.previewSnippet, '🔒 View Once');

      final timedMsg = ChatMessage(
        id: '10',
        senderId: 'user1',
        text: '',
        type: 'image',
        ephemeralSeconds: 15,
        timestamp: DateTime(2026, 9, 8),
      );
      expect(timedMsg.previewSnippet, '⏱️ Timed message');
    });

    test('formats checklist, shopping list, pantry item, and bite', () {
      final checklistMsg = ChatMessage(
        id: '11',
        senderId: 'user1',
        text: '',
        type: 'checklist',
        checklistTitle: 'Party Groceries',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(checklistMsg.previewSnippet, '📝 Checklist: Party Groceries');

      final shoppingMsg = ChatMessage(
        id: '12',
        senderId: 'user1',
        text: '',
        type: 'shopping_list',
        shoppingListTitle: 'Supermarket',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(shoppingMsg.previewSnippet, '🛒 List: Supermarket');

      final pantryMsg = ChatMessage(
        id: '13',
        senderId: 'user1',
        text: '',
        type: 'pantry_item',
        pantryItemName: 'Garlic',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(pantryMsg.previewSnippet, '🥕 Pantry: Garlic');

      final biteMsg = ChatMessage(
        id: '14',
        senderId: 'user1',
        text: '',
        type: 'video_post',
        videoPostTitle: 'Crispy Fried Chicken',
        timestamp: DateTime(2026, 9, 8),
      );
      expect(biteMsg.previewSnippet, '🎬 Bite: Crispy Fried Chicken');
    });
  });
}
