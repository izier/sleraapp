import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';

void main() {
  testWidgets('SleraCard renders static child content', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SleraCard(
            child: Text('Culinary Recipe Card'),
          ),
        ),
      ),
    );

    expect(find.text('Culinary Recipe Card'), findsOneWidget);
    expect(find.byType(SleraCard), findsOneWidget);
  });

  testWidgets('SleraCard handles tap events when interactive', (tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleraCard(
            onTap: () => tapped = true,
            child: const Text('Interactive Card'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Interactive Card'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });
}
