import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/cooking/presentation/widgets/step_video_sync.dart';
import 'package:slera/features/cooking/presentation/widgets/step_youtube_embed.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';

void main() {
  group('YouTube clip URL helpers', () {
    test('extracts video ID from standard, short, and Shorts URLs', () {
      expect(
        extractYouTubeVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        extractYouTubeVideoId('https://youtu.be/dQw4w9WgXcQ?t=12'),
        'dQw4w9WgXcQ',
      );
      expect(
        extractYouTubeVideoId('https://youtube.com/shorts/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(extractYouTubeVideoId('https://example.com/recipe.mp4'), isNull);
    });

    test('derives canonical source thumbnails for YouTube URLs', () {
      expect(
        youtubeVideoThumbnailUrl('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
      );
      expect(
        youtubeVideoThumbnailUrl('https://youtu.be/dQw4w9WgXcQ'),
        'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
      );
      expect(
        youtubeVideoThumbnailUrl('https://youtube.com/shorts/dQw4w9WgXcQ'),
        'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
      );
      expect(youtubeVideoThumbnailUrl('https://example.com/recipe'), isNull);
      expect(youtubeVideoThumbnailUrl(null), isNull);
    });

    test('builds embed and watch URLs with start and end clip bounds', () {
      expect(
        buildYouTubeClipEmbedUrl(
          videoId: 'dQw4w9WgXcQ',
          startSeconds: 15,
          endSeconds: 38,
        ),
        'https://www.youtube.com/embed/dQw4w9WgXcQ?playsinline=1&rel=0&enablejsapi=1&start=15&end=38',
      );
      expect(
        buildYouTubeClipEmbedUrl(
          videoId: 'dQw4w9WgXcQ',
          startSeconds: 15,
          endSeconds: 38,
          enforceClipEnd: false,
        ),
        'https://www.youtube.com/embed/dQw4w9WgXcQ?playsinline=1&rel=0&enablejsapi=1&start=15',
      );
      expect(
        buildYouTubeClipWatchUrl(videoId: 'dQw4w9WgXcQ', startSeconds: 15),
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=15s',
      );
      expect(formatClipTimestampRange(15, 38), '00:15 – 00:38');
      expect(formatClipTimestampRange(15, null), '00:15');
    });

    test('detects portrait YouTube Shorts URLs', () {
      expect(
        isPortraitYouTubeUrl('https://www.youtube.com/shorts/Pap9qlLcweI'),
        isTrue,
      );
      expect(
        isPortraitYouTubeUrl('https://youtube.com/shorts/abc123?feature=share'),
        isTrue,
      );
      expect(
        isPortraitYouTubeUrl('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        isFalse,
      );
      expect(isPortraitYouTubeUrl('https://youtu.be/dQw4w9WgXcQ'), isFalse);
    });

    test('includes explicit non-YouTube origin when provided', () {
      final embedUrl = buildYouTubeClipEmbedUrl(
        videoId: 'Pap9qlLcweI',
        startSeconds: 19,
        autoplay: true,
        enforceClipEnd: false,
        origin: 'https://sleraapp.web.app',
      );
      final parsed = Uri.parse(embedUrl);
      expect(parsed.queryParameters['origin'], 'https://sleraapp.web.app');
      expect(parsed.queryParameters['autoplay'], '1');
      expect(parsed.queryParameters['start'], '19');
      expect(parsed.queryParameters.containsKey('end'), isFalse);

      final defaultParsed = Uri.parse(
        buildYouTubeClipEmbedUrl(videoId: 'Pap9qlLcweI'),
      );
      expect(defaultParsed.queryParameters.containsKey('origin'), isFalse);
    });
  });

  group('StepVideoSync widget', () {
    testWidgets(
      'suppresses un-timestamped fallback video when requireStepClipForFallback is true',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: [],
                fallbackSourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
                requireStepClipForFallback: true,
              ),
            ),
          ),
        );

        expect(find.byType(StepYouTubeEmbed), findsNothing);
      },
    );

    testWidgets(
      'renders timestamp-bounded step clip from YouTube fallback source',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: [],
                videoTimestamp: 15,
                videoEndTimestamp: 38,
                fallbackSourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
                requireStepClipForFallback: true,
                height: 200,
              ),
            ),
          ),
        );

        expect(find.byType(StepYouTubeEmbed), findsOneWidget);
        expect(find.text('00:15 – 00:38'), findsOneWidget);
      },
    );

    testWidgets(
      'updates timestamp in place when enforceClipEnd is false for full cooking video',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: [],
                videoTimestamp: 15,
                videoEndTimestamp: 38,
                fallbackSourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
                enforceClipEnd: false,
                autoActivateEmbed: true,
                height: 200,
              ),
            ),
          ),
        );

        expect(find.byType(StepYouTubeEmbed), findsOneWidget);
        expect(find.text('00:15'), findsOneWidget);
        expect(find.text('00:15 – 00:38'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: [],
                videoTimestamp: 42,
                videoEndTimestamp: 75,
                fallbackSourceUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
                enforceClipEnd: false,
                autoActivateEmbed: true,
                height: 200,
              ),
            ),
          ),
        );

        expect(find.byType(StepYouTubeEmbed), findsOneWidget);
        expect(find.text('00:42'), findsOneWidget);
      },
    );

    testWidgets(
      'frames portrait YouTube Shorts inside centered 9:16 container with restart and fullscreen buttons',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                videoTimestamp: 19,
                compactPortrait: true,
                height: 220,
              ),
            ),
          ),
        );

        final aspectFinder = find.byType(AspectRatio);
        expect(aspectFinder, findsOneWidget);
        final aspect = tester.widget<AspectRatio>(aspectFinder);
        expect(aspect.aspectRatio, closeTo(9 / 16, 0.01));

        expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
        expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);

        await tester.tap(find.byIcon(Icons.fullscreen_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // Fullscreen modal renders inner StepVideoSync without nested fullscreen button
        expect(find.byType(StepVideoSync), findsNWidgets(2));
      },
    );

    testWidgets(
      'supports in-place fullscreen and compact PiP callbacks without remounting',
      (tester) async {
        var activatedCount = 0;
        var fullscreenRequestedCount = 0;
        var exitFullscreenCount = 0;
        var dismissCompactCount = 0;
        var isFullscreen = false;
        var isCompact = false;

        late StateSetter outerSetState;
        final playerKey = GlobalKey<StepVideoSyncState>();

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: StatefulBuilder(
              builder: (context, setState) {
                outerSetState = setState;
                return Scaffold(
                  body: StepVideoSync(
                    key: playerKey,
                    imageUrls: const [],
                    videoUrls: const ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                    videoTimestamp: 19,
                    enforceClipEnd: false,
                    fullscreenMode: isFullscreen,
                    compactMode: isCompact,
                    height: isFullscreen
                        ? MediaQuery.sizeOf(context).height
                        : 220,
                    onActivated: () => activatedCount++,
                    onFullscreenRequested: () {
                      fullscreenRequestedCount++;
                      outerSetState(() => isFullscreen = true);
                    },
                    onExitFullscreen: () {
                      exitFullscreenCount++;
                      outerSetState(() => isFullscreen = false);
                    },
                    onDismissCompact: () {
                      dismissCompactCount++;
                      outerSetState(() => isCompact = false);
                    },
                  ),
                );
              },
            ),
          ),
        );

        final initialState = playerKey.currentState;
        expect(initialState, isNotNull);
        final initialEmbedElement =
            tester.element(find.byType(StepYouTubeEmbed));

        await tester.tap(find.byIcon(Icons.replay_rounded));
        await tester.pump();
        expect(activatedCount, 1);

        await tester.tap(find.byIcon(Icons.fullscreen_rounded));
        await tester.pump();
        expect(fullscreenRequestedCount, 1);
        expect(find.byType(StepVideoSync), findsOneWidget);
        expect(playerKey.currentState, same(initialState));
        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialEmbedElement),
        );
        final exitButtonFinder = find.byIcon(Icons.fullscreen_exit_rounded);
        expect(exitButtonFinder, findsOneWidget);
        final fullscreenButtons = find.byType(SleraIconButton);
        expect(tester.getSize(fullscreenButtons.first), const Size(44, 44));
        final fullscreenEmbedBottom =
            tester.getBottomRight(find.byType(StepYouTubeEmbed)).dy;
        final fullscreenExitTop = tester.getTopLeft(exitButtonFinder).dy;
        expect(fullscreenExitTop, greaterThanOrEqualTo(fullscreenEmbedBottom));

        await tester.tap(exitButtonFinder);
        await tester.pump();
        expect(exitFullscreenCount, 1);
        expect(playerKey.currentState, same(initialState));
        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialEmbedElement),
        );

        outerSetState(() => isCompact = true);
        await tester.pump();
        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialEmbedElement),
        );
        expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
        expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);

        final compactButtons = find.byType(SleraIconButton);
        expect(compactButtons, findsNWidgets(3));
        expect(
          tester.widget<SleraIconButton>(compactButtons.first).variant,
          SleraIconButtonVariant.tonal,
        );
        final compactEmbedTop = tester.getTopLeft(find.byType(StepYouTubeEmbed)).dy;
        final compactReplayBottom =
            tester.getBottomRight(find.byIcon(Icons.replay_rounded)).dy;
        final compactFullscreenBottom =
            tester.getBottomRight(find.byIcon(Icons.fullscreen_rounded)).dy;
        expect(compactReplayBottom, lessThanOrEqualTo(compactEmbedTop));
        expect(compactFullscreenBottom, lessThanOrEqualTo(compactEmbedTop));

        await tester.tap(compactButtons.last);
        await tester.pump();
        expect(dismissCompactCount, 1);
        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialEmbedElement),
        );
      },
    );

    testWidgets(
      'honors explicit smaller inline height without vertical overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: SizedBox(
                width: 390,
                height: 280,
                child: StepVideoSync(
                  imageUrls: [],
                  videoUrls: ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                  videoTimestamp: 19,
                  enforceClipEnd: false,
                  height: 280,
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(StepVideoSync)).height, 280);
      },
    );

    testWidgets(
      'places controls below landscape embed so replay and fullscreen never overlap player HUD',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: SizedBox(
                width: 360,
                child: StepVideoSync(
                  imageUrls: [],
                  videoUrls: ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'],
                  videoTimestamp: 19,
                  enforceClipEnd: false,
                  height: 280,
                ),
              ),
            ),
          ),
        );

        final embedBottom =
            tester.getBottomRight(find.byType(StepYouTubeEmbed)).dy;
        final replayTop =
            tester.getTopLeft(find.byIcon(Icons.replay_rounded)).dy;
        final fullscreenTop =
            tester.getTopLeft(find.byIcon(Icons.fullscreen_rounded)).dy;
        expect(replayTop, greaterThanOrEqualTo(embedBottom));
        expect(fullscreenTop, greaterThanOrEqualTo(embedBottom));
      },
    );

    testWidgets(
      'stacks portrait side-pillar controls vertically at bottom-right without shrinking video height',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: SizedBox(
                width: 358,
                child: StepVideoSync(
                  imageUrls: [],
                  videoUrls: ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                  videoTimestamp: 19,
                  enforceClipEnd: false,
                  height: 354,
                ),
              ),
            ),
          ),
        );

        final embedRight =
            tester.getTopRight(find.byType(StepYouTubeEmbed)).dx;
        final embedBottom =
            tester.getBottomRight(find.byType(StepYouTubeEmbed)).dy;
        final replayPos =
            tester.getTopLeft(find.byIcon(Icons.replay_rounded));
        final fullscreenPos =
            tester.getTopLeft(find.byIcon(Icons.fullscreen_rounded));
        expect(replayPos.dx, greaterThanOrEqualTo(embedRight));
        expect(fullscreenPos.dx, greaterThanOrEqualTo(embedRight));
        expect(fullscreenPos.dy, greaterThan(replayPos.dy));
        expect(embedBottom, closeTo(354.0, 1.0));
      },
    );

    testWidgets(
      'fills compact PiP video width edge-to-edge without side margins',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: SizedBox(
                width: 126,
                height: 264,
                child: StepVideoSync(
                  imageUrls: [],
                  videoUrls: ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                  videoTimestamp: 19,
                  compactMode: true,
                  height: 264,
                ),
              ),
            ),
          ),
        );

        final embedSize = tester.getSize(find.byType(StepYouTubeEmbed));
        expect(embedSize.width, closeTo(126.0, 1.0));
      },
    );

    testWidgets(
      'disables PageView physics and propagates fullscreen & horizontal drag config to StepYouTubeEmbed',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'],
                fullscreenMode: true,
                height: 360,
              ),
            ),
          ),
        );

        final pageView = tester.widget<PageView>(find.byType(PageView));
        expect(pageView.physics, isA<NeverScrollableScrollPhysics>());
        final embed = tester.widget<StepYouTubeEmbed>(
          find.byType(StepYouTubeEmbed),
        );
        expect(embed.fullscreenMode, isTrue);
        expect(embed.allowHorizontalDragGestures, isTrue);
      },
    );

    testWidgets(
      'keeps PageView scrollable and yields horizontal drag when multiple media items exist',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: ['https://example.com/step1.jpg'],
                videoUrls: ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'],
                height: 280,
              ),
            ),
          ),
        );

        final pageView = tester.widget<PageView>(find.byType(PageView));
        expect(pageView.physics, isNull);
        pageView.controller?.jumpToPage(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final embed = tester.widget<StepYouTubeEmbed>(
          find.byType(StepYouTubeEmbed),
        );
        expect(embed.fullscreenMode, isFalse);
        expect(embed.allowHorizontalDragGestures, isFalse);
      },
    );

    testWidgets(
      'keeps StepYouTubeEmbed hit-testable across inline, compact PiP, and fullscreen modes',
      (tester) async {
        for (final mode in [
          (fullscreen: false, compact: false),
          (fullscreen: false, compact: true),
          (fullscreen: true, compact: false),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
              home: Scaffold(
                body: StepVideoSync(
                  imageUrls: const [],
                  videoUrls: const ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'],
                  fullscreenMode: mode.fullscreen,
                  compactMode: mode.compact,
                  height: mode.compact ? 157 : 300,
                ),
              ),
            ),
          );

          expect(
            find.byType(StepYouTubeEmbed).hitTestable(),
            findsOneWidget,
            reason: 'Expected StepYouTubeEmbed hit-testable for $mode',
          );
        }
      },
    );
  });
}
