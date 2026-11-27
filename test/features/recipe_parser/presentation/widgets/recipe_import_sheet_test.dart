import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/config/cloud_functions_config.dart';
import 'package:slera/app/config/env_config.dart';
import 'package:slera/app/config/feature_flags.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_snapshot_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/badges/slera_badge.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser user) : super(AsyncData(user));
}

class _FakeRecipeParserController extends RecipeParserController {
  @override
  Future<RecipeImportJob?> build() async => null;
}

class _NeedsMoreContentRecipeParserController extends RecipeParserController {
  @override
  Future<RecipeImportJob?> build() async => RecipeImportJob(
    id: 'job_social_fallback',
    userId: 'user_free',
    input: 'https://www.instagram.com/reel/C888XYZ/',
    sourceUrl: 'https://www.instagram.com/reel/C888XYZ/',
    status: RecipeImportStatus.needsMoreContent,
    error: 'Slera could not read enough recipe details from this link.',
    createdAt: DateTime.utc(2026, 11, 20),
  );
}

class _BusyStopRecipeParserController extends RecipeParserController {
  int stopCalls = 0;

  @override
  Future<RecipeImportJob?> build() async => RecipeImportJob(
    id: 'job_busy_1',
    userId: 'user_free',
    input: 'https://www.allrecipes.com/recipe/10813/',
    sourceUrl: 'https://www.allrecipes.com/recipe/10813/',
    status: RecipeImportStatus.processing,
    createdAt: DateTime.utc(2026, 11, 27),
  );

  @override
  Future<void> stop() async {
    stopCalls++;
    state = const AsyncData(null);
  }
}

void main() {
  Widget buildSheetApp(
    AiCreditSnapshot snapshot, {
    Locale locale = const Locale('en'),
    bool needsMoreContent = false,
  }) {
    return ProviderScope(
      overrides: [
        recipeParserControllerProvider.overrideWith(
          needsMoreContent
              ? _NeedsMoreContentRecipeParserController.new
              : _FakeRecipeParserController.new,
        ),
        aiCreditSnapshotProvider.overrideWith((ref) => Stream.value(snapshot)),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('id')],
        home: const Scaffold(body: RecipeImportSheet()),
      ),
    );
  }

  group('RecipeImportSheet & Horizon-1 Gate Tests', () {
    final freeSnapshot = AiCreditSnapshot(
      accountId: 'user_free',
      periodId: '2026-11',
      tier: SubscriptionTier.free,
      entitlement: AiCreditPolicy.entitlementFor(SubscriptionTier.free),
      monthlyGranted: 15,
      monthlyUsed: 2,
      dailyGuardrail: 5,
      dailyUsed: 0,
      monthlyResetAt: DateTime.utc(2026, 12, 1),
      dailyResetAt: DateTime.utc(2026, 11, 16),
      isEstimated: false,
      isSignedIn: true,
    );

    testWidgets('shows localized remaining AI credits SleraBadge in English', (
      tester,
    ) async {
      await tester.pumpWidget(buildSheetApp(freeSnapshot));
      await tester.pumpAndSettle();

      expect(find.byType(SleraBadge), findsOneWidget);
      expect(find.text('13 of 15 monthly Sparks left'), findsOneWidget);
      expect(find.text('Paste link'), findsOneWidget);
      expect(find.text('From photo'), findsOneWidget);
      expect(
        find.text('Import Paprika / JSON Backup (0 Sparks)'),
        findsOneWidget,
      );
      expect(find.text('Video'), findsNothing);
    });

    testWidgets('shows localized remaining AI credits SleraBadge in Indonesian', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSheetApp(freeSnapshot, locale: const Locale('id')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SleraBadge), findsOneWidget);
      expect(find.text('13 dari 15 Sparks bulanan tersisa'), findsOneWidget);
      expect(find.text('Tempel tautan'), findsOneWidget);
      expect(find.text('Dari foto'), findsOneWidget);
      expect(
        find.text('Impor Cadangan Paprika / JSON (0 Spark)'),
        findsOneWidget,
      );
      expect(find.text('Video'), findsNothing);
    });

    test('gates Horizon-2+ non-core entry points and aligns EnvConfig base URL', () {
      expect(FeatureFlags.enableMessagingReceiptForwarder, isFalse);
      expect(FeatureFlags.enableChatCalls, isFalse);
      expect(FeatureFlags.enableB2BCatering, isFalse);
      expect(FeatureFlags.enableEphemeralChatMedia, isFalse);
      expect(EnvConfig.dev().apiBaseUrl, CloudFunctionsConfig.baseUrl);
      expect(EnvConfig.prod().apiBaseUrl, CloudFunctionsConfig.baseUrl);
    });

    testWidgets(
      'shows Guided Fallback card with Upload Video, Upload Screenshots, and Paste Caption on needsMoreContent (EN)',
      (tester) async {
        await tester.pumpWidget(
          buildSheetApp(freeSnapshot, needsMoreContent: true),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('This creator shared the recipe inside the video'),
          findsOneWidget,
        );
        expect(find.text('Upload Video'), findsOneWidget);
        expect(find.text('Upload Screenshots'), findsOneWidget);
        expect(find.text('Paste Caption'), findsOneWidget);
      },
    );

    testWidgets(
      'shows Guided Fallback card with localized Indonesian actions on needsMoreContent (ID)',
      (tester) async {
        await tester.pumpWidget(
          buildSheetApp(
            freeSnapshot,
            locale: const Locale('id'),
            needsMoreContent: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Kreator membagikan resep di dalam video'),
          findsOneWidget,
        );
        expect(find.text('Unggah Video'), findsOneWidget);
        expect(find.text('Unggah Screenshot'), findsOneWidget);
        expect(find.text('Tempel Caption'), findsOneWidget);
      },
    );

    testWidgets(
      'single tap on Cancel in RecipeImportSheet clears busy state and returns to idle actions',
      (tester) async {
        final controller = _BusyStopRecipeParserController();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith(
                (ref) => _FakeAuthNotifier(
                  const AppUser(
                    id: 'user_free',
                    email: 'free@slera.app',
                    subscriptionTier: SubscriptionTier.free,
                  ),
                ),
              ),
              recipeParserControllerProvider.overrideWith(() => controller),
              aiCreditSnapshotProvider.overrideWith(
                (ref) => Stream.value(freeSnapshot),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en'), Locale('id')],
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => RecipeImportSheet.show(context),
                    child: const Text('Launch Sheet'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Launch Sheet'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Cancel'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(controller.stopCalls, 1);
        expect(find.text('Cancel'), findsNothing);
        expect(find.text('Paste link'), findsOneWidget);
        expect(find.text('From photo'), findsOneWidget);
      },
    );
  });
}
