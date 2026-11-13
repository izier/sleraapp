import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/social/domain/services/video_preload_manager.dart';
import 'package:video_player/video_player.dart';

class _FakeVideoPlayerController extends ValueNotifier<VideoPlayerValue>
    implements VideoPlayerController {
  _FakeVideoPlayerController({required this.initCompleter})
    : super(const VideoPlayerValue.uninitialized());

  final Completer<void> initCompleter;
  bool disposed = false;
  bool paused = false;
  bool looping = false;

  @override
  Future<void> initialize() async {
    await initCompleter.future;
    value = value.copyWith(
      isInitialized: true,
      duration: const Duration(seconds: 10),
    );
  }

  @override
  Future<void> setLooping(bool looping) async {
    this.looping = looping;
  }

  @override
  Future<void> pause() async {
    paused = true;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
      manager.evictExcept({
        'https://example.com/keep1.mp4',
        'https://example.com/keep2.mp4',
      });
      expect(manager.cachedCount, equals(0));
    });

    test(
      'getOrCreateController awaits in-flight preload instead of returning null',
      () async {
        final completer = Completer<void>();
        var builds = 0;
        late _FakeVideoPlayerController fakeController;

        final testManager = VideoPreloadManager(
          maxCacheSize: 3,
          controllerBuilder: (url) {
            builds++;
            fakeController = _FakeVideoPlayerController(initCompleter: completer);
            return fakeController;
          },
        );
        addTearDown(testManager.disposeAll);

        await testManager.preload(['https://example.com/v1.mp4']);
        final pendingControllerFuture = testManager.getOrCreateController(
          'https://example.com/v1.mp4',
        );

        expect(builds, equals(1));
        completer.complete();

        final controller = await pendingControllerFuture;
        expect(controller, same(fakeController));
        expect(testManager.cachedCount, equals(1));
      },
    );
  });
}
