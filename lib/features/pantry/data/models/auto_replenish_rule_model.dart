import '../../domain/entities/auto_replenish_rule.dart';

class AutoReplenishRuleModel extends AutoReplenishRule {
  const AutoReplenishRuleModel({
    required super.id,
    required super.householdId,
    required super.ingredientId,
    required super.displayName,
    required super.minThresholdQuantity,
    required super.restockQuantity,
    required super.quantityUnit,
    super.triggerType = AutoReplenishTriggerType.threshold,
    super.scheduledWeekday = 7,
    super.category = 'Staple',
    super.storageType = 'Pantry',
    super.isEnabled = true,
    super.lastTriggeredAt,
    required super.createdAt,
    required super.updatedAt,
  });

  factory AutoReplenishRuleModel.fromMap(String id, Map<String, dynamic> data) {
    DateTime parseDate(dynamic v) {
      if (v is DateTime) return v;
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
      return DateTime.now();
    }

    DateTime? parseNullableDate(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      if (v is String) return DateTime.tryParse(v);
      if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
      return null;
    }

    return AutoReplenishRuleModel(
      id: id,
      householdId: data['householdId']?.toString() ?? '',
      ingredientId: data['ingredientId']?.toString() ?? '',
      displayName: data['displayName']?.toString() ?? '',
      minThresholdQuantity: (data['minThresholdQuantity'] as num?)?.toDouble() ?? 1.0,
      restockQuantity: (data['restockQuantity'] as num?)?.toDouble() ?? 1.0,
      quantityUnit: data['quantityUnit']?.toString() ?? 'pcs',
      triggerType: AutoReplenishTriggerType.fromWire(data['triggerType']?.toString()),
      scheduledWeekday: (data['scheduledWeekday'] as num?)?.toInt() ?? 7,
      category: data['category']?.toString() ?? 'Staple',
      storageType: data['storageType']?.toString() ?? 'Pantry',
      isEnabled: data['isEnabled'] != false,
      lastTriggeredAt: parseNullableDate(data['lastTriggeredAt']),
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
    );
  }

  factory AutoReplenishRuleModel.fromEntity(AutoReplenishRule rule) {
    return AutoReplenishRuleModel(
      id: rule.id,
      householdId: rule.householdId,
      ingredientId: rule.ingredientId,
      displayName: rule.displayName,
      minThresholdQuantity: rule.minThresholdQuantity,
      restockQuantity: rule.restockQuantity,
      quantityUnit: rule.quantityUnit,
      triggerType: rule.triggerType,
      scheduledWeekday: rule.scheduledWeekday,
      category: rule.category,
      storageType: rule.storageType,
      isEnabled: rule.isEnabled,
      lastTriggeredAt: rule.lastTriggeredAt,
      createdAt: rule.createdAt,
      updatedAt: rule.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'householdId': householdId,
      'ingredientId': ingredientId,
      'displayName': displayName,
      'minThresholdQuantity': minThresholdQuantity,
      'restockQuantity': restockQuantity,
      'quantityUnit': quantityUnit,
      'triggerType': triggerType.id,
      'scheduledWeekday': scheduledWeekday,
      'category': category,
      'storageType': storageType,
      'isEnabled': isEnabled,
      'lastTriggeredAt': lastTriggeredAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
