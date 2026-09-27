import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/auto_replenish_rule.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/domain/services/auto_replenish_evaluator.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';

void main() {
  final nowSunday = DateTime(2026, 8, 16); // 2026-08-16 is a Sunday (weekday 7)
  final nowWednesday = DateTime(2026, 8, 19); // 2026-08-19 is a Wednesday (weekday 3)

  final eggsRule = AutoReplenishRule(
    id: 'rule_eggs',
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

  final milkRule = AutoReplenishRule(
    id: 'rule_milk',
    householdId: 'h1',
    ingredientId: 'milk',
    displayName: 'Fresh Milk',
    minThresholdQuantity: 0.5,
    restockQuantity: 1.0,
    quantityUnit: 'l',
    triggerType: AutoReplenishTriggerType.weeklySchedule,
    scheduledWeekday: 7, // Sunday
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  final oilRule = AutoReplenishRule(
    id: 'rule_oil',
    householdId: 'h1',
    ingredientId: 'cooking_oil',
    displayName: 'Cooking Oil',
    minThresholdQuantity: 1.0,
    restockQuantity: 2.0,
    quantityUnit: 'l',
    triggerType: AutoReplenishTriggerType.both,
    scheduledWeekday: 7,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  group('AutoReplenishEvaluator Tests', () {
    test('triggers threshold rule when pantry stock is below or equal to minThreshold', () {
      final pantryLines = [
        PantryLine(
          id: 'line_eggs',
          householdId: 'h1',
          displayName: 'Fresh Eggs',
          ingredientId: 'eggs',
          quantityValue: 2.0, // <= 3.0 min threshold
          quantityUnit: 'butir',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.9,
          identityConfidence: 0.9,
          lastEventAt: DateTime(2026, 8, 15),
          lastUpdatedAt: DateTime(2026, 8, 15),
        ),
      ];

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [eggsRule],
        pantryLines: pantryLines,
        currentShoppingItems: const [],
        now: nowWednesday,
      );

      expect(candidates.length, equals(1));
      expect(candidates.first.rule.ingredientId, equals('eggs'));
      expect(candidates.first.restockQuantity, equals(10.0));
      expect(candidates.first.reason, equals(AutoReplenishTriggerReason.lowStockThreshold));
    });

    test('does NOT trigger threshold rule when pantry stock is above minThreshold', () {
      final pantryLines = [
        PantryLine(
          id: 'line_eggs',
          householdId: 'h1',
          displayName: 'Fresh Eggs',
          ingredientId: 'eggs',
          quantityValue: 6.0, // > 3.0 min threshold
          quantityUnit: 'butir',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.9,
          identityConfidence: 0.9,
          lastEventAt: DateTime.now(),
          lastUpdatedAt: DateTime.now(),
        ),
      ];

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [eggsRule],
        pantryLines: pantryLines,
        currentShoppingItems: const [],
        now: nowWednesday,
      );

      expect(candidates.isEmpty, isTrue);
    });

    test('triggers schedule rule on scheduled weekday when not triggered today', () {
      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [milkRule],
        pantryLines: const [],
        currentShoppingItems: const [],
        now: nowSunday,
      );

      expect(candidates.length, equals(1));
      expect(candidates.first.rule.ingredientId, equals('milk'));
      expect(candidates.first.restockQuantity, equals(1.0));
      expect(candidates.first.reason, equals(AutoReplenishTriggerReason.scheduledRestockDay));
    });

    test('does NOT trigger schedule rule on different weekday', () {
      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [milkRule],
        pantryLines: const [],
        currentShoppingItems: const [],
        now: nowWednesday, // Milk is scheduled for Sunday (7)
      );

      expect(candidates.isEmpty, isTrue);
    });

    test('does NOT trigger schedule rule if already triggered today', () {
      final alreadyTriggeredMilk = milkRule.copyWith(
        lastTriggeredAt: DateTime(2026, 8, 16, 8, 30), // Same Sunday
      );

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [alreadyTriggeredMilk],
        pantryLines: const [],
        currentShoppingItems: const [],
        now: nowSunday,
      );

      expect(candidates.isEmpty, isTrue);
    });

    test('deduplication guard suppresses candidates already present and unbought on shopping list', () {
      final existingShopping = [
        const ShoppingListItem(
          id: 'shop_1',
          name: 'fresh eggs',
          quantity: '10 butir',
          category: 'Staple',
          isChecked: false, // Unbought
          pantrySynced: false,
          createdAt: 1000,
          ingredientId: 'eggs',
        ),
      ];

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [eggsRule],
        pantryLines: const [], // 0 in stock
        currentShoppingItems: existingShopping,
        now: nowWednesday,
      );

      expect(candidates.isEmpty, isTrue);
    });

    test('disabled rules are ignored', () {
      final disabledRule = eggsRule.copyWith(isEnabled: false);

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [disabledRule],
        pantryLines: const [],
        currentShoppingItems: const [],
        now: nowWednesday,
      );

      expect(candidates.isEmpty, isTrue);
    });

    test('both triggerType triggers on low stock or on scheduled weekday', () {
      // Wednesday, low stock -> should trigger
      final candidatesWed = AutoReplenishEvaluator.evaluate(
        rules: [oilRule],
        pantryLines: const [], // 0 <= 1.0
        currentShoppingItems: const [],
        now: nowWednesday,
      );
      expect(candidatesWed.length, equals(1));
      expect(candidatesWed.first.rule.ingredientId, equals('cooking_oil'));

      // Sunday, high stock -> should trigger due to scheduled restock day
      final highStockPantry = [
        PantryLine(
          id: 'line_oil',
          householdId: 'h1',
          displayName: 'Cooking Oil',
          ingredientId: 'cooking_oil',
          quantityValue: 5.0, // > 1.0 min threshold
          quantityUnit: 'l',
          unitFamily: UnitFamily.volume,
          quantityConfidence: 0.9,
          identityConfidence: 0.9,
          lastEventAt: DateTime.now(),
          lastUpdatedAt: DateTime.now(),
        ),
      ];
      final candidatesSun = AutoReplenishEvaluator.evaluate(
        rules: [oilRule],
        pantryLines: highStockPantry,
        currentShoppingItems: const [],
        now: nowSunday,
      );
      expect(candidatesSun.length, equals(1));
      expect(candidatesSun.first.reason, equals(AutoReplenishTriggerReason.scheduledRestockDay));
    });

    test('matches pantry stock across bilingual ontology aliases (bawang putih vs garlic)', () {
      final garlicRule = AutoReplenishRule(
        id: 'rule_garlic',
        householdId: 'h1',
        ingredientId: 'bawang_putih',
        displayName: 'Bawang Putih',
        minThresholdQuantity: 2.0,
        restockQuantity: 5.0,
        quantityUnit: 'clove',
        triggerType: AutoReplenishTriggerType.threshold,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      // Pantry has 10 cloves of "garlic" (canonical match)
      final pantryLines = [
        PantryLine(
          id: 'line_garlic',
          householdId: 'h1',
          displayName: 'garlic',
          ingredientId: 'garlic',
          quantityValue: 10.0, // > 2.0 min threshold
          quantityUnit: 'clove',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.95,
          identityConfidence: 0.95,
          lastEventAt: DateTime.now(),
          lastUpdatedAt: DateTime.now(),
        ),
      ];

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [garlicRule],
        pantryLines: pantryLines,
        currentShoppingItems: const [],
        now: nowWednesday,
      );

      // Should NOT trigger because 10 cloves > 2 cloves threshold
      expect(candidates.isEmpty, isTrue);
    });

    test('triggers replenishment when pantry line confidence decays below 0.4', () {
      final chickenRule = AutoReplenishRule(
        id: 'rule_chicken',
        householdId: 'h1',
        ingredientId: 'chicken',
        displayName: 'Ayam',
        minThresholdQuantity: 1.0,
        restockQuantity: 2.0,
        quantityUnit: 'kg',
        triggerType: AutoReplenishTriggerType.threshold,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      // Pantry has chicken, but it was updated 10 days ago with a 3-day shelf life (severely decayed confidence)
      final expiredPantryLines = [
        PantryLine(
          id: 'line_chicken',
          householdId: 'h1',
          displayName: 'ayam potong',
          ingredientId: 'chicken',
          quantityValue: 2.0,
          quantityUnit: 'kg',
          unitFamily: UnitFamily.mass,
          category: 'Protein',
          storageType: 'Fridge',
          shelfLifeDays: 3,
          quantityConfidence: 0.95,
          identityConfidence: 0.95,
          lastEventAt: nowWednesday.subtract(const Duration(days: 10)),
          lastUpdatedAt: nowWednesday.subtract(const Duration(days: 10)),
        ),
      ];

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [chickenRule],
        pantryLines: expiredPantryLines,
        currentShoppingItems: const [],
        now: nowWednesday,
      );

      // Because confidence decayed to 0.2 (< 0.4 threshold), item is treated as depleted, triggering replenishment
      expect(candidates.length, equals(1));
      expect(candidates.first.rule.ingredientId, equals('chicken'));
      expect(candidates.first.currentPantryStock, equals(0.0));
      expect(candidates.first.reason, equals(AutoReplenishTriggerReason.lowStockThreshold));
    });

    test('deduplicates across ontology aliases when shopping item already exists', () {
      final eggRule = AutoReplenishRule(
        id: 'rule_egg',
        householdId: 'h1',
        ingredientId: 'chicken_egg',
        displayName: 'Telur Ayam',
        minThresholdQuantity: 5.0,
        restockQuantity: 10.0,
        quantityUnit: 'butir',
        triggerType: AutoReplenishTriggerType.threshold,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      // Shopping list has "Fresh Eggs" (not checked)
      const shoppingList = [
        ShoppingListItem(
          id: 'shop_1',
          name: 'Fresh Eggs',
          ingredientId: 'chicken_egg',
          quantity: '10 butir',
          category: 'Protein',
          storageType: 'Fridge',
          isChecked: false,
          pantrySynced: false,
          createdAt: 1000,
        ),
      ];

      final candidates = AutoReplenishEvaluator.evaluate(
        rules: [eggRule],
        pantryLines: const [], // 0 in pantry
        currentShoppingItems: shoppingList,
        now: nowWednesday,
      );

      // Deduplication guard recognizes 'chicken_egg' / 'Fresh Eggs' is already queued
      expect(candidates.isEmpty, isTrue);
    });
  });
}
