import 'package:slera/features/profile/presentation/pages/settings_detail_pages.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('settingsBlockedUsersSubtitle includes real count context', (
    tester,
  ) async {
    late AppLocalizations t;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            t = AppLocalizations.of(context)!;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(
      settingsBlockedUsersSubtitle(t, 3),
      '3 blocked - Blocked accounts are hidden from community surfaces.',
    );
  });
}
