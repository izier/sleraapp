import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/presentation/widgets/chat_mute_modal.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/l10n/app_localizations.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: Scaffold(body: child),
    );
  }

  group('ChatMuteModal Widget Tests', () {
    testWidgets('renders mute duration options correctly', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          ChatMuteModal(onMute: (_) {}),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Mute Notifications'), findsOneWidget);
      expect(find.text('8 Hours'), findsWidgets);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Mute'), findsOneWidget);
    });

    testWidgets('triggers onMute with default 8 Hours duration', (tester) async {
      Duration? chosenDuration;

      await tester.pumpWidget(
        buildTestableWidget(
          ChatMuteModal(
            onMute: (duration) {
              chosenDuration = duration;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(SleraButton, 'Mute'));
      expect(chosenDuration, const Duration(hours: 8));
    });

    testWidgets('triggers onMute with null when Forever is selected', (tester) async {
      bool called = false;
      Duration? chosenDuration = const Duration(days: 999);

      await tester.pumpWidget(
        buildTestableWidget(
          ChatMuteModal(
            initialStepIndex: 16, // Forever
            onMute: (duration) {
              called = true;
              chosenDuration = duration;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Forever'), findsWidgets);

      // Tap Mute confirm button
      await tester.tap(find.widgetWithText(SleraButton, 'Mute'));
      expect(called, isTrue);
      expect(chosenDuration, isNull);
    });
  });
}
