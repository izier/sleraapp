import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/inputs/unified_item_sheet.dart';
import 'package:slera/shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders localized review chips for voice batch items', (
    tester,
  ) async {
    await _pumpReviewSheet(
      tester,
      items: const [
        UnifiedItemData(name: 'tomato', quantity: 2, unit: 'pcs', status: 1),
        UnifiedItemData(
          name: 'milk',
          quantity: 1,
          unit: 'liter',
          status: 0.5,
          isRemove: true,
        ),
      ],
    );

    expect(find.text('2 items ready for review'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('Voice'), findsNWidgets(2));
  });

  testWidgets('returns edited reviewed items and removed rows stay out', (
    tester,
  ) async {
    List<UnifiedItemData>? result;

    await _pumpReviewSheetLauncher(
      tester,
      items: const [
        UnifiedItemData(name: 'tomato', quantity: 2, unit: 'pcs', status: 1),
        UnifiedItemData(name: 'milk', quantity: 1, unit: 'liter', status: 0.5),
      ],
      onResult: (items) => result = items,
    );

    await tester.tap(find.byKey(const Key('open-review-sheet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-review-remove-0')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('batch-review-name-0')),
      'oat milk',
    );
    await tester.enterText(
      find.byKey(const Key('batch-review-quantity-0')),
      '2.5',
    );
    await tester.enterText(
      find.byKey(const Key('batch-review-unit-0')),
      'carton',
    );
    await tester.tap(find.byKey(const Key('batch-review-confirm')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result, hasLength(1));
    expect(result!.single.name, 'oat milk');
    expect(result!.single.quantity, 2.5);
    expect(result!.single.unit, 'carton');
    expect(result!.single.status, 0.5);
  });
}

Future<void> _pumpReviewSheet(
  WidgetTester tester, {
  required List<UnifiedItemData> items,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: ThemeData.light().copyWith(extensions: [AppThemeExtension.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: VoiceItemBatchReviewSheet(initialItems: items),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pumpReviewSheetLauncher(
  WidgetTester tester, {
  required List<UnifiedItemData> items,
  required ValueChanged<List<UnifiedItemData>?> onResult,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: ThemeData.light().copyWith(extensions: [AppThemeExtension.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          return TextButton(
            key: const Key('open-review-sheet'),
            onPressed: () async {
              final result = await Navigator.of(context)
                  .push<List<UnifiedItemData>>(
                    MaterialPageRoute(
                      builder: (context) {
                        return Scaffold(
                          body: SafeArea(
                            child: SingleChildScrollView(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: VoiceItemBatchReviewSheet(
                                  initialItems: items,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
              onResult(result);
            },
            child: const Text('Open'),
          );
        },
      ),
    ),
  );
}
