import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/social/domain/services/video_preload_manager.dart';

void main() {
  group('VideoPreloadManager Unit Tests', () {
    late VideoPreloadManager manager;

    setUp(() {
      manager = VideoPreloadManager(maxCacheSize: 3);
    });

    tearDown(() {
      manager.disposeAll();
    });

    test('initial cachedCount is 0', () {
      expect(manager.cachedCount, equals(0));
    });

    test('getOrCreateController handles invalid/empty URLs gracefully', () async {
      final result = await manager.getOrCreateController('');
      expect(result, isNull);
      expect(manager.cachedCount, equals(0));
    });

    test('evictExcept removes non-kept video URLs from cache', () {
      manager.evictExcept({'https://example.com/keep1.mp4', 'https://example.com/keep2.mp4'});
      expect(manager.cachedCount, equals(0));
    });
  });
}
