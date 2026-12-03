import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../media/image_optimization_service.dart';

class StorageService {
  StorageService(this._storage, {ImageOptimizationService? imageOptimizer})
    : _imageOptimizer = imageOptimizer ?? const ImageOptimizationService();

  final FirebaseStorage _storage;
  final ImageOptimizationService _imageOptimizer;

  Future<String> uploadRecipeImage({
    required String userId,
    required String filePath,
    bool isPublic = false,
  }) async {
    if (filePath.isEmpty) {
      throw Exception('Cannot upload recipe image: filePath is empty');
    }

    final xFile = XFile(filePath);
    final bytes = await xFile.readAsBytes();
    final optimized = await _imageOptimizer.optimizeRecipeImage(
      bytes,
      originalPath: filePath,
    );

    final fileName = '${const Uuid().v4()}.${optimized.extension}';
    final scope = isPublic ? 'public' : 'private';
    final ref = _storage.ref().child('recipes/$userId/$scope/$fileName');

    final metadata = SettableMetadata(contentType: optimized.mimeType);
    await ref.putData(optimized.bytes, metadata);

    return await ref.getDownloadURL();
  }

  Future<String> uploadAvatar({
    required String userId,
    required String filePath,
  }) async {
    if (filePath.isEmpty) {
      throw Exception('Cannot upload avatar: filePath is empty');
    }

    final xFile = XFile(filePath);
    final bytes = await xFile.readAsBytes();

    final info = _resolveFileInfo(filePath);
    final fileName = 'avatar.${info.extension}';
    final ref = _storage.ref().child('avatars/$userId/$fileName');

    final metadata = SettableMetadata(contentType: info.mimeType);
    await ref.putData(bytes, metadata);

    return await ref.getDownloadURL();
  }

  Future<String> uploadGroupAvatar({
    required String roomId,
    required String filePath,
  }) async {
    if (filePath.isEmpty) {
      throw Exception('Cannot upload group avatar: filePath is empty');
    }

    final xFile = XFile(filePath);
    final bytes = await xFile.readAsBytes();

    final info = _resolveFileInfo(filePath);
    final fileName =
        'avatar_${DateTime.now().millisecondsSinceEpoch}.${info.extension}';
    final ref = _storage.ref().child('chat_rooms/$roomId/$fileName');

    final metadata = SettableMetadata(contentType: info.mimeType);
    await ref.putData(bytes, metadata);

    return await ref.getDownloadURL();
  }

  Future<String> uploadChatImage({
    required String userId,
    required String roomId,
    required String filePath,
    Uint8List? fileBytes,
  }) async {
    final Uint8List bytes;
    if (fileBytes != null && fileBytes.isNotEmpty) {
      bytes = fileBytes;
    } else {
      if (filePath.isEmpty) {
        throw Exception('Cannot upload chat image: filePath is empty');
      }
      final xFile = XFile(filePath);
      bytes = await xFile.readAsBytes();
    }

    final info = _resolveFileInfo(filePath);
    final fileName = '${const Uuid().v4()}.${info.extension}';
    final ref = _storage.ref().child('chat_rooms/$roomId/$userId/$fileName');

    final metadata = SettableMetadata(contentType: info.mimeType);
    await ref.putData(bytes, metadata);

    return await ref.getDownloadURL();
  }

  Future<String> uploadChatAudio({
    required String userId,
    required String roomId,
    required Uint8List bytes,
    String extension = 'm4a',
  }) async {
    final isWebM =
        bytes.length >= 4 &&
        bytes[0] == 0x1A &&
        bytes[1] == 0x45 &&
        bytes[2] == 0xDF &&
        bytes[3] == 0xA3;
    final effectiveExt = isWebM ? 'webm' : extension.toLowerCase();
    String contentType;
    if (isWebM || effectiveExt == 'webm') {
      contentType = 'audio/webm';
    } else if (effectiveExt == 'm4a' || effectiveExt == 'mp4') {
      contentType = 'audio/mp4';
    } else if (effectiveExt == 'mp3') {
      contentType = 'audio/mpeg';
    } else {
      contentType = 'audio/$effectiveExt';
    }

    final fileName = '${const Uuid().v4()}.$effectiveExt';
    final ref = _storage.ref().child(
      'chat_rooms/$roomId/$userId/audio/$fileName',
    );

    final metadata = SettableMetadata(contentType: contentType);
    await ref.putData(bytes, metadata);

    return await ref.getDownloadURL();
  }

  Future<String> uploadBitesVideo({
    required String userId,
    required String filePath,
  }) async {
    if (filePath.isEmpty) {
      throw Exception('Cannot upload bites video: filePath is empty');
    }

    String ext = 'mp4';
    if (filePath.contains('.')) {
      final candidate = filePath
          .split('.')
          .last
          .split('?')
          .first
          .trim()
          .toLowerCase();
      if (candidate.isNotEmpty && candidate.length <= 5) {
        ext = candidate;
      }
    }

    final fileName = '${const Uuid().v4()}.$ext';
    final ref = _storage.ref().child('bites/$userId/$fileName');

    String mimeType = 'video/mp4';
    if (ext == 'mov') {
      mimeType = 'video/quicktime';
    } else if (ext == 'webm') {
      mimeType = 'video/webm';
    } else if (ext == 'm4v') {
      mimeType = 'video/x-m4v';
    } else if (ext == '3gp') {
      mimeType = 'video/3gpp';
    }

    final metadata = SettableMetadata(contentType: mimeType);
    if (!kIsWeb) {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Cannot upload bites video: file not found at $filePath');
      }
      await ref.putFile(file, metadata);
    } else {
      final xFile = XFile(filePath);
      final bytes = await xFile.readAsBytes();
      await ref.putData(bytes, metadata);
    }

    return await ref.getDownloadURL();
  }

  /// Uploads a temporary local video/media file for server-side Gemini File API
  /// parsing (used when local videos exceed the 18 MB client inline limit).
  /// Stored privately under `users/$userId/temp_recipe_parse/` and deleted after parsing.
  Future<String> uploadTempParseMedia({
    required String userId,
    required Uint8List bytes,
    required String mimeType,
    String extension = 'mp4',
  }) async {
    if (bytes.isEmpty) {
      throw Exception('Cannot upload empty media for parsing');
    }
    final safeExt = extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final ext = safeExt.isEmpty ? 'mp4' : safeExt;
    final fileName = '${const Uuid().v4()}.$ext';
    final ref = _storage.ref().child('users/$userId/temp_recipe_parse/$fileName');
    final metadata = SettableMetadata(contentType: mimeType);
    await ref.putData(bytes, metadata);
    return await ref.getDownloadURL();
  }

  Future<void> deleteFile(String url) async {
    if (url.trim().isEmpty || !url.startsWith('https://firebasestorage')) {
      return;
    }
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      if (kDebugMode) {
        print('[StorageService] Error deleting file: $e');
      }
    }
  }

  Future<void> deleteFiles(List<String> urls) async {
    for (final url in urls) {
      await deleteFile(url);
    }
  }

  /// Recursively deletes all files and subfolders under a given storage path prefix.
  Future<void> deleteFolder(String folderPath) async {
    if (folderPath.trim().isEmpty) return;
    try {
      final folderRef = _storage.ref().child(folderPath);
      final listResult = await folderRef.listAll();
      for (final item in listResult.items) {
        try {
          await item.delete();
        } catch (_) {}
      }
      for (final prefix in listResult.prefixes) {
        await deleteFolder(prefix.fullPath);
      }
    } catch (e) {
      if (kDebugMode) {
        print('[StorageService] Error deleting folder $folderPath: $e');
      }
    }
  }

  _FileInfo _resolveFileInfo(String path) {
    // 1. Get extension from path
    String ext = 'jpg';
    if (path.contains('.')) {
      ext = path.split('.').last.split('?').first.toLowerCase();
    }

    // 2. Normalize common extensions and determine MIME
    switch (ext) {
      case 'png':
        return const _FileInfo(extension: 'png', mimeType: 'image/png');
      case 'webp':
        return const _FileInfo(extension: 'webp', mimeType: 'image/webp');
      case 'gif':
        return const _FileInfo(extension: 'gif', mimeType: 'image/gif');
      case 'jpg':
      case 'jpeg':
      default:
        return const _FileInfo(extension: 'jpg', mimeType: 'image/jpeg');
    }
  }
}

class _FileInfo {
  const _FileInfo({required this.extension, required this.mimeType});
  final String extension;
  final String mimeType;
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(
    FirebaseStorage.instance,
    imageOptimizer: ref.watch(imageOptimizationServiceProvider),
  );
});
