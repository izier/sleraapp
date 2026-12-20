import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/chat/presentation/widgets/chat_delete_modal.dart';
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

  group('ChatDeleteModal Widget Tests', () {
    testWidgets('renders modal with custom title, message, and action buttons', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => ChatDeleteModal.show(
                context,
                title: 'Delete Chat',
                message: 'Are you sure you want to delete this conversation?',
                onDeleteForEveryone: () {},
                onDeleteForMe: () {},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Chat'), findsOneWidget);
      expect(find.text('Are you sure you want to delete this conversation?'), findsOneWidget);
      expect(find.text('Delete for Everyone'), findsOneWidget);
      expect(find.text('Delete for Me'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('triggers onDeleteForEveryone callback when tapped', (tester) async {
      bool everyoneTapped = false;

      await tester.pumpWidget(
        buildTestableWidget(
          ChatDeleteModal(
            title: 'Delete Chat',
            onDeleteForEveryone: () {
              everyoneTapped = true;
            },
            onDeleteForMe: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete for Everyone'));
      expect(everyoneTapped, isTrue);
    });

    testWidgets('triggers onDeleteForMe callback when tapped', (tester) async {
      bool meTapped = false;

      await tester.pumpWidget(
        buildTestableWidget(
          ChatDeleteModal(
            title: 'Delete Chat',
            onDeleteForEveryone: () {},
            onDeleteForMe: () {
              meTapped = true;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete for Me'));
      expect(meTapped, isTrue);
    });

    testWidgets('hides Delete for Everyone when showDeleteForEveryone is false', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          ChatDeleteModal(
            title: 'Delete Message',
            showDeleteForEveryone: false,
            onDeleteForEveryone: () {},
            onDeleteForMe: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Delete for Everyone'), findsNothing);
      expect(find.text('Delete for Me'), findsOneWidget);
    });
  });
}
