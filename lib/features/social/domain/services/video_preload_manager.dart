import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

class VideoPreloadManager {
  VideoPreloadManager({this.maxCacheSize = 4});

  final int maxCacheSize;
  final Map<String, VideoPlayerController> _cache = {};
  final Set<String> _loadingUrls = {};

  int get cachedCount => _cache.length;

  Future<VideoPlayerController?> getOrCreateController(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return null;

    if (_cache.containsKey(cleanUrl)) {
      final controller = _cache[cleanUrl]!;
      if (controller.value.isInitialized) {
        return controller;
      }
    }

    return _initializeAndCache(cleanUrl);
  }

  Future<void> preload(List<String> urls) async {
    for (final url in urls) {
      final cleanUrl = url.trim();
      if (cleanUrl.isEmpty) continue;
      if (_cache.containsKey(cleanUrl) || _loadingUrls.contains(cleanUrl)) {
        continue;
      }
      if (_cache.length >= maxCacheSize) {
        break;
      }
      _initializeAndCache(cleanUrl);
    }
  }

  Future<VideoPlayerController?> _initializeAndCache(String url) async {
    if (_loadingUrls.contains(url)) return null;
    _loadingUrls.add(url);

    try {
      final uri = Uri.tryParse(url);
      final isNetwork = url.startsWith('http://') || url.startsWith('https://');

      VideoPlayerController controller;
      if (isNetwork && uri != null) {
        controller = VideoPlayerController.networkUrl(uri);
      } else {
        controller = VideoPlayerController.file(File(url));
      }

      await controller.initialize();
      controller.setLooping(true);

      _cache[url] = controller;
      _loadingUrls.remove(url);
      _trimCacheIfNeeded();
      return controller;
    } catch (_) {
      _loadingUrls.remove(url);
      return null;
    }
  }

  void _trimCacheIfNeeded() {
    if (_cache.length > maxCacheSize) {
      final oldestKey = _cache.keys.first;
      final controller = _cache.remove(oldestKey);
      controller?.pause();
      controller?.dispose();
    }
  }

  void evictExcept(Set<String> keepUrls) {
    final keysToRemove = _cache.keys
        .where((key) => !keepUrls.contains(key))
        .toList();

    for (final key in keysToRemove) {
      final controller = _cache.remove(key);
      controller?.pause();
      controller?.dispose();
    }
  }

  void disposeAll() {
    for (final controller in _cache.values) {
      controller.pause();
      controller.dispose();
    }
    _cache.clear();
    _loadingUrls.clear();
  }
}

final videoPreloadManagerProvider = Provider<VideoPreloadManager>((ref) {
  final manager = VideoPreloadManager(maxCacheSize: 4);
  ref.onDispose(manager.disposeAll);
  return manager;
});
