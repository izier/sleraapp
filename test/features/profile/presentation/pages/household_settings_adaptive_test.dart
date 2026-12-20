import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/profile/presentation/pages/household_settings_page.dart';
import 'package:slera/features/profile/presentation/providers/household_provider.dart';
import 'package:slera/l10n/app_localizations.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser user) : super(AsyncData(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('householdSettingsUsesSplitPaneForWidth', () {
    test('keeps phone and medium widths in standalone route mode', () {
      expect(householdSettingsUsesSplitPaneForWidth(320), isFalse);
      expect(householdSettingsUsesSplitPaneForWidth(599), isFalse);
      expect(householdSettingsUsesSplitPaneForWidth(839), isFalse);
    });

    test('uses split-pane embedding on expanded widths and above', () {
      expect(householdSettingsUsesSplitPaneForWidth(840), isTrue);
      expect(householdSettingsUsesSplitPaneForWidth(1200), isTrue);
    });
  });

  testWidgets('HouseholdSettingsPage shows retryable error state on failure', (
    tester,
  ) async {
    const user = AppUser(
      id: 'u1',
      email: 'u1@slera.app',
      username: 'chef_u1',
      displayName: 'Chef U1',
      currentHouseholdId: 'hh_1',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
          householdDocProvider('hh_1').overrideWith(
            (ref) => Stream.error(Exception('network unavailable')),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData.light().copyWith(
            extensions: [AppThemeExtension.light],
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HouseholdSettingsPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
  });
}
