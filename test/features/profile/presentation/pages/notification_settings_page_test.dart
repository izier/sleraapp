import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/profile/presentation/pages/settings_detail_pages.dart';
import 'package:slera/features/activity/presentation/providers/notification_provider.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

  @override
  Future<void> setNotifyRecommendations(bool enabled) async {
    state = state.copyWith(notifyRecommendations: enabled);
  }

  @override
  Future<void> setNotifyPantryExpiry(bool enabled) async {
    state = state.copyWith(notifyPantryExpiry: enabled);
  }

  @override
  Future<void> setNotifySocial(bool enabled) async {
    state = state.copyWith(notifySocial: enabled);
  }

  @override
  Future<void> setNotifyCookingTimers(bool enabled) async {
    state = state.copyWith(notifyCookingTimers: enabled);
  }
}

void main() {
  testWidgets('renders NotificationSettingsPage switches and toggles them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          unreadNotificationsCountProvider.overrideWithValue(0),
          unreadChatsCountProvider.overrideWithValue(0),
          appSettingsProvider.overrideWith(MockAppSettingsNotifier.new),
        ],
        child: MaterialApp(
          theme: ThemeData.light().copyWith(
            extensions: [AppThemeExtension.light],
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: NotificationSettingsPage()),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));

    // Verify Title and Subheadings
    expect(find.text('Notifications'), findsWidgets);
    expect(find.text('Notification Preferences'), findsOneWidget);

    // Verify switch texts are loaded
    expect(find.text('Recipe Recommendations'), findsOneWidget);
    expect(find.text('Pantry Reminders'), findsOneWidget);
    expect(find.text('Social Updates'), findsOneWidget);
    expect(find.text('Cooking Timers'), findsOneWidget);

    // Find all CupertinoSwitch widgets (there should be 4 switches under preferences)
    final switches = find.byType(CupertinoSwitch);
    expect(switches, findsNWidgets(4));

    // Initially all should be true (switched on)
    for (int i = 0; i < 4; i++) {
      final state = tester.widget<CupertinoSwitch>(switches.at(i));
      expect(state.value, isTrue);
    }

    // Toggle the first switch (Recipe Recommendations)
    await tester.ensureVisible(switches.at(0));
    await tester.tap(switches.at(0));
    await tester.pump(const Duration(milliseconds: 300));

    // Toggle the third switch (Social Updates)
    await tester.ensureVisible(switches.at(2));
    await tester.tap(switches.at(2));
    await tester.pump(const Duration(milliseconds: 300));

    // Verify state values
    final state0 = tester.widget<CupertinoSwitch>(switches.at(0));
    expect(state0.value, isFalse);

    final state1 = tester.widget<CupertinoSwitch>(switches.at(1));
    expect(state1.value, isTrue);

    final state2 = tester.widget<CupertinoSwitch>(switches.at(2));
    expect(state2.value, isFalse);

    final state3 = tester.widget<CupertinoSwitch>(switches.at(3));
    expect(state3.value, isTrue);
  });
}
