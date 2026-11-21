import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/config/cloud_functions_config.dart';
import 'package:slera/app/config/env_config.dart';
import 'package:slera/app/config/feature_flags.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_snapshot_provider.dart';
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/badges/slera_badge.dart';

class _FakeRecipeParserController extends RecipeParserController {
  @override
  Future<RecipeImportJob?> build() async => null;
}

void main() {
  Widget buildSheetApp(AiCreditSnapshot snapshot, {Locale locale = const Locale('en')}) {
    return ProviderScope(
      overrides: [
        recipeParserControllerProvider.overrideWith(_FakeRecipeParserController.new),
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
      monthlyGranted: 10,
      monthlyUsed: 2,
      dailyGuardrail: 3,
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
      expect(find.text('8 of 10 monthly credits left'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Photo'), findsOneWidget);
    });

    testWidgets('shows localized remaining AI credits SleraBadge in Indonesian', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSheetApp(freeSnapshot, locale: const Locale('id')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SleraBadge), findsOneWidget);
      expect(find.text('8 dari 10 kredit bulanan tersisa'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Foto'), findsOneWidget);
    });

    test('gates Horizon-2+ non-core entry points and aligns EnvConfig base URL', () {
      expect(FeatureFlags.enableMessagingReceiptForwarder, isFalse);
      expect(FeatureFlags.enableChatCalls, isFalse);
      expect(FeatureFlags.enableB2BCatering, isFalse);
      expect(FeatureFlags.enableEphemeralChatMedia, isFalse);
      expect(EnvConfig.dev().apiBaseUrl, CloudFunctionsConfig.baseUrl);
      expect(EnvConfig.prod().apiBaseUrl, CloudFunctionsConfig.baseUrl);
    });
  });
}
