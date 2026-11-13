import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/features/auth/presentation/pages/landing_page.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';

class MockAppSettingsNotifier extends AppSettingsNotifier {
  @override
  AppSettingsState build() {
    return const AppSettingsState(
      themeMode: ThemeMode.light,
      locale: Locale('en'),
      voiceGuideEnabled: true,
      voiceAutoReadNextStep: true,
      voiceConfirmActions: true,
      voiceTimerAnnouncements: true,
      voiceLanguageCode: 'en',
      voiceSpeechRate: 1.0,
      notifyRecommendations: true,
      notifyPantryExpiry: true,
      notifySocial: true,
      notifyCookingTimers: true,
    );
  }
}

void main() {
  testWidgets('LandingPage renders without layout exception', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => MockAppSettingsNotifier()),
        ],
        child: MaterialApp(
          theme: appLightTheme,
          darkTheme: appDarkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LandingPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(LandingPage), findsOneWidget);
  });

  testWidgets('LandingPage renders on compact size without layout exception', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => MockAppSettingsNotifier()),
        ],
        child: MaterialApp(
          theme: appLightTheme,
          darkTheme: appDarkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LandingPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(LandingPage), findsOneWidget);
  });
}
