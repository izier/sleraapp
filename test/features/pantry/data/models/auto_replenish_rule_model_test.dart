import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/data/models/auto_replenish_rule_model.dart';
import 'package:slera/features/pantry/domain/entities/auto_replenish_rule.dart';

void main() {
  group('AutoReplenishRuleModel Tests', () {
    final now = DateTime(2026, 8, 15, 10, 30);
    final model = AutoReplenishRuleModel(
      id: 'rule_123',
      householdId: 'house_abc',
      ingredientId: 'cooking_oil',
      displayName: 'Cooking Oil',
      minThresholdQuantity: 1.0,
      restockQuantity: 2.0,
      quantityUnit: 'l',
      triggerType: AutoReplenishTriggerType.both,
      scheduledWeekday: 7,
      category: 'Pantry',
      storageType: 'Pantry',
      isEnabled: true,
      lastTriggeredAt: now,
      createdAt: now,
      updatedAt: now,
    );

    test('toMap converts rule model to JSON-compatible map', () {
      final map = model.toMap();

      expect(map['householdId'], equals('house_abc'));
      expect(map['ingredientId'], equals('cooking_oil'));
      expect(map['displayName'], equals('Cooking Oil'));
      expect(map['minThresholdQuantity'], equals(1.0));
      expect(map['restockQuantity'], equals(2.0));
      expect(map['quantityUnit'], equals('l'));
      expect(map['triggerType'], equals('both'));
      expect(map['scheduledWeekday'], equals(7));
      expect(map['isEnabled'], isTrue);
      expect(map['lastTriggeredAt'], equals(now.toIso8601String()));
    });

    test('fromMap restores rule model correctly', () {
      final map = model.toMap();
      final restored = AutoReplenishRuleModel.fromMap('rule_123', map);

      expect(restored.id, equals('rule_123'));
      expect(restored.householdId, equals('house_abc'));
      expect(restored.ingredientId, equals('cooking_oil'));
      expect(restored.displayName, equals('Cooking Oil'));
      expect(restored.minThresholdQuantity, equals(1.0));
      expect(restored.restockQuantity, equals(2.0));
      expect(restored.quantityUnit, equals('l'));
      expect(restored.triggerType, equals(AutoReplenishTriggerType.both));
      expect(restored.scheduledWeekday, equals(7));
      expect(restored.isEnabled, isTrue);
      expect(restored.lastTriggeredAt, equals(now));
    });

    test('fromEntity converts domain entity accurately', () {
      final entity = AutoReplenishRule(
        id: 'rule_456',
        householdId: 'house_xyz',
        ingredientId: 'white_rice',
        displayName: 'White Rice',
        minThresholdQuantity: 2.0,
        restockQuantity: 5.0,
        quantityUnit: 'kg',
        createdAt: now,
        updatedAt: now,
      );

      final converted = AutoReplenishRuleModel.fromEntity(entity);
      expect(converted.id, equals('rule_456'));
      expect(converted.ingredientId, equals('white_rice'));
      expect(converted.restockQuantity, equals(5.0));
    });
  });
}
