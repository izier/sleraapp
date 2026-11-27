import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/plates/presentation/widgets/slera_cook_card_canvas.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/sharing/share_card_service.dart';
import 'package:slera/shared/widgets/media/recipe_image.dart';

void main() {
  group('ShareCardService Unit Tests', () {
    test('buildShareUrl generates correct URL for recipe', () {
      final url = ShareCardService.buildShareUrl(id: 'recipe_123', type: 'recipe');
      expect(url, contains('rendersharecard'));
      expect(url, contains('id=recipe_123'));
      expect(url, contains('type=recipe'));
    });

    test('buildShareUrl generates correct URL for bite', () {
      final url = ShareCardService.buildShareUrl(id: 'bite_999', type: 'bite');
      expect(url, contains('rendersharecard'));
      expect(url, contains('id=bite_999'));
      expect(url, contains('type=bite'));
    });

    test('buildShareUrl returns empty string for blank ID', () {
      final url = ShareCardService.buildShareUrl(id: '   ');
      expect(url, isEmpty);
    });

    test('resolveStoryImageProvider returns null for empty URL and ResizeImage for valid URL', () {
      expect(ShareCardService.resolveStoryImageProvider(null), isNull);
      expect(ShareCardService.resolveStoryImageProvider('  '), isNull);
      final provider = ShareCardService.resolveStoryImageProvider(
        'https://example.com/dish.jpg',
      );
      expect(provider, isA<ResizeImage>());
    });

    testWidgets(
      'captureCookCardPng awaits image preload and a painted frame before calling toImage',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 2000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repaintKey = GlobalKey();
        late BuildContext capturedContext;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  capturedContext = context;
                  return RepaintBoundary(
                    key: repaintKey,
                    child: const SleraCookCardCanvas(
                      data: SleraCookCardData(
                        title: 'Garlic Butter Salmon',
                        cookTimeLabel: '25 min',
                        homeCostPerServing: 6.5,
                        estimatedSavingsVsTakeout: 11.5,
                        currency: 'USD',
                        rescuedIngredients: ['Spinach', 'Lemon'],
                        rating: 5.0,
                        tweakNote: 'Extra crispy skin',
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final events = <String>[];
        final pngBytes = await tester.runAsync(() async {
          return ShareCardService.captureCookCardPng(
            context: capturedContext,
            repaintKey: repaintKey,
            photoUrl: 'https://example.com/salmon.jpg',
            pixelRatio: 1.0,
            precacher: (provider, ctx) async {
              events.add('precache');
            },
            frameWaiter: () async {
              events.add('frame');
            },
          );
        });

        expect(events, equals(['precache', 'frame']));
        expect(pngBytes, isNotNull);
        expect(pngBytes!.length, greaterThan(64));
        // Valid PNG magic header: 0x89 0x50 0x4E 0x47
        expect(pngBytes.sublist(0, 4), equals([0x89, 0x50, 0x4E, 0x47]));
      },
    );

    testWidgets(
      'preloadImageIfPresent returns false cleanly when precacher throws without hanging',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        final ok = await ShareCardService.preloadImageIfPresent(
          capturedContext,
          'https://example.com/broken.jpg',
          precacher: (_, _) async => throw Exception('404 not found'),
        );
        expect(ok, isFalse);
      },
    );

    testWidgets(
      'shareStoryImage writes PNG file and passes XFile to SharePlus',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        ShareParams? capturedParams;
        final ok = await tester.runAsync(() async {
          final tempDir = await Directory.systemTemp.createTemp(
            'slera_share_test_',
          );
          try {
            return await ShareCardService.shareStoryImage(
              capturedContext,
              imageBytes: Uint8List.fromList([
                0x89,
                0x50,
                0x4E,
                0x47,
                0x01,
                0x02,
              ]),
              title: 'Slera Story',
              caption: 'Cooked at home!',
              tempDirProvider: () async => tempDir,
              shareInvoker: (params) async {
                capturedParams = params;
              },
            );
          } finally {
            if (await tempDir.exists()) {
              await tempDir.delete(recursive: true);
            }
          }
        });

        expect(ok, isTrue);
        expect(capturedParams, isNotNull);
        expect(capturedParams!.files, hasLength(1));
        expect(capturedParams!.files!.single.path, endsWith('.png'));
      },
    );

    testWidgets(
      'shareStoryImage on Web uses XFile.fromData without path_provider and falls back to web download',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        String? downloadedName;
        String? downloadedMime;
        Uint8List? downloadedBytes;

        final ok = await ShareCardService.shareStoryImage(
          capturedContext,
          imageBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
          title: 'Web Story',
          caption: 'Web Caption',
          isWebOverride: true,
          shareInvoker: (_) async {
            throw UnsupportedError('Web Share API unavailable');
          },
          webDownloadInvoker: ({
            required bytes,
            required fileName,
            required mimeType,
          }) {
            downloadedBytes = bytes;
            downloadedName = fileName;
            downloadedMime = mimeType;
            return true;
          },
        );

        expect(ok, isTrue);
        expect(downloadedBytes, equals([0x89, 0x50, 0x4E, 0x47]));
        expect(downloadedName, endsWith('.png'));
        expect(downloadedMime, 'image/png');
      },
    );

    testWidgets(
      'shareStoryImage on Web invokes webDownloadInvoker directly when shareInvoker is null',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        String? downloadedName;
        String? downloadedMime;
        Uint8List? downloadedBytes;

        final ok = await ShareCardService.shareStoryImage(
          capturedContext,
          imageBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
          title: 'Web Direct Story',
          caption: 'Web Direct Caption',
          isWebOverride: true,
          webDownloadInvoker: ({
            required bytes,
            required fileName,
            required mimeType,
          }) {
            downloadedBytes = bytes;
            downloadedName = fileName;
            downloadedMime = mimeType;
            return true;
          },
        );

        expect(ok, isTrue);
        expect(downloadedBytes, equals([0x89, 0x50, 0x4E, 0x47]));
        expect(downloadedName, startsWith('slera_story_'));
        expect(downloadedName, endsWith('.png'));
        expect(downloadedMime, 'image/png');
      },
    );

    testWidgets(
      'shareStoryImage on Web falls back to webDownloadInvoker when shareResultInvoker returns unavailable or times out',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        var downloadCalls = 0;
        final okUnavailable = await ShareCardService.shareStoryImage(
          capturedContext,
          imageBytes: Uint8List.fromList([1, 2, 3]),
          title: 'Unavailable Test',
          isWebOverride: true,
          shareResultInvoker: (_) async =>
              const ShareResult('unavailable', ShareResultStatus.unavailable),
          webDownloadInvoker: ({
            required bytes,
            required fileName,
            required mimeType,
          }) {
            downloadCalls++;
            return true;
          },
        );
        expect(okUnavailable, isTrue);
        expect(downloadCalls, 1);

        final okTimeout = await tester.runAsync(() async {
          return ShareCardService.shareStoryImage(
            capturedContext,
            imageBytes: Uint8List.fromList([4, 5, 6]),
            title: 'Timeout Test',
            isWebOverride: true,
            webShareTimeout: const Duration(milliseconds: 20),
            shareInvoker: (_) => Completer<void>().future,
            webDownloadInvoker: ({
              required bytes,
              required fileName,
              required mimeType,
            }) {
              downloadCalls++;
              return true;
            },
          );
        });
        expect(okTimeout, isTrue);
        expect(downloadCalls, 2);
      },
    );

    testWidgets(
      'captureCookCardPng returns null cleanly when renderTimeout expires',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 2000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repaintKey = GlobalKey();
        late BuildContext capturedContext;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  capturedContext = context;
                  return RepaintBoundary(
                    key: repaintKey,
                    child: const SleraCookCardCanvas(
                      data: SleraCookCardData(title: 'Timeout Card'),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bytes = await tester.runAsync(() async {
          return ShareCardService.captureCookCardPng(
            context: capturedContext,
            repaintKey: repaintKey,
            renderTimeout: Duration.zero,
            frameWaiter: () async {},
          );
        });
        expect(bytes, isNull);
      },
    );

    testWidgets(
      'SleraCookCardCanvas disables Web platform-view RecipeImage inside RepaintBoundary',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: const Scaffold(
              body: SleraCookCardCanvas(
                data: SleraCookCardData(
                  title: 'Web Capturable Card',
                  photoUrl: 'https://example.com/dish.jpg',
                ),
              ),
            ),
          ),
        );

        final recipeImage = tester.widget<RecipeImage>(
          find.byType(RecipeImage),
        );
        expect(recipeImage.usePlatformViewOnWeb, isFalse);
      },
    );
  });
}
