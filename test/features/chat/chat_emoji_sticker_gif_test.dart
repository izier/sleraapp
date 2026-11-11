import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/domain/entities/chat_gif.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/domain/entities/chat_sticker.dart';
import 'package:slera/features/chat/domain/services/chat_emoji_dataset.dart';
import 'package:slera/features/chat/presentation/providers/chat_media_assets_provider.dart';

void main() {
  group('Chat Emoji Dataset & Search Tests', () {
    test('Categories cover core Unicode classifications', () {
      final categories = ChatEmojiDataset.categories;
      expect(categories.length, greaterThanOrEqualTo(7));

      final categoryIds = categories.map((c) => c.id).toSet();
      expect(
        categoryIds,
        containsAll([
          'smileys',
          'gestures',
          'food',
          'animals',
          'activities',
          'travel',
          'objects',
        ]),
      );

      // Verify each category has emojis
      for (final cat in categories) {
        expect(cat.emojis.isNotEmpty, isTrue);
      }
    });

    test('Search finds emojis by keyword, synonym, and direct match', () {
      final pizzaResults = ChatEmojiDataset.search('pizza');
      expect(pizzaResults, contains('🍕'));

      final fireResults = ChatEmojiDataset.search('fire');
      expect(fireResults, contains('🔥'));

      final apiResults = ChatEmojiDataset.search('api');
      expect(apiResults, contains('🔥'));

      final catResults = ChatEmojiDataset.search('cat');
      expect(catResults, contains('🐱'));

      final heartResults = ChatEmojiDataset.search('heart');
      expect(heartResults, contains('❤️'));

      // Direct emoji lookup
      final directHeart = ChatEmojiDataset.search('❤️');
      expect(directHeart, contains('❤️'));

      // Empty query returns empty list
      expect(ChatEmojiDataset.search(''), isEmpty);
      expect(ChatEmojiDataset.search('   '), isEmpty);
    });
  });

  group('ChatSticker & ChatGif Entity Tests', () {
    test('ChatSticker assetPath resolves localPath over imageUrl', () {
      const localSticker = ChatSticker(
        id: 's1',
        name: 'Chef Hat',
        packName: 'Kitchen',
        imageUrl: 'https://example.com/hat.png',
        localPath: '/data/user/0/stickers/hat.png',
      );
      expect(localSticker.assetPath, '/data/user/0/stickers/hat.png');

      const remoteSticker = ChatSticker(
        id: 's2',
        name: 'Flame',
        packName: 'Cooking',
        imageUrl: 'https://example.com/flame.png',
      );
      expect(remoteSticker.assetPath, 'https://example.com/flame.png');
    });

    test('ChatSticker serialization round-trip', () {
      final original = ChatSticker(
        id: 's-custom-1',
        name: 'Tasty Burger',
        packName: 'My Stickers',
        imageUrl: 'assets/stickers/burger.png',
        localPath: '/local/burger.png',
        tags: ['food', 'burger', 'delicious'],
        isCustom: true,
        createdAt: DateTime(2026, 11, 10, 15, 30),
      );

      final map = original.toMap();
      final fromMap = ChatSticker.fromMap(map);

      expect(fromMap.id, original.id);
      expect(fromMap.name, original.name);
      expect(fromMap.packName, original.packName);
      expect(fromMap.imageUrl, original.imageUrl);
      expect(fromMap.localPath, original.localPath);
      expect(fromMap.tags, original.tags);
      expect(fromMap.isCustom, original.isCustom);
      expect(fromMap.assetPath, original.assetPath);
    });

    test('ChatGif serialization and effectivePreviewUrl', () {
      const withPreview = ChatGif(
        id: 'g1',
        title: 'Cheese Pull',
        url: 'https://example.com/pizza.gif',
        previewUrl: 'https://example.com/pizza_preview.gif',
        category: 'Food',
        tags: ['pizza', 'cheese'],
      );
      expect(
        withPreview.effectivePreviewUrl,
        'https://example.com/pizza_preview.gif',
      );

      const withoutPreview = ChatGif(
        id: 'g2',
        title: 'Salt Bae',
        url: 'https://example.com/salt.gif',
      );
      expect(
        withoutPreview.effectivePreviewUrl,
        'https://example.com/salt.gif',
      );

      final map = withPreview.toMap();
      final fromMap = ChatGif.fromMap(map);
      expect(fromMap.id, withPreview.id);
      expect(fromMap.title, withPreview.title);
      expect(fromMap.url, withPreview.url);
      expect(fromMap.previewUrl, withPreview.previewUrl);
      expect(fromMap.category, withPreview.category);
      expect(fromMap.tags, withPreview.tags);
    });
  });

  group('ChatMessage Preview Snippet for Sticker & GIF', () {
    test('formats sticker message with and without caption', () {
      final stickerNoText = ChatMessage(
        id: 'st-1',
        senderId: 'user1',
        text: '',
        type: 'sticker',
        imageUrl: 'assets/stickers/chef.png',
        timestamp: DateTime(2026, 11, 10),
      );
      expect(stickerNoText.previewSnippet, '🏷️ Sticker');

      final stickerWithText = ChatMessage(
        id: 'st-2',
        senderId: 'user1',
        text: 'Slera Chef Hat',
        type: 'sticker',
        imageUrl: 'assets/stickers/chef.png',
        timestamp: DateTime(2026, 11, 10),
      );
      expect(stickerWithText.previewSnippet, '🏷️ Slera Chef Hat');
    });

    test('formats gif message with and without caption', () {
      final gifNoText = ChatMessage(
        id: 'gf-1',
        senderId: 'user1',
        text: '',
        type: 'gif',
        imageUrl: 'https://media.giphy.com/media/xUPGcl3ijl0vAEyIDK/giphy.gif',
        timestamp: DateTime(2026, 11, 10),
      );
      expect(gifNoText.previewSnippet, '👾 GIF');

      final gifWithText = ChatMessage(
        id: 'gf-2',
        senderId: 'user1',
        text: 'Flambé Flame',
        type: 'gif',
        imageUrl: 'https://media.giphy.com/media/xUPGcl3ijl0vAEyIDK/giphy.gif',
        timestamp: DateTime(2026, 11, 10),
      );
      expect(gifWithText.previewSnippet, '👾 Flambé Flame');
    });
  });

  group('ChatMediaAssets Defaults & Search Provider Tests', () {
    test('defaultStickers has non-empty kitchen collection', () {
      expect(ChatMediaAssetsNotifier.defaultStickers.isNotEmpty, isTrue);
      for (final sticker in ChatMediaAssetsNotifier.defaultStickers) {
        expect(sticker.id.isNotEmpty, isTrue);
        expect(sticker.name.isNotEmpty, isTrue);
        expect(sticker.assetPath.isNotEmpty, isTrue);
      }
    });

    test('defaultGifs has non-empty curated collection', () {
      expect(ChatMediaAssetsNotifier.defaultGifs.isNotEmpty, isTrue);
      for (final gif in ChatMediaAssetsNotifier.defaultGifs) {
        expect(gif.id.isNotEmpty, isTrue);
        expect(gif.url.isNotEmpty, isTrue);
        expect(gif.effectivePreviewUrl.isNotEmpty, isTrue);
      }
    });
  });
}
