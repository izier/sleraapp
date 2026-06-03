import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

class ImageOptimizationResult {
  const ImageOptimizationResult({
    required this.bytes,
    required this.extension,
    required this.mimeType,
    required this.originalByteLength,
    required this.width,
    required this.height,
    required this.wasOptimized,
  });

  factory ImageOptimizationResult.fromMap(Map<String, dynamic> map) {
    return ImageOptimizationResult(
      bytes: map['bytes'] as Uint8List,
      extension: map['extension'] as String,
      mimeType: map['mimeType'] as String,
      originalByteLength: map['originalByteLength'] as int,
      width: map['width'] as int?,
      height: map['height'] as int?,
      wasOptimized: map['wasOptimized'] == true,
    );
  }

  final Uint8List bytes;
  final String extension;
  final String mimeType;
  final int originalByteLength;
  final int? width;
  final int? height;
  final bool wasOptimized;

  Map<String, dynamic> toMap() {
    return {
      'bytes': bytes,
      'extension': extension,
      'mimeType': mimeType,
      'originalByteLength': originalByteLength,
      'width': width,
      'height': height,
      'wasOptimized': wasOptimized,
    };
  }
}

class ImageOptimizationService {
  const ImageOptimizationService();

  Future<ImageOptimizationResult> optimizeRecipeImage(
    Uint8List bytes, {
    String? originalPath,
  }) {
    return _optimize(
      bytes,
      originalPath: originalPath,
      maxLongEdge: 1600,
      jpegQuality: 82,
    );
  }

  Future<ImageOptimizationResult> optimizeReceiptImage(Uint8List bytes) {
    return _optimize(bytes, maxLongEdge: 2000, jpegQuality: 88);
  }

  Future<ImageOptimizationResult> _optimize(
    Uint8List bytes, {
    String? originalPath,
    required int maxLongEdge,
    required int jpegQuality,
  }) async {
    final request = {
      'bytes': bytes,
      'originalPath': originalPath,
      'maxLongEdge': maxLongEdge,
      'jpegQuality': jpegQuality,
    };

    try {
      final result = await compute(_optimizeImageBytesInIsolate, request);
      return ImageOptimizationResult.fromMap(result);
    } catch (_) {
      return _originalImageResult(bytes, originalPath: originalPath);
    }
  }
}

@visibleForTesting
ImageOptimizationResult optimizeImageBytesForTesting(
  Uint8List bytes, {
  String? originalPath,
  required int maxLongEdge,
  required int jpegQuality,
}) {
  return ImageOptimizationResult.fromMap(
    _optimizeImageBytesInIsolate({
      'bytes': bytes,
      'originalPath': originalPath,
      'maxLongEdge': maxLongEdge,
      'jpegQuality': jpegQuality,
    }),
  );
}

Map<String, dynamic> _optimizeImageBytesInIsolate(
  Map<String, dynamic> request,
) {
  final bytes = request['bytes'] as Uint8List;
  final originalPath = request['originalPath'] as String?;
  final maxLongEdge = request['maxLongEdge'] as int;
  final jpegQuality = request['jpegQuality'] as int;
  final original = _originalImageResult(bytes, originalPath: originalPath);

  if (bytes.isEmpty || maxLongEdge <= 0) {
    return original.toMap();
  }

  final originalInfo = _imageFileInfo(originalPath);
  if (originalInfo.extension == 'gif') {
    return original.toMap();
  }

  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return original.toMap();
    }

    final longestEdge = math.max(decoded.width, decoded.height);
    final shouldResize = longestEdge > maxLongEdge;
    final resized = shouldResize
        ? img.copyResize(
            decoded,
            width: decoded.width >= decoded.height ? maxLongEdge : null,
            height: decoded.height > decoded.width ? maxLongEdge : null,
            interpolation: img.Interpolation.average,
          )
        : decoded;

    final flattened = img.Image(
      width: resized.width,
      height: resized.height,
      numChannels: 3,
    );
    img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flattened, resized);

    final encoded = Uint8List.fromList(
      img.encodeJpg(flattened, quality: jpegQuality.clamp(1, 100)),
    );

    if (!shouldResize && encoded.length >= bytes.length) {
      return original
          .copyWith(width: decoded.width, height: decoded.height)
          .toMap();
    }

    return ImageOptimizationResult(
      bytes: encoded,
      extension: 'jpg',
      mimeType: 'image/jpeg',
      originalByteLength: bytes.length,
      width: flattened.width,
      height: flattened.height,
      wasOptimized: true,
    ).toMap();
  } catch (_) {
    return original.toMap();
  }
}

ImageOptimizationResult _originalImageResult(
  Uint8List bytes, {
  String? originalPath,
}) {
  final info = _imageFileInfo(originalPath);
  return ImageOptimizationResult(
    bytes: bytes,
    extension: info.extension,
    mimeType: info.mimeType,
    originalByteLength: bytes.length,
    width: null,
    height: null,
    wasOptimized: false,
  );
}

_ImageFileInfo _imageFileInfo(String? path) {
  final lowerPath = path?.toLowerCase() ?? '';
  final extension = lowerPath.contains('.')
      ? lowerPath.split('.').last.split('?').first
      : 'jpg';

  switch (extension) {
    case 'png':
      return const _ImageFileInfo(extension: 'png', mimeType: 'image/png');
    case 'webp':
      return const _ImageFileInfo(extension: 'webp', mimeType: 'image/webp');
    case 'gif':
      return const _ImageFileInfo(extension: 'gif', mimeType: 'image/gif');
    case 'jpg':
    case 'jpeg':
    default:
      return const _ImageFileInfo(extension: 'jpg', mimeType: 'image/jpeg');
  }
}

class _ImageFileInfo {
  const _ImageFileInfo({required this.extension, required this.mimeType});

  final String extension;
  final String mimeType;
}

extension on ImageOptimizationResult {
  ImageOptimizationResult copyWith({int? width, int? height}) {
    return ImageOptimizationResult(
      bytes: bytes,
      extension: extension,
      mimeType: mimeType,
      originalByteLength: originalByteLength,
      width: width ?? this.width,
      height: height ?? this.height,
      wasOptimized: wasOptimized,
    );
  }
}

final imageOptimizationServiceProvider = Provider<ImageOptimizationService>((
  ref,
) {
  return const ImageOptimizationService();
});
