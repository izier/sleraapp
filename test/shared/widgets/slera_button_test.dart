import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';

void main() {
  testWidgets('SleraButton renders filled button and handles tap', (tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleraButton(
            label: 'Cook Now',
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Cook Now'), findsOneWidget);

    await tester.tap(find.text('Cook Now'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });

  testWidgets('SleraButton enforces minimum 48dp hit target', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleraButton(
            size: SleraButtonSize.small,
            label: 'Tag',
            onPressed: () {},
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(SleraButton));
    expect(size.height, greaterThanOrEqualTo(48.0));
  });

  testWidgets('SleraButton shows loading state and disables tap', (tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleraButton(
            isLoading: true,
            label: 'Submitting',
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Submitting'), findsNothing);

    await tester.tap(find.byType(SleraButton));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tapped, isFalse);
  });
}
