import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/data/services/chat_sticker_gif_service.dart';
import 'package:slera/features/chat/domain/entities/chat_gif.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/domain/entities/chat_sticker.dart';
import 'package:slera/features/chat/domain/services/chat_emoji_dataset.dart';
import 'package:slera/features/chat/presentation/providers/chat_media_assets_provider.dart';

class _RecordingHttpAdapter implements HttpClientAdapter {
  _RecordingHttpAdapter(this._statusCode, this._bodyJson);

  final int _statusCode;
  final Map<String, dynamic> _bodyJson;
  final List<Uri> requestedUris = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestedUris.add(options.uri);
    final payload = utf8.encode(jsonEncode(_bodyJson));
    return ResponseBody.fromBytes(
      payload,
      _statusCode,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Chat Emoji Dataset & Search Tests', () {
    test('Categories cover core Unicode classifications', () {
      const categories = ChatEmojiDataset.categories;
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

    test('ChatMediaAssetsState starts with empty favorites and recents', () {
      const state = ChatMediaAssetsState();
      expect(state.favoriteEmojis, isEmpty);
      expect(state.recentEmojis, isEmpty);
      expect(state.favoriteStickerIds, isEmpty);
      expect(state.recentStickerIds, isEmpty);
      expect(state.savedGifIds, isEmpty);
      expect(state.recentGifIds, isEmpty);
      expect(state.customStickers, isEmpty);
      expect(state.remoteStickers, isEmpty);
      expect(state.remoteGifs, isEmpty);
      expect(state.cachedStickersById, isEmpty);
      expect(state.cachedGifsById, isEmpty);
    });
  });

  group('ChatStickerGifService Open-Source Packs & API Parsing Tests', () {
    test('Converts emojis to Noto and OpenMoji codepoints accurately', () {
      expect(ChatStickerGifService.emojiToNotoCodepoint('🔥'), '1f525');
      expect(ChatStickerGifService.emojiToOpenMojiCodepoint('🔥'), '1F525');

      // Handles variation selectors (FE0F)
      expect(ChatStickerGifService.emojiToNotoCodepoint('❤️'), '2764');

      // Handles ZWJ sequences (Chef)
      expect(
        ChatStickerGifService.emojiToNotoCodepoint('👨‍🍳'),
        '1f468_200d_1f373',
      );
      expect(
        ChatStickerGifService.emojiToOpenMojiCodepoint('👨‍🍳'),
        '1F468-200D-1F373',
      );

      expect(
        ChatStickerGifService.notoAnimatedStickerUrl('1f525'),
        'https://fonts.gstatic.com/s/e/notoemoji/latest/1f525/512.gif',
      );
      expect(
        ChatStickerGifService.openMojiStickerUrl('1F355'),
        'https://cdn.jsdelivr.net/gh/hfg-gmuend/openmoji@latest/color/618x618/1F355.png',
      );
    });

    test(
      'Provides 6 open-source sticker packs and 60+ transparent stickers',
      () {
        expect(ChatStickerGifService.stickerPacks.length, 6);
        expect(
          ChatStickerGifService.openSourceStickers.length,
          greaterThanOrEqualTo(60),
        );

        for (final sticker in ChatStickerGifService.openSourceStickers) {
          expect(sticker.id.isNotEmpty, isTrue);
          expect(sticker.name.isNotEmpty, isTrue);
          expect(
            sticker.imageUrl.startsWith(
                  'https://fonts.gstatic.com/s/e/notoemoji/latest/',
                ) ||
                sticker.imageUrl.startsWith(
                  'https://cdn.jsdelivr.net/gh/hfg-gmuend/openmoji@latest/',
                ),
            isTrue,
          );
        }
      },
    );

    test('Parses Tenor V1 GIF and Sticker JSON payloads', () {
      final sampleTenorPayload = <String, dynamic>{
        'results': [
          {
            'id': '998877',
            'content_description': 'Chef Cooking Pasta',
            'tags': ['chef', 'cooking', 'pasta'],
            'media': [
              {
                'gif': {
                  'url': 'https://media.tenor.com/abc/chef.gif',
                  'dims': [498, 280],
                },
                'tinygif': {
                  'url': 'https://media.tenor.com/abc/chef_tiny.gif',
                  'dims': [220, 124],
                },
                'gif_transparent': {
                  'url': 'https://media.tenor.com/abc/chef_trans.gif',
                },
              },
            ],
          },
        ],
      };

      final parsedGifs = ChatStickerGifService.parseTenorGifResponse(
        sampleTenorPayload,
        category: 'Cooking',
      );
      expect(parsedGifs.length, 1);
      expect(parsedGifs.first.id, 'tenor_998877');
      expect(parsedGifs.first.title, 'Chef Cooking Pasta');
      expect(parsedGifs.first.url, 'https://media.tenor.com/abc/chef.gif');
      expect(
        parsedGifs.first.previewUrl,
        'https://media.tenor.com/abc/chef_tiny.gif',
      );
      expect(parsedGifs.first.category, 'Cooking');

      final parsedStickers = ChatStickerGifService.parseTenorStickerResponse(
        sampleTenorPayload,
      );
      expect(parsedStickers.length, 1);
      expect(parsedStickers.first.id, 'tenor_stk_998877');
      expect(parsedStickers.first.name, 'Chef Cooking Pasta');
      expect(
        parsedStickers.first.imageUrl,
        'https://media.tenor.com/abc/chef_trans.gif',
      );
    });

    test('Parses Giphy V1 GIF and Sticker JSON payloads', () {
      final sampleGiphyPayload = <String, dynamic>{
        'data': [
          {
            'id': 'xUPGcl3ijl0vAEyIDK',
            'title': 'Pizza Time GIF',
            'images': {
              'original': {
                'url': 'https://media.giphy.com/media/xUPG/giphy.gif',
                'width': '480',
                'height': '360',
              },
              'fixed_width': {
                'url': 'https://media.giphy.com/media/xUPG/200w.gif',
                'width': '200',
                'height': '150',
              },
              'fixed_width_small': {
                'url': 'https://media.giphy.com/media/xUPG/100w.gif',
              },
            },
          },
        ],
      };

      final parsedGifs = ChatStickerGifService.parseGiphyGifResponse(
        sampleGiphyPayload,
        category: 'Food',
      );
      expect(parsedGifs.length, 1);
      expect(parsedGifs.first.id, 'giphy_xUPGcl3ijl0vAEyIDK');
      expect(parsedGifs.first.title, 'Pizza Time GIF');
      expect(
        parsedGifs.first.url,
        'https://media.giphy.com/media/xUPG/giphy.gif',
      );
      expect(
        parsedGifs.first.previewUrl,
        'https://media.giphy.com/media/xUPG/200w.gif',
      );

      final parsedStickers = ChatStickerGifService.parseGiphyStickerResponse(
        sampleGiphyPayload,
      );
      expect(parsedStickers.length, 1);
      expect(parsedStickers.first.id, 'giphy_stk_xUPGcl3ijl0vAEyIDK');
      expect(parsedStickers.first.name, 'Pizza Time GIF');
    });

    test('Parses Tenor V2 media_formats GIF and Sticker JSON payloads', () {
      final sampleTenorV2Payload = <String, dynamic>{
        'results': [
          {
            'id': 'v2_556677',
            'content_description': 'Sizzling Wok Noodles',
            'media_formats': {
              'gif': {
                'url': 'https://media.tenor.com/v2/wok.gif',
              },
              'tinygif': {
                'url': 'https://media.tenor.com/v2/wok_tiny.gif',
              },
              'tinygif_transparent': {
                'url': 'https://media.tenor.com/v2/wok_stk.gif',
              },
            },
          },
        ],
      };

      final parsedGifs = ChatStickerGifService.parseTenorGifResponse(
        sampleTenorV2Payload,
        category: 'Cooking',
      );
      expect(parsedGifs.length, 1);
      expect(parsedGifs.first.id, 'tenor_v2_556677');
      expect(parsedGifs.first.title, 'Sizzling Wok Noodles');
      expect(parsedGifs.first.url, 'https://media.tenor.com/v2/wok.gif');
      expect(
        parsedGifs.first.previewUrl,
        'https://media.tenor.com/v2/wok_tiny.gif',
      );
      expect(parsedGifs.first.category, 'Cooking');

      final parsedStickers = ChatStickerGifService.parseTenorStickerResponse(
        sampleTenorV2Payload,
      );
      expect(parsedStickers.length, 1);
      expect(parsedStickers.first.id, 'tenor_stk_v2_556677');
      expect(
        parsedStickers.first.imageUrl,
        'https://media.tenor.com/v2/wok_stk.gif',
      );
    });

    test(
      'Skips remote HTTP requests completely when no GIF API keys are configured',
      () async {
        final adapter = _RecordingHttpAdapter(403, const {'error': 'blocked'});
        final dio = Dio()..httpClientAdapter = adapter;
        final service = ChatStickerGifService(
          dio: dio,
          giphyApiKey: '',
          tenorApiKey: '',
        );

        expect(service.hasLiveGifProvider, isFalse);

        final trending = await service.fetchTrendingGifs();
        final searchResults = await service.searchGifs('coffee');
        final stickerResults = await service.searchStickers('pizza');

        expect(trending, ChatStickerGifService.fallbackGifs);
        expect(searchResults.any((g) => g.id == 'gif_coffee_pour'), isTrue);
        expect(stickerResults, isNotEmpty);
        expect(adapter.requestedUris, isEmpty);
      },
    );

    test(
      'Disables live provider after HTTP 403 and avoids repeated failed calls',
      () async {
        final adapter = _RecordingHttpAdapter(
          403,
          const {'error': 'forbidden'},
        );
        final dio = Dio()..httpClientAdapter = adapter;
        final service = ChatStickerGifService(
          dio: dio,
          giphyApiKey: '',
          tenorApiKey: 'test-key-403',
        );

        expect(service.hasLiveGifProvider, isTrue);

        final first = await service.fetchTrendingGifs();
        expect(first, ChatStickerGifService.fallbackGifs);
        expect(adapter.requestedUris.length, 1);
        expect(
          adapter.requestedUris.first.toString(),
          startsWith('https://tenor.googleapis.com/v2/featured'),
        );
        expect(service.hasLiveGifProvider, isFalse);

        final second = await service.fetchTrendingGifs();
        final search = await service.searchGifs('cooking');
        expect(second, ChatStickerGifService.fallbackGifs);
        expect(search, isNotEmpty);
        expect(adapter.requestedUris.length, 1);
      },
    );

    test('filterFallbackGifs matches categories, multi-word queries, and tokens', () {
      final cookingByCategory = ChatStickerGifService.filterFallbackGifs(
        'cooking chef kitchen',
        category: 'Cooking',
      );
      expect(cookingByCategory, isNotEmpty);
      expect(
        cookingByCategory.every((g) => g.category == 'Cooking' || g.tags.contains('chef') || g.tags.contains('cook') || g.tags.contains('cooking') || g.title.toLowerCase().contains('cook')),
        isTrue,
      );

      final coffeeMatches = ChatStickerGifService.filterFallbackGifs('coffee');
      expect(coffeeMatches.map((g) => g.id), contains('gif_coffee_pour'));

      final noMatch = ChatStickerGifService.filterFallbackGifs('zzzznotarealgif123');
      expect(noMatch, isEmpty);
    });
  });
}
