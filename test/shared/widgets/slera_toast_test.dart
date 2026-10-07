import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/widgets/feedback/slera_toast.dart';

void main() {
  testWidgets('SleraToast shows top floating toast and dismisses', (tester) async {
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
}
