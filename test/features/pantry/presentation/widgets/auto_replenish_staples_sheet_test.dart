import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/auto_replenish_rule.dart';
import 'package:slera/features/pantry/presentation/providers/auto_replenish_provider.dart';
import 'package:slera/features/pantry/presentation/widgets/auto_replenish_staples_sheet.dart';

void main() {
  final testRule = AutoReplenishRule(
    id: 'rule_1',
    householdId: 'h1',
    ingredientId: 'eggs',
    displayName: 'Fresh Eggs',
    minThresholdQuantity: 3.0,
    restockQuantity: 10.0,
    quantityUnit: 'butir',
    triggerType: AutoReplenishTriggerType.threshold,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  testWidgets('AutoReplenishStaplesSheet renders presets and active rules', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          autoReplenishRulesProvider.overrideWith((ref) => Stream.value([testRule])),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: AutoReplenishStaplesSheet(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Presets section
    expect(find.text('Quick Staple Presets (1-Tap)'), findsOneWidget);
    expect(find.text('Fresh Eggs ✓'), findsOneWidget);
    expect(find.text('Fresh Milk'), findsOneWidget);

    // Active rules section
    expect(find.text('Active Staple Rules (1)'), findsOneWidget);
    expect(find.text('Fresh Eggs'), findsOneWidget);
    expect(find.text('+10 butir'), findsOneWidget);
    expect(find.text('When stock ≤ 3.0 butir'), findsOneWidget);
  });

  testWidgets('AutoReplenishStaplesSheet toggles custom rule creator form', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          autoReplenishRulesProvider.overrideWith((ref) => Stream.value([testRule])),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: AutoReplenishStaplesSheet(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap Add Custom
    await tester.tap(find.text('Add Custom'));
    await tester.pumpAndSettle();

    // Verify creator form appears
    expect(find.text('Create Auto-Replenish Rule'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Save Rule'), findsOneWidget);
  });
}
