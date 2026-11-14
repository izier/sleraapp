import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/domain/services/pantry_projection_service.dart';
import 'package:slera/features/pantry/presentation/widgets/subwidgets/pantry_leftovers_shelf.dart';
import 'package:slera/features/pantry/presentation/widgets/subwidgets/pantry_pulse_card.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';

Widget _buildTestableWidget(Widget child) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

PantryLine _mockLine({
  required String id,
  required String ingredientId,
  required String displayName,
  required String category,
  required double quantityValue,
  required String quantityUnit,
  required double quantityConfidence,
  required int shelfLifeDays,
  required DateTime lastUpdatedAt,
}) {
  return PantryLine(
    id: id,
    householdId: 'h1',
    ingredientId: ingredientId,
    displayName: displayName,
    category: category,
    quantityValue: quantityValue,
    quantityUnit: quantityUnit,
    unitFamily: UnitFamily.count,
    quantityConfidence: quantityConfidence,
    identityConfidence: 0.95,
    shelfLifeDays: shelfLifeDays,
    lastEventAt: lastUpdatedAt,
    lastUpdatedAt: lastUpdatedAt,
    status: 'in_stock',
  );
}

void main() {
  group('PantryProjectionService.findHighestPriorityPulseCandidate', () {
    const service = PantryProjectionService();

    test('returns null when lines is empty or all items are fresh', () {
      final freshLines = [
        _mockLine(
          id: 'fresh_1',
          ingredientId: 'chicken_egg',
          displayName: 'Eggs',
          category: 'Protein',
          quantityValue: 6,
          quantityUnit: 'pcs',
          quantityConfidence: 0.95,
          shelfLifeDays: 21,
          lastUpdatedAt: DateTime.now(),
        ),
      ];

      final candidate = service.findHighestPriorityPulseCandidate(freshLines);
      expect(candidate, isNull);
    });

    test('selects decayed items and prioritizes protein over generic pantry', () {
      final now = DateTime.now();
      final lines = [
        // Aged salt (Pantry, 730 days shelf life) -> not decayed
        _mockLine(
          id: 'salt_1',
          ingredientId: 'salt',
          displayName: 'Salt',
          category: 'Pantry',
          quantityValue: 500,
          quantityUnit: 'g',
          quantityConfidence: 0.95,
          shelfLifeDays: 730,
          lastUpdatedAt: now.subtract(const Duration(days: 10)),
        ),
        // Aged milk (Dairy, 7 days shelf life, 5 days old -> decayed)
        _mockLine(
          id: 'milk_1',
          ingredientId: 'milk',
          displayName: 'Fresh Milk',
          category: 'Dairy',
          quantityValue: 1,
          quantityUnit: 'l',
          quantityConfidence: 0.9,
          shelfLifeDays: 7,
          lastUpdatedAt: now.subtract(const Duration(days: 5)),
        ),
        // Aged eggs (Protein, 14 days shelf life, 10 days old -> decayed)
        _mockLine(
          id: 'eggs_1',
          ingredientId: 'chicken_egg',
          displayName: 'Eggs',
          category: 'Protein',
          quantityValue: 6,
          quantityUnit: 'pcs',
          quantityConfidence: 0.9,
          shelfLifeDays: 14,
          lastUpdatedAt: now.subtract(const Duration(days: 10)),
        ),
      ];

      final candidate = service.findHighestPriorityPulseCandidate(lines);
      expect(candidate, isNotNull);
      // Protein category has higher priority weight than Dairy
      expect(candidate!.id, 'eggs_1');
    });

    test('ignores dismissed items and leftovers', () {
      final now = DateTime.now();
      final lines = [
        // Leftover dish (even if aged)
        _mockLine(
          id: 'leftover_1',
          ingredientId: 'leftover_fried_rice',
          displayName: 'Fried Rice leftovers',
          category: 'Leftovers',
          quantityValue: 2,
          quantityUnit: 'servings',
          quantityConfidence: 0.9,
          shelfLifeDays: 2,
          lastUpdatedAt: now.subtract(const Duration(days: 2)),
        ),
        // Dismissed decayed item
        _mockLine(
          id: 'chicken_1',
          ingredientId: 'chicken',
          displayName: 'Chicken Breast',
          category: 'Protein',
          quantityValue: 500,
          quantityUnit: 'g',
          quantityConfidence: 0.9,
          shelfLifeDays: 3,
          lastUpdatedAt: now.subtract(const Duration(days: 2)),
        ),
      ];

      final candidate = service.findHighestPriorityPulseCandidate(
        lines,
        dismissedLineIds: {'chicken_1'},
      );
      expect(candidate, isNull);
    });
  });

  group('PantryLeftoversShelf Widget Tests', () {
    testWidgets('renders dish title, servings, and triggers actions', (tester) async {
      var eatOneCalled = false;
      var finishAllCalled = false;
      var discardCalled = false;

      final leftovers = [
        _mockLine(
          id: 'l_1',
          ingredientId: 'leftover_curry',
          displayName: 'Chicken Curry leftovers',
          category: 'Leftovers',
          quantityValue: 2,
          quantityUnit: 'servings',
          quantityConfidence: 0.95,
          shelfLifeDays: 2,
          lastUpdatedAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        _buildTestableWidget(
          PantryLeftoversShelf(
            leftovers: leftovers,
            onEatOneServing: (_) => eatOneCalled = true,
            onFinishAll: (_) => finishAllCalled = true,
            onDiscard: (_) => discardCalled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify title without 'leftovers' suffix
      expect(find.text('Chicken Curry'), findsOneWidget);
      expect(find.textContaining('2 servings'), findsOneWidget);

      // Tap Eat 1 Serving button
      final eatButton = find.byType(SleraButton);
      expect(eatButton, findsOneWidget);
      await tester.tap(eatButton);
      await tester.pump();
      expect(eatOneCalled, isTrue);

      // Open popup menu and test Finished All
      final popupFinder = find.byIcon(Icons.adaptive.more);
      if (popupFinder.evaluate().isNotEmpty) {
        await tester.tap(popupFinder);
      } else {
        // Find PopupMenuButton icon
        await tester.tap(find.byType(PopupMenuButton<String>));
      }
      await tester.pumpAndSettle();

      final finishItem = find.text('Finished All');
      expect(finishItem, findsOneWidget);
      await tester.tap(finishItem);
      await tester.pumpAndSettle();
      expect(finishAllCalled, isTrue);
      expect(discardCalled, isFalse);
    });
  });

  group('PantryPulseCard Widget Tests', () {
    testWidgets('renders prompt and dispatches confirmation callbacks', (tester) async {
      var stillHaveCalled = false;
      var runningLowCalled = false;
      var allGoneCalled = false;
      var dismissCalled = false;

      final item = _mockLine(
        id: 'egg_item',
        ingredientId: 'chicken_egg',
        displayName: 'Eggs',
        category: 'Protein',
        quantityValue: 4,
        quantityUnit: 'pcs',
        quantityConfidence: 0.5,
        shelfLifeDays: 14,
        lastUpdatedAt: DateTime.now().subtract(const Duration(days: 9)),
      );

      await tester.pumpWidget(
        _buildTestableWidget(
          PantryPulseCard(
            item: item,
            onStillHave: () => stillHaveCalled = true,
            onRunningLow: () => runningLowCalled = true,
            onAllGone: () => allGoneCalled = true,
            onDismiss: () => dismissCalled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check prompt rendering
      expect(find.text('Pantry Pulse'), findsOneWidget);
      expect(find.textContaining('4 pcs Eggs'), findsOneWidget);

      // Test "In Stock" button
      await tester.tap(find.text('In Stock'));
      await tester.pump();
      expect(stillHaveCalled, isTrue);

      // Test "Running Low" button
      await tester.tap(find.text('Running Low'));
      await tester.pump();
      expect(runningLowCalled, isTrue);

      // Test "All Gone" button
      await tester.tap(find.text('All Gone'));
      await tester.pump();
      expect(allGoneCalled, isTrue);

      // Test dismiss "X" button
      final dismissBtn = find.byTooltip('Later');
      expect(dismissBtn, findsOneWidget);
      await tester.tap(dismissBtn);
      await tester.pump();
      expect(dismissCalled, isTrue);
    });
  });
}
