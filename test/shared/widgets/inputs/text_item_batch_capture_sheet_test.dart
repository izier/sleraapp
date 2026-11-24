import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/inputs/text_item_batch_capture_sheet.dart';

void main() {
  group('TextItemBatchCaptureSheet', () {
    testWidgets(
      'parses multi-line and comma-separated items live and submits raw text',
      (tester) async {
        String? submittedText;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      submittedText = await TextItemBatchCaptureSheet.show(
                        context: context,
                        isShopping: false,
                      );
                    },
                    child: const Text('Open Batch'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Batch'));
        await tester.pumpAndSettle();

        final textField = find.byType(TextField);
        expect(textField, findsOneWidget);

        const rawInput = '2 kg rice\n3 eggs, 1 bottle soy sauce';
        await tester.enterText(textField, rawInput);
        await tester.pumpAndSettle();

        expect(find.text('3 items detected'), findsOneWidget);
        expect(find.text('2 kg rice'), findsOneWidget);
        expect(find.text('3 eggs'), findsOneWidget);
        expect(find.text('1 bottle soy sauce'), findsOneWidget);

        await tester.tap(find.byKey(const Key('text-batch-review-submit')));
        await tester.pumpAndSettle();

        expect(submittedText, rawInput);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
