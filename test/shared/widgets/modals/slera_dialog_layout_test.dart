import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/slera_text_input_dialog.dart';

void main() {
  Widget wrapDialogLauncher(
    Future<void> Function(BuildContext context) onLaunch,
  ) {
    return MediaQuery(
      data: const MediaQueryData(size: Size(320, 640)),
      child: MaterialApp(
        useInheritedMediaQuery: true,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => onLaunch(context),
              child: const Text('Launch'),
            ),
          ),
        ),
      ),
    );
  }

  group('Modal button layout', () {
    testWidgets(
      'showSleraTextInputDialog keeps Cancel and Create New Kitchen side-by-side on compact width',
      (tester) async {
        String? result;

        await tester.pumpWidget(
          wrapDialogLauncher((context) async {
            result = await showSleraTextInputDialog(
              context,
              title: 'Create New Kitchen',
              hintText: 'Enter kitchen name (e.g. Vacation House)',
              cancelLabel: 'Cancel',
              confirmLabel: 'Create New Kitchen',
            );
          }),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        final cancelFinder = find.text('Cancel');
        final confirmFinder = find.text('Create New Kitchen').last;

        expect(cancelFinder, findsOneWidget);
        expect(confirmFinder, findsOneWidget);

        final cancelRect = tester.getRect(cancelFinder);
        final confirmRect = tester.getRect(confirmFinder);

        // Both buttons sit horizontally side-by-side rather than stacked vertically.
        expect(cancelRect.center.dy, closeTo(confirmRect.center.dy, 4.0));
        expect(cancelRect.right, lessThan(confirmRect.left));

        // Empty submission triggers validation and keeps dialog open.
        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();
        expect(result, isNull);
        expect(find.byType(Dialog), findsOneWidget);

        await tester.enterText(find.byType(TextFormField), '  Weekend Villa  ');
        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();
        expect(result, 'Weekend Villa');
      },
    );

    testWidgets(
      'AdaptiveDialog.showConfirmation lays out Cancel and destructive Confirm side-by-side',
      (tester) async {
        bool? confirmed;

        await tester.pumpWidget(
          wrapDialogLauncher((context) async {
            confirmed = await AdaptiveDialog.showConfirmation(
              context: context,
              title: 'Delete Kitchen?',
              message: 'This removes shared access for members.',
              cancelText: 'Cancel',
              confirmText: 'Delete Kitchen',
              isDestructive: true,
            );
          }),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();

        final cancelRect = tester.getRect(find.text('Cancel'));
        final deleteRect = tester.getRect(find.text('Delete Kitchen'));

        expect(cancelRect.center.dy, closeTo(deleteRect.center.dy, 4.0));
        expect(cancelRect.right, lessThan(deleteRect.left));

        await tester.tap(find.text('Delete Kitchen'));
        await tester.pumpAndSettle();
        expect(confirmed, isTrue);
      },
    );
  });
}

