import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

class CacheSizeBreakdown {
  const CacheSizeBreakdown({
    required this.imageBytes,
    required this.audioVideoBytes,
    required this.chatMediaBytes,
    required this.tempBytes,
    required this.totalBytes,
  });

  final int imageBytes;
  final int audioVideoBytes;
  final int chatMediaBytes;
  final int tempBytes;
  final int totalBytes;

  String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    var i = 0;
    double size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }
}

class MediaCacheService {
  MediaCacheService({DefaultCacheManager? cacheManager})
      : _cacheManager = cacheManager ?? DefaultCacheManager();

  final DefaultCacheManager _cacheManager;

  /// Retrieves a cached file or downloads and caches it if not present.
  Future<File?> getOrFetchFile(String url) async {
    if (kIsWeb || url.trim().isEmpty) return null;
    try {
      final fileInfo = await _cacheManager.getFileFromCache(url);
      if (fileInfo != null && await fileInfo.file.exists()) {
        return fileInfo.file;
      }
      return await _cacheManager.getSingleFile(url);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[MediaCacheService] Failed to cache file for $url: $e');
      }
      return null;
    }
  }

  /// Calculates total and categorized disk usage of caches in bytes.
  Future<CacheSizeBreakdown> calculateCacheSizes() async {
    if (kIsWeb) {
      return const CacheSizeBreakdown(
        imageBytes: 0,
        audioVideoBytes: 0,
        chatMediaBytes: 0,
        tempBytes: 0,
        totalBytes: 0,
      );
    }
    int imageBytes = 0;
    int audioVideoBytes = 0;
    int chatMediaBytes = 0;
    int tempBytes = 0;

    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            try {
              final length = await entity.length();
              final path = entity.path.toLowerCase();
              if (path.contains('libcachedimagedata') || path.endsWith('.jpg') || path.endsWith('.jpeg') || path.endsWith('.png') || path.endsWith('.webp')) {
                imageBytes += length;
              } else if (path.contains('audio') || path.endsWith('.m4a') || path.endsWith('.mp3') || path.endsWith('.mp4') || path.endsWith('.mov')) {
                audioVideoBytes += length;
              } else if (path.contains('chat') || path.contains('edited_')) {
                chatMediaBytes += length;
              } else {
                tempBytes += length;
              }
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[MediaCacheService] calculateCacheSizes error: $e');
      }
    }

    final total = imageBytes + audioVideoBytes + chatMediaBytes + tempBytes;
    return CacheSizeBreakdown(
      imageBytes: imageBytes,
      audioVideoBytes: audioVideoBytes,
      chatMediaBytes: chatMediaBytes,
      tempBytes: tempBytes,
      totalBytes: total,
    );
  }

  /// Clears the default image cache.
  Future<void> clearImageCache() async {
    if (kIsWeb) return;
    try {
      await _cacheManager.emptyCache();
    } catch (_) {}
  }

  /// Clears temporary audio and video files.
  Future<void> clearAudioVideoCache() async {
    if (kIsWeb) return;
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            final p = entity.path.toLowerCase();
            if (p.endsWith('.m4a') || p.endsWith('.mp3') || p.endsWith('.mp4') || p.endsWith('.mov') || p.contains('audio')) {
              try {
                await entity.delete();
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {}
  }

  /// Clears temporary chat files (e.g. cropped/edited local previews).
  Future<void> clearChatMediaCache() async {
    if (kIsWeb) return;
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            final p = entity.path.toLowerCase();
            if (p.contains('edited_') || p.contains('crop_') || p.contains('temp_vn_') || p.contains('temp_media_')) {
              try {
                await entity.delete();
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {}
  }

  /// Automatically purges temporary files older than [maxAge] (default 14 days) to prevent disk bloat.
  Future<int> evictStaleTempMedia({
    Duration maxAge = const Duration(days: 14),
  }) async {
    if (kIsWeb) return 0;
    int evictedBytes = 0;
    try {
      final now = DateTime.now();
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            try {
              final stat = await entity.stat();
              if (now.difference(stat.modified) > maxAge) {
                final length = stat.size;
                await entity.delete();
                evictedBytes += length;
              }
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
    return evictedBytes;
  }

  /// Clears all temporary cache files and image caches.
  Future<void> clearAllCache() async {
    if (kIsWeb) return;
    await clearImageCache();
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: false, followLinks: false)) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
}

final mediaCacheServiceProvider = Provider<MediaCacheService>((ref) {
  return MediaCacheService();
});
