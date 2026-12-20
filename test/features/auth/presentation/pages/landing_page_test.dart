import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_animations.dart';
import 'package:slera/features/auth/presentation/pages/landing_page.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/widgets/ds/slera_ds.dart';

class MockAppSettingsNotifier extends AppSettingsNotifier {
  MockAppSettingsNotifier([this._locale = const Locale('en')]);

  final Locale _locale;

  @override
  AppSettingsState build() {
    return AppSettingsState(
      themeMode: ThemeMode.light,
      locale: _locale,
      voiceGuideEnabled: true,
      voiceAutoReadNextStep: true,
      voiceConfirmActions: true,
      voiceTimerAnnouncements: true,
      voiceLanguageCode: _locale.languageCode,
      voiceSpeechRate: 1.0,
      notifyRecommendations: true,
      notifyPantryExpiry: true,
      notifySocial: true,
      notifyCookingTimers: true,
    );
  }
}

Widget _buildLandingHarness({
  required Locale locale,
  required ThemeData theme,
}) {
  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(() => MockAppSettingsNotifier(locale)),
    ],
    child: MaterialApp(
      theme: theme,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const LandingPage(),
    ),
  );
}

void main() {
  testWidgets('LandingPage renders non-scrolling walkthrough without exception', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _buildLandingHarness(
        locale: const Locale('en'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LandingPage), findsOneWidget);
    expect(find.byType(SleraLiquidAppBar), findsOneWidget);
    expect(find.byKey(const Key('landing_capture_preview_card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LandingPage mobile renders single Get Started and Browse as Guest without truncation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _buildLandingHarness(
        locale: const Locale('en'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
      ),
    );
    await tester.pumpAndSettle();

    final t = AppLocalizations.of(tester.element(find.byType(LandingPage)))!;
    expect(find.text(t.getStarted), findsOneWidget);
    expect(find.text(t.browseAsGuest), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'switches Capture -> Pantry -> Shopping -> Cooking interactively on desktop',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildLandingHarness(
          locale: const Locale('en'),
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        ),
      );
      await tester.pumpAndSettle();

      final t = AppLocalizations.of(tester.element(find.byType(LandingPage)))!;

      // Step 1: Capture scaling
      expect(find.text('\$4.50'), findsOneWidget);
      await tester.tap(find.text('2×'));
      await tester.pumpAndSettle();
      expect(find.text('\$9.00'), findsOneWidget);

      // Step 2: Pantry toggle
      await tester.tap(find.text(t.landingStepPantryTitle));
      await tester.pumpAndSettle();
      expect(find.text(t.landingMockCabinetInventory), findsOneWidget);
      expect(find.text('2/3 ready'), findsOneWidget);
      await tester.tap(find.text(t.landingPantryEgg));
      await tester.pumpAndSettle();
      expect(find.text('3/3 ready'), findsOneWidget);

      // Step 3: Shopping checklist
      await tester.tap(find.text(t.landingStepShoppingTitle));
      await tester.pumpAndSettle();
      expect(find.text(t.landingShopEgg), findsOneWidget);
      await tester.tap(find.text(t.landingShopEgg));
      await tester.pumpAndSettle();
      expect(find.textContaining('1/2'), findsOneWidget);

      // Step 4: Cooking navigation
      await tester.tap(find.text(t.landingStepCookingTitle));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 4'), findsOneWidget);
      await tester.tap(find.text(t.landingCookNextCommand));
      await tester.pumpAndSettle();
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'keeps Slera landing strictly cooking-focused with zero calorie, macro, or Kalre content',
    (tester) async {
      for (final locale in const [Locale('en'), Locale('id')]) {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _buildLandingHarness(
            locale: locale,
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
          ),
        );
        await tester.pumpAndSettle();

        final t = AppLocalizations.of(tester.element(find.byType(LandingPage)))!;
        for (final stepTitle in [
          t.landingStepCaptureTitle,
          t.landingStepPantryTitle,
          t.landingStepShoppingTitle,
          t.landingStepCookingTitle,
        ]) {
          await tester.tap(find.text(stepTitle));
          await tester.pumpAndSettle();

          expect(find.textContaining('kcal'), findsNothing);
          expect(find.textContaining('kkal'), findsNothing);
          expect(find.textContaining('Kalre'), findsNothing);
          expect(find.textContaining('Macros'), findsNothing);
          expect(find.textContaining('Calories'), findsNothing);
          expect(find.textContaining('Kalori'), findsNothing);
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'adapts cleanly across 5 target viewports (320px to 1600px) in Light and Dark themes',
    (tester) async {
      const viewports = [
        Size(320, 568),
        Size(390, 844),
        Size(768, 1024),
        Size(1280, 800),
        Size(1600, 900),
      ];

      for (final size in viewports) {
        for (final isDark in const [false, true]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            _buildLandingHarness(
              locale: const Locale('en'),
              theme: isDark
                  ? appDarkTheme.copyWith(extensions: [AppThemeExtension.dark])
                  : appLightTheme.copyWith(
                      extensions: [AppThemeExtension.light],
                    ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('honors platform reduced-motion settings cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(() {
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    late Duration resolvedDuration;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        ),
        child: Builder(
          builder: (innerContext) {
            resolvedDuration = AppAnimations.resolve(
              innerContext,
              AppAnimations.fast,
            );
            return _buildLandingHarness(
              locale: const Locale('en'),
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(resolvedDuration, Duration.zero);
    final t = AppLocalizations.of(tester.element(find.byType(LandingPage)))!;
    await tester.tap(find.text(t.landingStageModePantry).first);
    await tester.pumpAndSettle();
    expect(find.text(t.landingMockCabinetInventory), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
