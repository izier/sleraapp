import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

typedef VideoControllerBuilder = VideoPlayerController Function(String url);

class VideoPreloadManager {
  VideoPreloadManager({
    this.maxCacheSize = 4,
    @visibleForTesting VideoControllerBuilder? controllerBuilder,
  }) : _controllerBuilder = controllerBuilder;

  final int maxCacheSize;
  final VideoControllerBuilder? _controllerBuilder;
  final Map<String, VideoPlayerController> _cache = {};
  final Map<String, Future<VideoPlayerController?>> _inFlight = {};
  int _generation = 0;

  int get cachedCount => _cache.length;

  Future<VideoPlayerController?> getOrCreateController(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return null;

    final existing = _cache[cleanUrl];
    if (existing != null) {
      if (existing.value.isInitialized) {
        _cache.remove(cleanUrl);
        _cache[cleanUrl] = existing;
        return existing;
      }
      _cache.remove(cleanUrl);
      existing.dispose();
    }

    final pending = _inFlight[cleanUrl];
    if (pending != null) {
      return pending;
    }

    return _initializeAndCache(cleanUrl);
  }

  Future<void> preload(List<String> urls) async {
    for (final url in urls) {
      final cleanUrl = url.trim();
      if (cleanUrl.isEmpty) continue;
      if (_cache.containsKey(cleanUrl) || _inFlight.containsKey(cleanUrl)) {
        continue;
      }
      if (_cache.length + _inFlight.length >= maxCacheSize) {
        break;
      }
      // Fire-and-forget; _inFlight lets callers await the same Future.
      _initializeAndCache(cleanUrl);
    }
  }

  Future<VideoPlayerController?> _initializeAndCache(String url) {
    final existingFuture = _inFlight[url];
    if (existingFuture != null) return existingFuture;

    final generation = _generation;
    late final Future<VideoPlayerController?> future;
    future = () async {
      VideoPlayerController? controller;
      try {
        if (_controllerBuilder != null) {
          controller = _controllerBuilder(url);
        } else {
          final uri = Uri.tryParse(url);
          final isNetwork =
              url.startsWith('http://') || url.startsWith('https://');

          if (isNetwork && uri != null) {
            controller = VideoPlayerController.networkUrl(uri);
          } else {
            controller = VideoPlayerController.file(File(url));
          }
        }

        await controller.initialize();
        await controller.setLooping(true);

        if (generation != _generation) {
          await controller.dispose();
          return null;
        }

        _cache[url] = controller;
        _trimCacheIfNeeded();
        return controller;
      } catch (_) {
        try {
          await controller?.dispose();
        } catch (_) {}
        return null;
      } finally {
        if (_inFlight[url] == future) {
          _inFlight.remove(url);
        }
      }
    }();

    _inFlight[url] = future;
    return future;
  }

  void _trimCacheIfNeeded() {
    while (_cache.length > maxCacheSize) {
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
    _generation++;
    for (final controller in _cache.values) {
      controller.pause();
      controller.dispose();
    }
    _cache.clear();
    _inFlight.clear();
  }
}

final videoPreloadManagerProvider = Provider<VideoPreloadManager>((ref) {
  final manager = VideoPreloadManager(maxCacheSize: 4);
  ref.onDispose(manager.disposeAll);
  return manager;
});
