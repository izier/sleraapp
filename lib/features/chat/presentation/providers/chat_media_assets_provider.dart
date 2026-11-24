import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/services/chat_sticker_gif_service.dart';
import '../../domain/entities/chat_gif.dart';
import '../../domain/entities/chat_sticker.dart';
import '../../domain/services/chat_emoji_dataset.dart';

final chatStickerGifServiceProvider = Provider<ChatStickerGifService>((ref) {
  return ChatStickerGifService();
});

class ChatMediaAssetsState {
  const ChatMediaAssetsState({
    this.favoriteEmojis = const {},
    this.recentEmojis = const [],
    this.customStickers = const [],
    this.favoriteStickerIds = const {},
    this.recentStickerIds = const [],
    this.savedGifIds = const {},
    this.recentGifIds = const [],
    this.cachedStickersById = const {},
    this.cachedGifsById = const {},
    this.remoteStickers = const [],
    this.remoteGifs = const [],
    this.isLoadingStickers = false,
    this.isLoadingGifs = false,
  });

  final Set<String> favoriteEmojis;
  final List<String> recentEmojis;
  final List<ChatSticker> customStickers;
  final Set<String> favoriteStickerIds;
  final List<String> recentStickerIds;
  final Set<String> savedGifIds;
  final List<String> recentGifIds;
  final Map<String, ChatSticker> cachedStickersById;
  final Map<String, ChatGif> cachedGifsById;
  final List<ChatSticker> remoteStickers;
  final List<ChatGif> remoteGifs;
  final bool isLoadingStickers;
  final bool isLoadingGifs;

  ChatMediaAssetsState copyWith({
    Set<String>? favoriteEmojis,
    List<String>? recentEmojis,
    List<ChatSticker>? customStickers,
    Set<String>? favoriteStickerIds,
    List<String>? recentStickerIds,
    Set<String>? savedGifIds,
    List<String>? recentGifIds,
    Map<String, ChatSticker>? cachedStickersById,
    Map<String, ChatGif>? cachedGifsById,
    List<ChatSticker>? remoteStickers,
    List<ChatGif>? remoteGifs,
    bool? isLoadingStickers,
    bool? isLoadingGifs,
  }) {
    return ChatMediaAssetsState(
      favoriteEmojis: favoriteEmojis ?? this.favoriteEmojis,
      recentEmojis: recentEmojis ?? this.recentEmojis,
      customStickers: customStickers ?? this.customStickers,
      favoriteStickerIds: favoriteStickerIds ?? this.favoriteStickerIds,
      recentStickerIds: recentStickerIds ?? this.recentStickerIds,
      savedGifIds: savedGifIds ?? this.savedGifIds,
      recentGifIds: recentGifIds ?? this.recentGifIds,
      cachedStickersById: cachedStickersById ?? this.cachedStickersById,
      cachedGifsById: cachedGifsById ?? this.cachedGifsById,
      remoteStickers: remoteStickers ?? this.remoteStickers,
      remoteGifs: remoteGifs ?? this.remoteGifs,
      isLoadingStickers: isLoadingStickers ?? this.isLoadingStickers,
      isLoadingGifs: isLoadingGifs ?? this.isLoadingGifs,
    );
  }
}

class ChatMediaAssetsNotifier extends Notifier<ChatMediaAssetsState> {
  static const _boxName = 'chat_assets';
  static const _favEmojisKey = 'fav_emojis_v2';
  static const _recentEmojisKey = 'recent_emojis_v2';
  static const _customStickersKey = 'custom_stickers';
  static const _favStickersKey = 'fav_stickers_v2';
  static const _recentStickersKey = 'recent_stickers_v2';
  static const _savedGifsKey = 'saved_gifs_v2';
  static const _recentGifsKey = 'recent_gifs_v2';
  static const _cachedStickerObjectsKey = 'cached_sticker_objects_v2';
  static const _cachedGifObjectsKey = 'cached_gif_objects_v2';

  Box? _box;
  int _gifRequestToken = 0;
  int _stickerRequestToken = 0;
  String? _lastRemoteGifRequestKey;

  /// Open-source sticker collection (Google Noto Animated Emoji + OpenMoji).
  static List<ChatSticker> get defaultStickers =>
      ChatStickerGifService.openSourceStickers;

  /// Curated fallback GIF collection when offline or before initial API response.
  static const List<ChatGif> defaultGifs = ChatStickerGifService.fallbackGifs;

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
      box.get(_favEmojisKey, defaultValue: const <String>[]),
    );
    final recentEmojis = List<String>.from(
      box.get(_recentEmojisKey, defaultValue: const <String>[]),
    );

    final rawCustom = box.get(_customStickersKey, defaultValue: const []);
    final customStickers = (rawCustom as List)
        .map(
          (item) =>
              ChatSticker.fromMap(Map<dynamic, dynamic>.from(item as Map)),
        )
        .toList();

    final favStickers = Set<String>.from(
      box.get(_favStickersKey, defaultValue: const <String>[]),
    );
    final recentStickers = List<String>.from(
      box.get(_recentStickersKey, defaultValue: const <String>[]),
    );

    final savedGifs = Set<String>.from(
      box.get(_savedGifsKey, defaultValue: const <String>[]),
    );
    final recentGifs = List<String>.from(
      box.get(_recentGifsKey, defaultValue: const <String>[]),
    );

    final rawCachedStickers = box.get(
      _cachedStickerObjectsKey,
      defaultValue: const <dynamic>[],
    );
    final cachedStickersById = <String, ChatSticker>{};
    if (rawCachedStickers is List) {
      for (final item in rawCachedStickers) {
        if (item is Map) {
          final sticker = ChatSticker.fromMap(Map<dynamic, dynamic>.from(item));
          if (sticker.id.isNotEmpty) {
            cachedStickersById[sticker.id] = sticker;
          }
        }
      }
    }

    final rawCachedGifs = box.get(
      _cachedGifObjectsKey,
      defaultValue: const <dynamic>[],
    );
    final cachedGifsById = <String, ChatGif>{};
    if (rawCachedGifs is List) {
      for (final item in rawCachedGifs) {
        if (item is Map) {
          final gif = ChatGif.fromMap(Map<dynamic, dynamic>.from(item));
          if (gif.id.isNotEmpty) {
            cachedGifsById[gif.id] = gif;
          }
        }
      }
    }

    state = state.copyWith(
      favoriteEmojis: favEmojis,
      recentEmojis: recentEmojis,
      customStickers: customStickers,
      favoriteStickerIds: favStickers,
      recentStickerIds: recentStickers,
      savedGifIds: savedGifs,
      recentGifIds: recentGifs,
      cachedStickersById: cachedStickersById,
      cachedGifsById: cachedGifsById,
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

  Map<String, ChatSticker> get _stickerLookupMap {
    return {
      ...state.cachedStickersById,
      for (final s in state.remoteStickers) s.id: s,
      for (final s in defaultStickers) s.id: s,
      for (final s in state.customStickers) s.id: s,
    };
  }

  List<ChatSticker> get favoriteStickers {
    final favIds = state.favoriteStickerIds;
    final map = _stickerLookupMap;
    return favIds.map((id) => map[id]).whereType<ChatSticker>().toList();
  }

  List<ChatSticker> get recentStickers {
    final recIds = state.recentStickerIds;
    final map = _stickerLookupMap;
    return recIds.map((id) => map[id]).whereType<ChatSticker>().toList();
  }

  List<ChatSticker> getStickersByPack(String packId) {
    if (packId == 'all') return allStickers;
    if (packId == 'fav') return favoriteStickers;
    if (packId == 'recent') return recentStickers;
    if (packId == 'custom') return state.customStickers;
    return defaultStickers.where((s) => s.packName == packId).toList();
  }

  Future<void> _cacheStickerObjectIfNeeded(ChatSticker? sticker) async {
    if (sticker == null || sticker.id.isEmpty) return;
    final updatedCache = Map<String, ChatSticker>.from(state.cachedStickersById)
      ..[sticker.id] = sticker;
    state = state.copyWith(cachedStickersById: updatedCache);
    await _box?.put(
      _cachedStickerObjectsKey,
      updatedCache.values.map((s) => s.toMap()).toList(),
    );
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

  Future<void> toggleFavoriteSticker(
    String stickerId, {
    ChatSticker? sticker,
  }) async {
    final resolved = sticker ?? _stickerLookupMap[stickerId];
    await _cacheStickerObjectIfNeeded(resolved);

    final updated = Set<String>.from(state.favoriteStickerIds);
    if (updated.contains(stickerId)) {
      updated.remove(stickerId);
    } else {
      updated.add(stickerId);
    }
    state = state.copyWith(favoriteStickerIds: updated);
    await _box?.put(_favStickersKey, updated.toList());
  }

  Future<void> recordRecentSticker(
    String stickerId, {
    ChatSticker? sticker,
  }) async {
    final resolved = sticker ?? _stickerLookupMap[stickerId];
    await _cacheStickerObjectIfNeeded(resolved);

    final updated = List<String>.from(state.recentStickerIds);
    updated.remove(stickerId);
    updated.insert(0, stickerId);
    if (updated.length > 30) {
      updated.removeRange(30, updated.length);
    }
    state = state.copyWith(recentStickerIds: updated);
    await _box?.put(_recentStickersKey, updated);
  }

  /// Synchronous local + OpenMoji dynamic + cached remote sticker search.
  List<ChatSticker> searchStickers(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return allStickers;

    final localMatches = allStickers.where((s) {
      if (s.name.toLowerCase().contains(q)) return true;
      if (s.packName.toLowerCase().contains(q)) return true;
      return s.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();

    final seenIds = localMatches.map((s) => s.id).toSet();
    final seenUrls = localMatches.map((s) => s.imageUrl).toSet();

    // Include remote sticker results if loaded for this query
    final remoteMatches = <ChatSticker>[];
    for (final s in state.remoteStickers) {
      if (!seenIds.contains(s.id) && !seenUrls.contains(s.imageUrl)) {
        seenIds.add(s.id);
        seenUrls.add(s.imageUrl);
        remoteMatches.add(s);
      }
    }

    // Dynamically map matching emojis from ChatEmojiDataset (500+ emojis) to OpenMoji stickers
    final emojiMatches = ChatEmojiDataset.search(q);
    final openMojiMatches = <ChatSticker>[];
    for (final emoji in emojiMatches.take(20)) {
      final cp = ChatStickerGifService.emojiToOpenMojiCodepoint(emoji);
      if (cp.isEmpty) continue;
      final url = ChatStickerGifService.openMojiStickerUrl(cp);
      final id = 'openmoji_$cp';
      if (seenIds.contains(id) || seenUrls.contains(url)) continue;
      seenIds.add(id);
      seenUrls.add(url);
      openMojiMatches.add(
        ChatSticker(
          id: id,
          name: '$emoji $q',
          packName: 'OpenMoji',
          imageUrl: url,
          tags: [q, emoji, 'openmoji'],
        ),
      );
    }

    return [...localMatches, ...remoteMatches, ...openMojiMatches];
  }

  /// Triggers an async live Sticker search against Tenor/Giphy + OpenMoji.
  Future<void> loadRemoteStickers(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        remoteStickers: const [],
        isLoadingStickers: false,
      );
      return;
    }

    final token = ++_stickerRequestToken;
    state = state.copyWith(isLoadingStickers: true);
    try {
      final service = ref.read(chatStickerGifServiceProvider);
      final results = await service.searchStickers(trimmed);
      if (token != _stickerRequestToken) return;
      state = state.copyWith(remoteStickers: results, isLoadingStickers: false);
    } catch (_) {
      if (token != _stickerRequestToken) return;
      state = state.copyWith(isLoadingStickers: false);
    }
  }

  // ── GIF Operations ────────────────────────────────────────────────

  List<ChatGif> get allGifs =>
      state.remoteGifs.isNotEmpty ? state.remoteGifs : defaultGifs;

  Map<String, ChatGif> get _gifLookupMap {
    return {
      for (final g in defaultGifs) g.id: g,
      for (final g in state.remoteGifs) g.id: g,
      ...state.cachedGifsById,
    };
  }

  List<ChatGif> get savedGifs {
    final ids = state.savedGifIds;
    final map = _gifLookupMap;
    return ids.map((id) => map[id]).whereType<ChatGif>().toList();
  }

  List<ChatGif> get recentGifs {
    final ids = state.recentGifIds;
    final map = _gifLookupMap;
    return ids.map((id) => map[id]).whereType<ChatGif>().toList();
  }

  Future<void> _cacheGifObjectIfNeeded(ChatGif? gif) async {
    if (gif == null || gif.id.isEmpty) return;
    final updatedCache = Map<String, ChatGif>.from(state.cachedGifsById)
      ..[gif.id] = gif;
    state = state.copyWith(cachedGifsById: updatedCache);
    await _box?.put(
      _cachedGifObjectsKey,
      updatedCache.values.map((g) => g.toMap()).toList(),
    );
  }

  Future<void> toggleSavedGif(String gifId, {ChatGif? gif}) async {
    final resolved = gif ?? _gifLookupMap[gifId];
    await _cacheGifObjectIfNeeded(resolved);

    final updated = Set<String>.from(state.savedGifIds);
    if (updated.contains(gifId)) {
      updated.remove(gifId);
    } else {
      updated.add(gifId);
    }
    state = state.copyWith(savedGifIds: updated);
    await _box?.put(_savedGifsKey, updated.toList());
  }

  Future<void> recordRecentGif(String gifId, {ChatGif? gif}) async {
    final resolved = gif ?? _gifLookupMap[gifId];
    await _cacheGifObjectIfNeeded(resolved);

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
    final q = query.trim();
    if (q.isEmpty) return allGifs;

    if (state.remoteGifs.isNotEmpty) {
      return state.remoteGifs;
    }

    return ChatStickerGifService.filterFallbackGifs(q);
  }

  List<ChatGif> getGifsByCategory(String category) {
    if (state.remoteGifs.isNotEmpty) {
      return state.remoteGifs;
    }
    if (category == 'All' || category == 'Trending') return defaultGifs;
    return defaultGifs
        .where((g) => g.category.toLowerCase() == category.toLowerCase())
        .toList();
  }

  /// Fetches live GIFs from Giphy / Tenor v2 API for the given search query or category.
  Future<void> loadRemoteGifs({
    String query = '',
    String category = 'Trending',
  }) async {
    final service = ref.read(chatStickerGifServiceProvider);
    if (!service.hasLiveGifProvider) {
      _lastRemoteGifRequestKey = null;
      if (state.remoteGifs.isNotEmpty || state.isLoadingGifs) {
        state = state.copyWith(remoteGifs: const [], isLoadingGifs: false);
      }
      return;
    }

    final trimmed = query.trim();
    final requestKey = '${trimmed.toLowerCase()}|${category.toLowerCase()}';
    if (_lastRemoteGifRequestKey == requestKey &&
        (state.isLoadingGifs || state.remoteGifs.isNotEmpty)) {
      return;
    }

    _lastRemoteGifRequestKey = requestKey;
    final token = ++_gifRequestToken;
    state = state.copyWith(isLoadingGifs: true);

    try {
      final List<ChatGif> results;
      if (trimmed.isNotEmpty) {
        results = await service.searchGifs(trimmed, category: 'Search');
      } else if (category == 'Trending' ||
          category == 'All' ||
          category == 'fav' ||
          category == 'recent') {
        results = await service.fetchTrendingGifs();
      } else {
        // Category-specific live query (e.g. Cooking, Food, Reactions, Celebration)
        final categoryQuery = switch (category) {
          'Cooking' => 'cooking chef kitchen',
          'Food' => 'delicious food eating',
          'Reactions' => 'funny reaction',
          'Celebration' => 'party celebration cheers',
          _ => category,
        };
        results = await service.searchGifs(categoryQuery, category: category);
      }

      if (token != _gifRequestToken) return;
      if (!service.hasLiveGifProvider) {
        _lastRemoteGifRequestKey = null;
        state = state.copyWith(remoteGifs: const [], isLoadingGifs: false);
        return;
      }
      state = state.copyWith(remoteGifs: results, isLoadingGifs: false);
    } catch (_) {
      if (token != _gifRequestToken) return;
      _lastRemoteGifRequestKey = null;
      state = state.copyWith(isLoadingGifs: false);
    }
  }
}

final chatMediaAssetsProvider =
    NotifierProvider<ChatMediaAssetsNotifier, ChatMediaAssetsState>(
      ChatMediaAssetsNotifier.new,
    );
