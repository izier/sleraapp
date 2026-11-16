import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/cooking/presentation/widgets/step_video_sync.dart';
import 'package:slera/features/cooking/presentation/widgets/step_youtube_embed.dart';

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
  });
}
