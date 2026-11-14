import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/shared/widgets/feedback/slera_toast.dart';

void main() {
  testWidgets('SleraToast shows top floating toast and dismisses', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                SleraToast.success(context, 'Recipe saved to collection');
              },
              child: const Text('Save Recipe'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Recipe saved to collection'), findsNothing);

    await tester.tap(find.text('Save Recipe'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Recipe saved to collection'), findsOneWidget);

    SleraToast.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Recipe saved to collection'), findsNothing);
  });

  testWidgets('SleraToast supports openable context tap and action pill', (
    tester,
  ) async {
    var actionTapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () {
                    SleraToast.success(
                      context,
                      'Added to Shopping List',
                      actionLabel: 'View',
                      onAction: () => actionTapped++,
                    );
                  },
                  child: const Text('Show Labeled Action Toast'),
                ),
                ElevatedButton(
                  onPressed: () {
                    SleraToast.info(
                      context,
                      'Saved to Pantry',
                      onAction: () => actionTapped++,
                    );
                  },
                  child: const Text('Show Chevron Action Toast'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show Labeled Action Toast'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Added to Shopping List'), findsOneWidget);
    expect(find.text('View'), findsOneWidget);

    await tester.tap(find.text('View'));
    await tester.pump();

    expect(actionTapped, 1);
    expect(find.text('Added to Shopping List'), findsNothing);

    await tester.tap(find.text('Show Chevron Action Toast'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Saved to Pantry'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.iconPair == AppIcons.forward,
      ),
      findsOneWidget,
    );

    // Tapping anywhere on the capsule triggers the openable context action
    await tester.tap(find.text('Saved to Pantry'));
    await tester.pump();

    expect(actionTapped, 2);
    expect(find.text('Saved to Pantry'), findsNothing);
  });

  testWidgets(
    'SleraToast loading, warning, and error variants render cleanly',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => SleraToast.loading(context, 'Saving...'),
                    child: const Text('Loading'),
                  ),
                  ElevatedButton(
                    onPressed: () => SleraToast.warning(context, 'Check input'),
                    child: const Text('Warning'),
                  ),
                  ElevatedButton(
                    onPressed: () => SleraToast.error(context, 'Network error'),
                    child: const Text('Error'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Loading'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Saving...'), findsOneWidget);

      await tester.tap(find.text('Warning'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Check input'), findsOneWidget);

      await tester.tap(find.text('Error'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Network error'), findsOneWidget);

      SleraToast.dismiss();
      await tester.pump();
    },
  );
}
