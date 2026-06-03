import 'dart:math' as math;
import 'dart:typed_data';

import 'package:bumbu/services/media/image_optimization_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('resizes large images and encodes upload-friendly jpeg bytes', () {
    final source = img.Image(width: 3200, height: 1600, numChannels: 3);
    img.fill(source, color: img.ColorRgb8(220, 90, 60));
    final sourceBytes = Uint8List.fromList(img.encodePng(source));

    final result = optimizeImageBytesForTesting(
      sourceBytes,
      originalPath: 'kitchen.png',
      maxLongEdge: 1600,
      jpegQuality: 82,
    );

    final decoded = img.decodeImage(result.bytes);

    expect(result.wasOptimized, isTrue);
    expect(result.extension, 'jpg');
    expect(result.mimeType, 'image/jpeg');
    expect(decoded, isNotNull);
    expect(math.max(decoded!.width, decoded.height), 1600);
    expect(result.originalByteLength, sourceBytes.length);
  });

  test('keeps small jpeg bytes when recompression would be larger', () {
    final source = img.Image(width: 100, height: 100, numChannels: 3);
    img.fill(source, color: img.ColorRgb8(240, 240, 240));
    final sourceBytes = Uint8List.fromList(img.encodeJpg(source, quality: 90));

    final result = optimizeImageBytesForTesting(
      sourceBytes,
      originalPath: 'small.jpg',
      maxLongEdge: 1600,
      jpegQuality: 82,
    );

    expect(result.wasOptimized, isFalse);
    expect(result.extension, 'jpg');
    expect(result.mimeType, 'image/jpeg');
    expect(result.bytes, sourceBytes);
  });
}
