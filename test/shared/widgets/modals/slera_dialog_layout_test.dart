import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/shared/widgets/modals/slera_text_input_dialog.dart';

void main() {
  Widget wrapDialogLauncher(
    Future<void> Function(BuildContext context) onLaunch, {
    Size size = const Size(320, 640),
    EdgeInsets viewInsets = EdgeInsets.zero,
  }) {
    return MediaQuery(
      data: MediaQueryData(size: size, viewInsets: viewInsets),
      child: MaterialApp(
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

    testWidgets(
      'showSleraTextInputDialog handles 320x568 mini viewport with keyboard inset without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapDialogLauncher(
            (context) => showSleraTextInputDialog(
              context,
              title: 'Create New Kitchen',
              hintText: 'Enter kitchen name (e.g. Vacation House)',
              cancelLabel: 'Cancel',
              confirmLabel: 'Create New Kitchen',
            ),
            size: const Size(320, 568),
            viewInsets: const EdgeInsets.only(bottom: 240),
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Validation error on mini height with keyboard still does not overflow.
        await tester.tap(find.text('Create New Kitchen').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AdaptiveDialog caps width at 440px on desktop 1440x900',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapDialogLauncher(
            (context) => AdaptiveDialog.showConfirmation(
              context: context,
              title: 'Confirm Wide Layout Action',
              message:
                  'A very long descriptive confirmation message that would stretch wide without maxWidth constraints on desktop screens.',
              cancelText: 'Cancel',
              confirmText: 'Confirm',
            ),
            size: const Size(1440, 900),
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final dialogSurface = find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(Material),
            )
            .first;
        final dialogBox = tester.getSize(dialogSurface);
        expect(dialogBox.width, SleraBreakpoints.dialogMaxWidth);
      },
    );

    testWidgets(
      'SleraDialogActionBar stacks 3+ actions and ultra-narrow 2-action rows cleanly',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    width: 280,
                    child: SleraDialogActionBar(
                      actions: [
                        AdaptiveDialogAction(
                          onPressed: () {},
                          child: const Text('Option One'),
                        ),
                        AdaptiveDialogAction(
                          onPressed: () {},
                          child: const Text('Option Two'),
                        ),
                        AdaptiveDialogAction(
                          isDefault: true,
                          onPressed: () {},
                          child: const Text('Option Three'),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: SleraDialogActionBar(
                      actions: [
                        AdaptiveDialogAction(
                          onPressed: () {},
                          child: const Text('First'),
                        ),
                        AdaptiveDialogAction(
                          isDefault: true,
                          onPressed: () {},
                          child: const Text('Second'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);

        final firstRect = tester.getRect(find.text('First'));
        final secondRect = tester.getRect(find.text('Second'));
        expect(firstRect.bottom, lessThan(secondRect.top));

        final oneRect = tester.getRect(find.text('Option One'));
        final twoRect = tester.getRect(find.text('Option Two'));
        final threeRect = tester.getRect(find.text('Option Three'));
        expect(oneRect.bottom, lessThan(twoRect.top));
        expect(twoRect.bottom, lessThan(threeRect.top));
      },
    );

    testWidgets(
      'AppBottomSheet.show presents a centered 540px floating dialog with close button on desktop >= 840px',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapDialogLauncher(
            (context) => AppBottomSheet.show<void>(
              context: context,
              title: 'Import Recipe',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  25,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Line $i'),
                  ),
                ),
              ),
            ),
            size: const Size(1440, 900),
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.byType(Dialog), findsOneWidget);
        final sheetSize = tester.getSize(find.byType(AppBottomSheet));
        expect(sheetSize.width, lessThanOrEqualTo(SleraBreakpoints.desktopModalMaxWidth));

        // Explicit X close button is shown and dismisses the dialog.
        final closeButton = find.byTooltip('Close');
        expect(closeButton, findsOneWidget);
        await tester.tap(closeButton);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
      },
    );

    testWidgets(
      'AppBottomSheet.show keeps modal bottom sheet below 840px (768x1024)',
      (tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapDialogLauncher(
            (context) => AppBottomSheet.show<void>(
              context: context,
              title: 'Tablet Sheet',
              child: const Text('Tablet body'),
            ),
            size: const Size(768, 1024),
          ),
        );

        await tester.tap(find.text('Launch'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(AppBottomSheet), findsOneWidget);
        expect(
          tester.getSize(find.byType(AppBottomSheet)).width,
          lessThanOrEqualTo(SleraBreakpoints.bottomSheetMaxWidth),
        );
      },
    );
  });
}
