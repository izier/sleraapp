import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/features/cooking/presentation/widgets/step_social_video_embed.dart';
import 'package:slera/features/cooking/presentation/widgets/step_video_sync.dart';
import 'package:slera/features/cooking/presentation/widgets/step_youtube_embed.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/media/web_embed_pointer_guard.dart';

Finder _findAppIcon(AppIconPair pair, {bool selected = false}) =>
    find.byWidgetPredicate(
      (w) => w is AppIcon && w.iconPair == pair && w.selected == selected,
    );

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
        'https://www.youtube.com/embed/dQw4w9WgXcQ?playsinline=1&rel=0&fs=1&enablejsapi=1&start=15&end=38',
      );
      expect(
        buildYouTubeClipEmbedUrl(
          videoId: 'dQw4w9WgXcQ',
          startSeconds: 15,
          endSeconds: 38,
          enforceClipEnd: false,
        ),
        'https://www.youtube.com/embed/dQw4w9WgXcQ?playsinline=1&rel=0&fs=1&enablejsapi=1&start=15',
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

    test('extracts TikTok and Instagram embed refs and builds official embed URLs', () {
      final tt = extractSocialVideoRef(
        'https://www.tiktok.com/@chef/video/7429102938475610291',
      );
      expect(tt, isNotNull);
      expect(tt!.platform, SocialVideoPlatform.tiktok);
      expect(tt.id, '7429102938475610291');
      expect(tt.supportsJsTimestampSeek, isTrue);
      expect(
        buildTikTokPlayerEmbedUrl(tt.id, autoplay: true),
        'https://www.tiktok.com/player/v1/7429102938475610291?controls=1&rel=0&music_info=0&description=0&autoplay=1',
      );

      final igReel = extractSocialVideoRef(
        'https://www.instagram.com/reel/C8abcXYZ123/?igsh=abc',
      );
      expect(igReel, isNotNull);
      expect(igReel!.platform, SocialVideoPlatform.instagram);
      expect(igReel.id, 'C8abcXYZ123');
      expect(igReel.isInstagramReel, isTrue);
      expect(igReel.supportsJsTimestampSeek, isFalse);
      expect(
        buildInstagramEmbedUrl(igReel.id, isReel: igReel.isInstagramReel),
        'https://www.instagram.com/reel/C8abcXYZ123/embed/captioned/',
      );

      final igPost = extractSocialVideoRef('https://www.instagram.com/p/C9post123/');
      expect(igPost, isNotNull);
      expect(igPost!.isInstagramReel, isFalse);
      expect(
        buildInstagramEmbedUrl(igPost.id, isReel: igPost.isInstagramReel),
        'https://www.instagram.com/p/C9post123/embed/captioned/',
      );

      expect(extractSocialVideoRef('https://vt.tiktok.com/ZS12345/'), isNull);
    });
  });

  group('StepVideoSync widget', () {
    testWidgets(
      'renders StepSocialVideoEmbed for TikTok and Instagram fallbackSourceUrl',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: [],
                videoTimestamp: 12,
                videoEndTimestamp: 28,
                fallbackSourceUrl:
                    'https://www.tiktok.com/@chef/video/7429102938475610291',
                height: 360,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(StepSocialVideoEmbed), findsOneWidget);
        expect(find.text('Watch on TikTok'), findsOneWidget);
        expect(find.text('00:12 – 00:28'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: StepVideoSync(
                imageUrls: [],
                videoUrls: [],
                fallbackSourceUrl: 'https://www.instagram.com/reel/C8abcXYZ123/',
                height: 360,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(StepSocialVideoEmbed), findsOneWidget);
        expect(find.text('Watch on Instagram'), findsOneWidget);
      },
    );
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
      'keeps portrait YouTube Shorts in 9:16 ratio without dark background or fullscreen overlay button',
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
                imageUrls: ['https://example.com/step1.jpg'],
                videoUrls: ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                videoTimestamp: 19,
                compactPortrait: true,
                height: 288,
              ),
            ),
          ),
        );

        // No fullscreen icon button on image slide
        expect(_findAppIcon(AppIcons.fullscreen), findsNothing);
        expect(_findAppIcon(AppIcons.fullscreen, selected: true), findsNothing);

        // Swipe to YouTube Shorts slide
        final pageView = tester.widget<PageView>(find.byType(PageView));
        pageView.controller?.jumpToPage(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Portrait YouTube embed strictly matches 9:16 with no dark canvas box
        final embedSize = tester.getSize(find.byType(StepYouTubeEmbed));
        expect(embedSize.height, closeTo(288.0, 1.0));
        expect(embedSize.width, closeTo(288.0 * (9 / 16), 1.0));
        expect(_findAppIcon(AppIcons.fullscreen), findsNothing);
        expect(_findAppIcon(AppIcons.fullscreen, selected: true), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == AppColors.bgDark,
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'supports in-place compact PiP and fillFrame updates without remounting',
      (tester) async {
        var activatedCount = 0;
        var isCompact = false;
        var fillFrame = false;

        late StateSetter outerSetState;
        final playerKey = GlobalKey<StepVideoSyncState>();

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: StatefulBuilder(
              builder: (context, setState) {
                outerSetState = setState;
                return Scaffold(
                  body: SizedBox(
                    width: isCompact ? 180 : 390,
                    child: StepVideoSync(
                      key: playerKey,
                      imageUrls: const [],
                      videoUrls: const [
                        'https://www.youtube.com/shorts/Pap9qlLcweI',
                      ],
                      videoTimestamp: 19,
                      enforceClipEnd: false,
                      compactMode: isCompact,
                      fillFrame: fillFrame,
                      height: isCompact ? 320 : 340,
                      onActivated: () => activatedCount++,
                    ),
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
        expect(_findAppIcon(AppIcons.fullscreen), findsNothing);

        initialState!.restartFromTimestamp();
        await tester.pump();
        expect(activatedCount, 1);

        outerSetState(() {
          isCompact = true;
          fillFrame = true;
        });
        await tester.pump();
        expect(playerKey.currentState, same(initialState));
        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialEmbedElement),
        );
        expect(
          tester.getSize(find.byType(StepYouTubeEmbed)).width,
          closeTo(180.0, 1.0),
        );
      },
    );

    testWidgets(
      'preserves StepYouTubeEmbed element identity across Hero, PiP, Expanded PiP, and larger Cooking transitions',
      (tester) async {
        final playerKey = GlobalKey<StepVideoSyncState>();
        late StateSetter outerSetState;
        var mode = 'hero';

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  outerSetState = setState;
                  final isHero = mode == 'hero';
                  final isCompactPip = mode == 'pip';
                  final isExpandedPip = mode == 'expanded_pip';
                  final isLargerCooking = mode == 'larger_cooking';
                  final width = switch (mode) {
                    'hero' || 'larger_cooking' => 390.0,
                    'expanded_pip' => 300.0,
                    _ => 180.0,
                  };
                  final height = switch (mode) {
                    'hero' => 560.0,
                    'larger_cooking' => 420.0,
                    'expanded_pip' => 533.0,
                    _ => 320.0,
                  };
                  return SizedBox(
                    width: width,
                    height: height,
                    child: StepVideoSync(
                      key: playerKey,
                      imageUrls: const [],
                      videoUrls: const [
                        'https://www.youtube.com/shorts/Pap9qlLcweI',
                      ],
                      videoTimestamp: 19,
                      enforceClipEnd: false,
                      autoActivateEmbed: true,
                      compactMode: isCompactPip,
                      fillFrame: isHero || isCompactPip || isExpandedPip || isLargerCooking,
                      fillAvailableWidth: isHero || isLargerCooking,
                      borderRadius: isHero
                          ? BorderRadius.zero
                          : BorderRadius.circular(20),
                      height: height,
                    ),
                  );
                },
              ),
            ),
          ),
        );

        final initialState = playerKey.currentState;
        final initialEmbedElement = tester.element(find.byType(StepYouTubeEmbed));
        expect(initialState, isNotNull);

        for (final nextMode in const [
          'pip',
          'expanded_pip',
          'hero',
          'larger_cooking',
          'pip',
        ]) {
          outerSetState(() => mode = nextMode);
          await tester.pump();
          expect(playerKey.currentState, same(initialState));
          expect(
            tester.element(find.byType(StepYouTubeEmbed)),
            same(initialEmbedElement),
            reason: 'Expected embed element identity preserved for mode $nextMode',
          );
        }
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
      'keeps landscape embed clean without external replay or fullscreen overlay buttons',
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
                  height: 220,
                ),
              ),
            ),
          ),
        );

        expect(find.byType(StepYouTubeEmbed), findsOneWidget);
        expect(_findAppIcon(AppIcons.undo), findsNothing);
        expect(_findAppIcon(AppIcons.fullscreen), findsNothing);
      },
    );

    testWidgets(
      'fills 9:16 portrait PiP container edge-to-edge without side margins or dark canvas',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: SizedBox(
                width: 166.5,
                height: 296,
                child: StepVideoSync(
                  imageUrls: [],
                  videoUrls: ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                  videoTimestamp: 19,
                  compactMode: true,
                  fillFrame: true,
                  height: 296,
                ),
              ),
            ),
          ),
        );

        final embedSize = tester.getSize(find.byType(StepYouTubeEmbed));
        expect(embedSize.width, closeTo(166.5, 1.0));
        expect(embedSize.height, closeTo(296.0, 1.0));
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == AppColors.bgDark,
          ),
          findsNothing,
        );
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

    testWidgets(
      'stretches singular hero video across full screen width with zero border radius when fillAvailableWidth is true',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: SizedBox(
                width: 390,
                height: 560,
                child: StepVideoSync(
                  imageUrls: [],
                  videoUrls: ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                  fillFrame: true,
                  fillAvailableWidth: true,
                  borderRadius: BorderRadius.zero,
                  height: 560,
                ),
              ),
            ),
          ),
        );

        final embedSize = tester.getSize(find.byType(StepYouTubeEmbed));
        expect(embedSize.width, closeTo(390.0, 1.0));
        expect(embedSize.height, closeTo(560.0, 1.0));
        final embed = tester.widget<StepYouTubeEmbed>(
          find.byType(StepYouTubeEmbed),
        );
        expect(embed.borderRadius, BorderRadius.zero);
      },
    );

    testWidgets(
      'pauseVideo increments StepYouTubeEmbed pauseToken without remounting element',
      (tester) async {
        final playerKey = GlobalKey<StepVideoSyncState>();

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: Scaffold(
              body: StepVideoSync(
                key: playerKey,
                imageUrls: const [],
                videoUrls: const ['https://www.youtube.com/shorts/Pap9qlLcweI'],
                videoTimestamp: 19,
                enforceClipEnd: false,
                height: 300,
              ),
            ),
          ),
        );

        final initialElement = tester.element(find.byType(StepYouTubeEmbed));
        final initialEmbed = tester.widget<StepYouTubeEmbed>(
          find.byType(StepYouTubeEmbed),
        );
        expect(initialEmbed.pauseToken, 0);

        playerKey.currentState!.pauseVideo();
        await tester.pump();

        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialElement),
        );
        final updatedEmbed = tester.widget<StepYouTubeEmbed>(
          find.byType(StepYouTubeEmbed),
        );
        expect(updatedEmbed.pauseToken, 1);
      },
    );
  });

  group('WebModalRouteObserver', () {
    testWidgets('tracks PopupRoute dialogs so Web embeds yield pointers', (
      tester,
    ) async {
      WebEmbedPointerGuard.resetForTest();
      expect(WebEmbedPointerGuard.modalOpen.value, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [WebModalRouteObserver()],
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => const Dialog(child: Text('Timer Modal')),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(WebEmbedPointerGuard.modalOpen.value, isTrue);

      Navigator.of(tester.element(find.text('Timer Modal'))).pop();
      await tester.pumpAndSettle();
      expect(WebEmbedPointerGuard.modalOpen.value, isFalse);
    });

    testWidgets(
      'preferredInlineHeight clamps safely on short landscape screens',
      (tester) async {
        tester.view.physicalSize = const Size(812, 375);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late double portraitHeight;
        late double compactHeight;
        late double landscapeHeight;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                portraitHeight = StepVideoSync.preferredInlineHeight(
                  context,
                  videoUrl: 'https://www.youtube.com/shorts/Pap9qlLcweI',
                );
                compactHeight = StepVideoSync.preferredInlineHeight(
                  context,
                  videoUrl: 'https://www.youtube.com/shorts/Pap9qlLcweI',
                  compactPortrait: true,
                );
                landscapeHeight = StepVideoSync.preferredInlineHeight(
                  context,
                  videoUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        const maxExpected = 375.0 * 0.62;
        expect(portraitHeight, lessThanOrEqualTo(maxExpected));
        expect(compactHeight, lessThanOrEqualTo(maxExpected));
        expect(landscapeHeight, lessThanOrEqualTo(maxExpected));
      },
    );
  });
}
