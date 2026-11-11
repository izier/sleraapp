import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/chat_gif.dart';
import '../../domain/entities/chat_sticker.dart';

class ChatMediaAssetsState {
  const ChatMediaAssetsState({
    this.favoriteEmojis = const {},
    this.recentEmojis = const [],
    this.customStickers = const [],
    this.favoriteStickerIds = const {},
    this.recentStickerIds = const [],
    this.savedGifIds = const {},
    this.recentGifIds = const [],
  });

  final Set<String> favoriteEmojis;
  final List<String> recentEmojis;
  final List<ChatSticker> customStickers;
  final Set<String> favoriteStickerIds;
  final List<String> recentStickerIds;
  final Set<String> savedGifIds;
  final List<String> recentGifIds;

  ChatMediaAssetsState copyWith({
    Set<String>? favoriteEmojis,
    List<String>? recentEmojis,
    List<ChatSticker>? customStickers,
    Set<String>? favoriteStickerIds,
    List<String>? recentStickerIds,
    Set<String>? savedGifIds,
    List<String>? recentGifIds,
  }) {
    return ChatMediaAssetsState(
      favoriteEmojis: favoriteEmojis ?? this.favoriteEmojis,
      recentEmojis: recentEmojis ?? this.recentEmojis,
      customStickers: customStickers ?? this.customStickers,
      favoriteStickerIds: favoriteStickerIds ?? this.favoriteStickerIds,
      recentStickerIds: recentStickerIds ?? this.recentStickerIds,
      savedGifIds: savedGifIds ?? this.savedGifIds,
      recentGifIds: recentGifIds ?? this.recentGifIds,
    );
  }
}

class ChatMediaAssetsNotifier extends Notifier<ChatMediaAssetsState> {
  static const _boxName = 'chat_assets';
  static const _favEmojisKey = 'fav_emojis';
  static const _recentEmojisKey = 'recent_emojis';
  static const _customStickersKey = 'custom_stickers';
  static const _favStickersKey = 'fav_stickers';
  static const _recentStickersKey = 'recent_stickers';
  static const _savedGifsKey = 'saved_gifs';
  static const _recentGifsKey = 'recent_gifs';

  Box? _box;

  static const List<ChatSticker> defaultStickers = [
    // Slera Kitchen Chef Pack
    ChatSticker(
      id: 'slera_chef_hat',
      name: 'Chef Hat Salute',
      packName: 'Slera Chefs',
      imageUrl:
          'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?w=300&q=80',
      tags: ['chef', 'cook', 'cooking', 'hat', 'masak', 'koki'],
    ),
    ChatSticker(
      id: 'slera_sizzle_pan',
      name: 'Sizzling Wok',
      packName: 'Slera Chefs',
      imageUrl:
          'https://images.unsplash.com/photo-1556910103-1c02745aae4d?w=300&q=80',
      tags: ['pan', 'fire', 'wok', 'sizzle', 'tumis', 'goreng'],
    ),
    ChatSticker(
      id: 'slera_delicious_meal',
      name: 'Chef Kiss Delicious',
      packName: 'Slera Chefs',
      imageUrl:
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=300&q=80',
      tags: ['delicious', 'yummy', 'enak', 'lezat', 'salad', 'food'],
    ),
    ChatSticker(
      id: 'slera_coffee_steam',
      name: 'Steaming Coffee',
      packName: 'Slera Chefs',
      imageUrl:
          'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=300&q=80',
      tags: ['coffee', 'warm', 'morning', 'kopi', 'santai'],
    ),
    ChatSticker(
      id: 'slera_sweet_bakery',
      name: 'Fresh Croissant',
      packName: 'Slera Chefs',
      imageUrl:
          'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=300&q=80',
      tags: ['croissant', 'bread', 'bakery', 'roti', 'kue'],
    ),
    ChatSticker(
      id: 'slera_spicy_chili',
      name: 'Extra Hot Chili',
      packName: 'Slera Chefs',
      imageUrl:
          'https://images.unsplash.com/photo-1588252303782-cb80119abd6d?w=300&q=80',
      tags: ['spicy', 'hot', 'chili', 'pedas', 'cabai', 'sambal'],
    ),
    // Foodie Reactions Pack
    ChatSticker(
      id: 'foodie_yum_avocado',
      name: 'Avocado Joy',
      packName: 'Foodie Reactions',
      imageUrl:
          'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=300&q=80',
      tags: ['avocado', 'happy', 'alpukat', 'healthy', 'sehat'],
    ),
    ChatSticker(
      id: 'foodie_pizza_slice',
      name: 'Cheesy Pizza Slice',
      packName: 'Foodie Reactions',
      imageUrl:
          'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=300&q=80',
      tags: ['pizza', 'cheese', 'party', 'makan', 'keju'],
    ),
    ChatSticker(
      id: 'foodie_burger_stacked',
      name: 'Juicy Burger',
      packName: 'Foodie Reactions',
      imageUrl:
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=300&q=80',
      tags: ['burger', 'beef', 'juicy', 'kenyang'],
    ),
    ChatSticker(
      id: 'foodie_ramen_bowl',
      name: 'Hot Ramen Soup',
      packName: 'Foodie Reactions',
      imageUrl:
          'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=300&q=80',
      tags: ['ramen', 'soup', 'mie', 'kuah', 'hangat'],
    ),
    ChatSticker(
      id: 'foodie_dessert_icecream',
      name: 'Sweet Ice Cream',
      packName: 'Foodie Reactions',
      imageUrl:
          'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=300&q=80',
      tags: ['icecream', 'sweet', 'eskrim', 'manis', 'dingin'],
    ),
    ChatSticker(
      id: 'foodie_cheers_drinks',
      name: 'Celebration Toast',
      packName: 'Foodie Reactions',
      imageUrl:
          'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?w=300&q=80',
      tags: ['toast', 'cheers', 'drink', 'minum', 'selamat'],
    ),
  ];

  static const List<ChatGif> defaultGifs = [
    ChatGif(
      id: 'gif_chef_cooking',
      title: 'Chef Flambé Flame',
      url: 'https://media.giphy.com/media/xUPGcl3ijl0vAEyIDK/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/xUPGcl3ijl0vAEyIDK/200w.gif',
      category: 'Cooking',
      tags: ['cooking', 'flame', 'chef', 'fire', 'masak', 'api'],
    ),
    ChatGif(
      id: 'gif_salt_bae',
      title: 'Seasoning with Style',
      url: 'https://media.giphy.com/media/3o7P4F86TAI9Kz7XYk/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/3o7P4F86TAI9Kz7XYk/200w.gif',
      category: 'Cooking',
      tags: ['salt', 'seasoning', 'chef', 'garam', 'bumbu', 'style'],
    ),
    ChatGif(
      id: 'gif_pizza_pull',
      title: 'Melted Cheese Pull',
      url: 'https://media.giphy.com/media/4ayiIWaq2VULC/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/4ayiIWaq2VULC/200w.gif',
      category: 'Food',
      tags: ['pizza', 'cheese', 'pull', 'keju', 'lezat', 'makan'],
    ),
    ChatGif(
      id: 'gif_cat_chef',
      title: 'Kitten Cooking Master',
      url: 'https://media.giphy.com/media/unQ3IJU2RG7DO/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/unQ3IJU2RG7DO/200w.gif',
      category: 'Memes',
      tags: ['cat', 'kitten', 'cook', 'kucing', 'lucu', 'cute'],
    ),
    ChatGif(
      id: 'gif_mind_blown',
      title: 'Mind Blown Explosion',
      url: 'https://media.giphy.com/media/26ufdipQqU2lhNA4g/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/26ufdipQqU2lhNA4g/200w.gif',
      category: 'Reactions',
      tags: ['mind blown', 'shock', 'wow', 'kaget', 'gila', 'reaction'],
    ),
    ChatGif(
      id: 'gif_celebrate_confetti',
      title: 'Party Confetti Celebration',
      url: 'https://media.giphy.com/media/artj92V8o75VPL7AeQ/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/artj92V8o75VPL7AeQ/200w.gif',
      category: 'Celebration',
      tags: ['party', 'confetti', 'yay', 'pesta', 'selamat', 'hore'],
    ),
    ChatGif(
      id: 'gif_cheers_glasses',
      title: 'Glasses Clink Cheers',
      url: 'https://media.giphy.com/media/Zw3oBUuIg23EWuxv2C/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/Zw3oBUuIg23EWuxv2C/200w.gif',
      category: 'Celebration',
      tags: ['cheers', 'toast', 'drink', 'minum', 'tos', 'celebrate'],
    ),
    ChatGif(
      id: 'gif_thumbs_up_great',
      title: 'Approved Thumbs Up',
      url: 'https://media.giphy.com/media/111ebonMs90YLu/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/111ebonMs90YLu/200w.gif',
      category: 'Reactions',
      tags: ['thumbs up', 'good', 'agree', 'mantap', 'setuju', 'keren'],
    ),
    ChatGif(
      id: 'gif_drooling_homer',
      title: 'Drooling for Food',
      url: 'https://media.giphy.com/media/Zk9mW5OmXTz9e/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/Zk9mW5OmXTz9e/200w.gif',
      category: 'Reactions',
      tags: ['drool', 'hungry', 'food', 'ngiler', 'lapar', 'lezat'],
    ),
    ChatGif(
      id: 'gif_baking_cookies',
      title: 'Oven Fresh Cookies',
      url: 'https://media.giphy.com/media/3oEdv5e5Zd2eeoxyeQ/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/3oEdv5e5Zd2eeoxyeQ/200w.gif',
      category: 'Cooking',
      tags: ['baking', 'cookies', 'oven', 'kue', 'cokelat', 'manis'],
    ),
    ChatGif(
      id: 'gif_coffee_pour',
      title: 'Satisfying Latte Art Pour',
      url: 'https://media.giphy.com/media/d9NCTvsOC0D9adDVqQ/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/d9NCTvsOC0D9adDVqQ/200w.gif',
      category: 'Food',
      tags: ['coffee', 'latte', 'art', 'kopi', 'barista', 'santai'],
    ),
    ChatGif(
      id: 'gif_dancing_taco',
      title: 'Happy Dancing Food',
      url: 'https://media.giphy.com/media/EsDCYBUQM0KlO/giphy.gif',
      previewUrl: 'https://media.giphy.com/media/EsDCYBUQM0KlO/200w.gif',
      category: 'Memes',
      tags: ['dance', 'taco', 'happy', 'joget', 'lucu', 'taco'],
    ),
  ];

  @override
  ChatMediaAssetsState build() {
    _initBox();
    return const ChatMediaAssetsState();
  }

  Future<void> _initBox() async {
    try {
      if (Hive.isBoxOpen(_boxName)) {
        _box = Hive.box(_boxName);
      } else {
        _box = await Hive.openBox(_boxName);
      }
      _loadStateFromBox();
    } catch (e) {
      debugPrint('[ChatMediaAssetsNotifier] Hive init error: $e');
    }
  }

  void _loadStateFromBox() {
    final box = _box;
    if (box == null) return;

    final favEmojis = Set<String>.from(
      box.get(_favEmojisKey, defaultValue: ['❤️', '👍', '😂', '🔥', '🙏']),
    );
    final recentEmojis = List<String>.from(
      box.get(_recentEmojisKey, defaultValue: ['❤️', '👍', '😂', '😮', '😢']),
    );

    final rawCustom = box.get(_customStickersKey, defaultValue: []);
    final customStickers = (rawCustom as List)
        .map(
          (item) =>
              ChatSticker.fromMap(Map<dynamic, dynamic>.from(item as Map)),
        )
        .toList();

    final favStickers = Set<String>.from(
      box.get(
        _favStickersKey,
        defaultValue: ['slera_chef_hat', 'slera_delicious_meal'],
      ),
    );
    final recentStickers = List<String>.from(
      box.get(_recentStickersKey, defaultValue: ['slera_chef_hat']),
    );

    final savedGifs = Set<String>.from(
      box.get(
        _savedGifsKey,
        defaultValue: ['gif_chef_cooking', 'gif_pizza_pull'],
      ),
    );
    final recentGifs = List<String>.from(
      box.get(_recentGifsKey, defaultValue: ['gif_chef_cooking']),
    );

    state = ChatMediaAssetsState(
      favoriteEmojis: favEmojis,
      recentEmojis: recentEmojis,
      customStickers: customStickers,
      favoriteStickerIds: favStickers,
      recentStickerIds: recentStickers,
      savedGifIds: savedGifs,
      recentGifIds: recentGifs,
    );
  }

  // ── Emoji Operations ──────────────────────────────────────────────

  Future<void> toggleFavoriteEmoji(String emoji) async {
    final updated = Set<String>.from(state.favoriteEmojis);
    if (updated.contains(emoji)) {
      updated.remove(emoji);
    } else {
      updated.add(emoji);
    }
    state = state.copyWith(favoriteEmojis: updated);
    await _box?.put(_favEmojisKey, updated.toList());
  }

  Future<void> recordRecentEmoji(String emoji) async {
    final updated = List<String>.from(state.recentEmojis);
    updated.remove(emoji);
    updated.insert(0, emoji);
    if (updated.length > 40) {
      updated.removeRange(40, updated.length);
    }
    state = state.copyWith(recentEmojis: updated);
    await _box?.put(_recentEmojisKey, updated);
  }

  // ── Sticker Operations ────────────────────────────────────────────

  List<ChatSticker> get allStickers => [
    ...state.customStickers,
    ...defaultStickers,
  ];

  List<ChatSticker> get favoriteStickers {
    final favIds = state.favoriteStickerIds;
    return allStickers.where((s) => favIds.contains(s.id)).toList();
  }

  List<ChatSticker> get recentStickers {
    final recIds = state.recentStickerIds;
    final map = {for (final s in allStickers) s.id: s};
    return recIds.map((id) => map[id]).whereType<ChatSticker>().toList();
  }

  Future<ChatSticker?> addCustomSticker({
    required String name,
    required String sourceFilePath,
    List<String> tags = const [],
  }) async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final stickersDir = Directory('${docDir.path}/slera_stickers');
      if (!stickersDir.existsSync()) {
        stickersDir.createSync(recursive: true);
      }

      final fileName = 'sticker_${DateTime.now().millisecondsSinceEpoch}.png';
      final savedPath = '${stickersDir.path}/$fileName';
      final sourceFile = File(sourceFilePath);
      if (await sourceFile.exists()) {
        await sourceFile.copy(savedPath);
      }

      final newSticker = ChatSticker(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim().isNotEmpty ? name.trim() : 'Custom Sticker',
        packName: 'My Stickers',
        imageUrl: savedPath,
        localPath: savedPath,
        tags: tags.isNotEmpty ? tags : ['custom', 'my sticker'],
        isCustom: true,
        createdAt: DateTime.now(),
      );

      final updated = [newSticker, ...state.customStickers];
      state = state.copyWith(customStickers: updated);
      await _box?.put(
        _customStickersKey,
        updated.map((s) => s.toMap()).toList(),
      );
      return newSticker;
    } catch (e) {
      debugPrint('[ChatMediaAssetsNotifier] addCustomSticker error: $e');
      return null;
    }
  }

  Future<void> deleteCustomSticker(String stickerId) async {
    final updated = state.customStickers
        .where((s) => s.id != stickerId)
        .toList();
    final favUpdated = Set<String>.from(state.favoriteStickerIds)
      ..remove(stickerId);
    final recUpdated = List<String>.from(state.recentStickerIds)
      ..remove(stickerId);

    state = state.copyWith(
      customStickers: updated,
      favoriteStickerIds: favUpdated,
      recentStickerIds: recUpdated,
    );

    await _box?.put(_customStickersKey, updated.map((s) => s.toMap()).toList());
    await _box?.put(_favStickersKey, favUpdated.toList());
    await _box?.put(_recentStickersKey, recUpdated);
  }

  Future<void> toggleFavoriteSticker(String stickerId) async {
    final updated = Set<String>.from(state.favoriteStickerIds);
    if (updated.contains(stickerId)) {
      updated.remove(stickerId);
    } else {
      updated.add(stickerId);
    }
    state = state.copyWith(favoriteStickerIds: updated);
    await _box?.put(_favStickersKey, updated.toList());
  }

  Future<void> recordRecentSticker(String stickerId) async {
    final updated = List<String>.from(state.recentStickerIds);
    updated.remove(stickerId);
    updated.insert(0, stickerId);
    if (updated.length > 30) {
      updated.removeRange(30, updated.length);
    }
    state = state.copyWith(recentStickerIds: updated);
    await _box?.put(_recentStickersKey, updated);
  }

  List<ChatSticker> searchStickers(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return allStickers;

    return allStickers.where((s) {
      if (s.name.toLowerCase().contains(q)) return true;
      if (s.packName.toLowerCase().contains(q)) return true;
      return s.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  // ── GIF Operations ────────────────────────────────────────────────

  List<ChatGif> get allGifs => defaultGifs;

  List<ChatGif> get savedGifs {
    final ids = state.savedGifIds;
    return allGifs.where((g) => ids.contains(g.id)).toList();
  }

  List<ChatGif> get recentGifs {
    final ids = state.recentGifIds;
    final map = {for (final g in allGifs) g.id: g};
    return ids.map((id) => map[id]).whereType<ChatGif>().toList();
  }

  Future<void> toggleSavedGif(String gifId) async {
    final updated = Set<String>.from(state.savedGifIds);
    if (updated.contains(gifId)) {
      updated.remove(gifId);
    } else {
      updated.add(gifId);
    }
    state = state.copyWith(savedGifIds: updated);
    await _box?.put(_savedGifsKey, updated.toList());
  }

  Future<void> recordRecentGif(String gifId) async {
    final updated = List<String>.from(state.recentGifIds);
    updated.remove(gifId);
    updated.insert(0, gifId);
    if (updated.length > 30) {
      updated.removeRange(30, updated.length);
    }
    state = state.copyWith(recentGifIds: updated);
    await _box?.put(_recentGifsKey, updated);
  }

  List<ChatGif> searchGifs(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return allGifs;

    return allGifs.where((g) {
      if (g.title.toLowerCase().contains(q)) return true;
      if (g.category.toLowerCase().contains(q)) return true;
      return g.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  List<ChatGif> getGifsByCategory(String category) {
    if (category == 'All' || category == 'Trending') return allGifs;
    return allGifs
        .where((g) => g.category.toLowerCase() == category.toLowerCase())
        .toList();
  }
}

final chatMediaAssetsProvider =
    NotifierProvider<ChatMediaAssetsNotifier, ChatMediaAssetsState>(
      ChatMediaAssetsNotifier.new,
    );
