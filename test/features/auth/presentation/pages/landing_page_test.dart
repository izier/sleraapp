import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/auth/presentation/pages/landing_page.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';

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
  testWidgets('LandingPage renders without layout exception', (tester) async {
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
    expect(tester.takeException(), isNull);
  });

  testWidgets('LandingPage renders on compact size without layout exception', (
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
    expect(find.byType(LandingPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('LandingPage desktop web adaptation', () {
    final configs = [
      (
        locale: const Locale('en'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        label: 'EN-Light',
      ),
      (
        locale: const Locale('en'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        label: 'EN-Dark',
      ),
      (
        locale: const Locale('id'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        label: 'ID-Light',
      ),
      (
        locale: const Locale('id'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        label: 'ID-Dark',
      ),
    ];

    for (final vp in const [
      (size: Size(840, 768), label: '840x768'),
      (size: Size(1024, 768), label: '1024x768'),
      (size: Size(1440, 900), label: '1440x900'),
    ]) {
      for (final cfg in configs) {
        testWidgets(
          'renders desktop navbar, step selector tabs, and intrinsic CTAs at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              _buildLandingHarness(locale: cfg.locale, theme: cfg.theme),
            );
            await tester.pumpAndSettle();

            final t = AppLocalizations.of(
              tester.element(find.byType(LandingPage)),
            )!;

            expect(tester.takeException(), isNull);
            // Web top navbar elements
            expect(find.text(t.appName), findsOneWidget);
            expect(find.text(t.login), findsOneWidget);
            expect(find.text(t.browseAsGuest), findsNWidgets(2));
            // Intrinsic-width Get Started CTA
            final getStartedFinder = find.ancestor(
              of: find.text(t.getStarted),
              matching: find.byType(SleraButton),
            );
            expect(getStartedFinder, findsOneWidget);
            expect(
              tester.getSize(getStartedFinder).width,
              lessThan(340.0),
            );
            // All 4 step selector tabs are visible
            expect(find.text(t.landingStepPantryTitle), findsOneWidget);
            expect(find.text(t.landingStepShoppingTitle), findsOneWidget);
            expect(find.text(t.landingStepCookingTitle), findsOneWidget);
          },
        );
      }
    }

    testWidgets('tapping desktop step selector tab switches preview step', (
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

      final t = AppLocalizations.of(
        tester.element(find.byType(LandingPage)),
      )!;

      // Initially on step 0 (Capture)
      expect(find.text(t.landingMockScraperPreview), findsOneWidget);

      // Tap step 1 (Pantry)
      await tester.tap(find.text(t.landingStepPantryTitle).first);
      await tester.pumpAndSettle();
      expect(find.text(t.landingMockCabinetInventory), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('preserves tablet and phone layouts below 840px', (
      tester,
    ) async {
      for (final size in const [Size(320, 568), Size(768, 1024)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _buildLandingHarness(
            locale: const Locale('en'),
            theme: appLightTheme.copyWith(
              extensions: [AppThemeExtension.light],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final t = AppLocalizations.of(
          tester.element(find.byType(LandingPage)),
        )!;
        expect(find.text(t.login), findsNothing);
        expect(find.text(t.getStarted), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets(
      'renders Indonesian desktop layout at 840x768 with 1.3x textScaler without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(840, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(840, 768),
              textScaler: TextScaler.linear(1.3),
            ),
            child: _buildLandingHarness(
              locale: const Locale('id'),
              theme: appDarkTheme.copyWith(
                extensions: [AppThemeExtension.dark],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(DropdownButton<Locale>), findsOneWidget);
      },
    );
  });
}
