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
            // Web top navbar elements (lowercase brand wordmark from brand kit)
            expect(find.text('slera'), findsWidgets);
            expect(find.text(t.login), findsOneWidget);
            expect(find.text(t.browseAsGuest), findsOneWidget);
            // Intrinsic-width Get Started CTA
            final getStartedFinder = find.ancestor(
              of: find.text(t.getStarted).first,
              matching: find.byType(SleraButton),
            );
            expect(getStartedFinder, findsWidgets);
            expect(
              tester.getSize(getStartedFinder.first).width,
              lessThan(340.0),
            );
            // All 3 stage mode tabs are visible
            final stageControl = find.byType(SleraSegmentedControl<int>);
            expect(
              find.descendant(
                of: stageControl,
                matching: find.text(t.landingStageModeCapture),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: stageControl,
                matching: find.text(t.landingStageModePantry),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: stageControl,
                matching: find.text(t.landingStageModeCook),
              ),
              findsOneWidget,
            );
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
      expect(
        find.byKey(const Key('landing_capture_preview_card')),
        findsOneWidget,
      );
      expect(find.text(t.landingParsedResultTitle), findsOneWidget);
      expect(find.text(t.cookCardFooterTagline), findsWidgets);

      // Tap step 1 (Pantry)
      await tester.tap(find.text(t.landingStageModePantry).first);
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
        expect(find.text(t.login), findsOneWidget);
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
        expect(find.byKey(const Key('landing_lang_toggle')), findsOneWidget);
        expect(find.text('ID'), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
      },
    );

    testWidgets('serving multiplier and FAQ disclosure toggle work interactively', (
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

      // Default 1x serving multiplier displays 2 serv cost ($3.80 and 2 serv)
      expect(find.text('\$3.80'), findsOneWidget);
      expect(find.text('2 ${t.perServingShort}'), findsOneWidget);
      await tester.tap(find.text('2×'));
      await tester.pumpAndSettle();
      expect(find.text('\$7.60'), findsOneWidget);
      expect(find.text('4 ${t.perServingShort}'), findsOneWidget);

      // FAQ disclosure expands on tap
      await tester.ensureVisible(find.text(t.landingFaq1Q));
      await tester.tap(find.text(t.landingFaq1Q));
      await tester.pumpAndSettle();
      expect(find.text(t.landingFaq1A), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders editorial ledger, Sparks transparency, trust, ecosystem & closing CTA at 1280x800 and 320x568',
      (tester) async {
        for (final size in const [Size(1280, 800), Size(320, 568)]) {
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

          expect(find.text(t.landingLedgerKicker.toUpperCase()), findsOneWidget);
          expect(find.text(t.landingSparksTitle), findsOneWidget);
          expect(find.text(t.landingTrustTitle), findsOneWidget);
          expect(find.text(t.landingClosingTitle), findsOneWidget);
          expect(find.text(t.landingClosingCta), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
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
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
            ),
          );
          await tester.pumpAndSettle();

          final t = AppLocalizations.of(
            tester.element(find.byType(LandingPage)),
          )!;

          for (final modeLabel in [
            t.landingStageModeCapture,
            t.landingStageModePantry,
            t.landingStageModeCook,
          ]) {
            final target = find.text(modeLabel).first;
            await tester.ensureVisible(target);
            await tester.tap(target);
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
                    ? appDarkTheme.copyWith(
                        extensions: [AppThemeExtension.dark],
                      )
                    : appLightTheme.copyWith(
                        extensions: [AppThemeExtension.light],
                      ),
              ),
            );
            await tester.pumpAndSettle();

            final t = AppLocalizations.of(
              tester.element(find.byType(LandingPage)),
            )!;

            // Exercise stage switch & multiplier transition at each viewport
            final cookTab = find.text(t.landingStageModeCook).first;
            await tester.ensureVisible(cookTab);
            await tester.tap(cookTab);
            await tester.pumpAndSettle();
            final multBtn = find.text('2×').first;
            await tester.ensureVisible(multBtn);
            await tester.tap(multBtn);
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'honors platform reduced-motion settings in AppAnimations.resolve and LandingPage interactions',
      (tester) async {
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
          Builder(
            builder: (context) {
              return MediaQuery(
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
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(resolvedDuration, Duration.zero);

        final t = AppLocalizations.of(
          tester.element(find.byType(LandingPage)),
        )!;
        final pantryTab = find.text(t.landingStageModePantry).first;
        await tester.ensureVisible(pantryTab);
        await tester.tap(pantryTab);
        await tester.pumpAndSettle();
        expect(find.text(t.landingMockCabinetInventory), findsOneWidget);

        await tester.ensureVisible(find.text(t.landingFaq1Q));
        await tester.tap(find.text(t.landingFaq1Q));
        await tester.pumpAndSettle();
        expect(find.text(t.landingFaq1A), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
