import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/home/presentation/providers/home_filter_provider.dart';
import 'package:slera/features/profile/presentation/pages/storage_management_page.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/media/media_cache_service.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';

class _FakeMediaCacheService implements MediaCacheService {
  int clearAllCalls = 0;

  @override
  Future<CacheSizeBreakdown> calculateCacheSizes() async =>
      const CacheSizeBreakdown(
        imageBytes: 1024,
        audioVideoBytes: 2048,
        chatMediaBytes: 512,
        tempBytes: 256,
        totalBytes: 3840,
      );

  @override
  Future<void> clearAllCache() async {
    clearAllCalls++;
  }

  @override
  Future<void> clearAudioVideoCache() async {}

  @override
  Future<void> clearChatMediaCache() async {}

  @override
  Future<void> clearImageCache() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Widget buildPage({
    required AsyncValue<List<Recipe>> libraryState,
    required MediaCacheService cacheService,
  }) {
    return ProviderScope(
      overrides: [
        mediaCacheServiceProvider.overrideWithValue(cacheService),
        homeSavedAndImportedRecipesProvider.overrideWithValue(libraryState),
      ],
      child: MaterialApp(
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const StorageManagementPage(),
      ),
    );
  }

  group('StorageManagementPage Widget Tests', () {
    testWidgets('disables Export JSON and Export Markdown while library is loading', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final cacheService = _FakeMediaCacheService();
      await tester.pumpWidget(
        buildPage(
          libraryState: const AsyncLoading<List<Recipe>>(),
          cacheService: cacheService,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final exportCard = find.ancestor(
        of: find.text('1-Tap Recipe Backup & Export (0 Sparks)'),
        matching: find.byType(SleraCard),
      );
      final exportButtons = tester
          .widgetList<SleraButton>(
            find.descendant(
              of: exportCard,
              matching: find.byType(SleraButton),
            ),
          )
          .toList();

      expect(exportButtons, hasLength(2));
      expect(
        exportButtons.every((b) => b.onPressed == null && b.isLoading),
        isTrue,
      );
    });

    testWidgets('renders breakdown rows, Clear All confirmation dialog, and error guard on export', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final cacheService = _FakeMediaCacheService();
      await tester.pumpWidget(
        buildPage(
          libraryState: AsyncError<List<Recipe>>(
            Exception('offline'),
            StackTrace.empty,
          ),
          cacheService: cacheService,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cached Images & Recipes'), findsOneWidget);
      expect(find.text('Audio & Video Clips'), findsOneWidget);
      expect(find.text('Chat Media & Previews'), findsOneWidget);
      expect(find.text('Temporary Files & Cache'), findsOneWidget);

      await tester.tap(find.text('Export JSON'));
      await tester.pump();

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('Add or save at least one recipe before exporting.'),
        findsNothing,
      );

      await tester.tap(find.text('Clear All Cached Media'));
      await tester.pumpAndSettle();

      expect(find.text('Clear All Caches?'), findsOneWidget);
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();

      expect(cacheService.clearAllCalls, 1);
    });
  });
}
