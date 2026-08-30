import 'package:equatable/equatable.dart';

enum AutoReplenishTriggerType {
  threshold,
  weeklySchedule,
  both;

  String get id => name;

  static AutoReplenishTriggerType fromWire(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final t in AutoReplenishTriggerType.values) {
      if (t.name.toLowerCase() == normalized) return t;
    }
    return AutoReplenishTriggerType.threshold;
  }
}

class AutoReplenishRule extends Equatable {
  const AutoReplenishRule({
    required this.id,
    required this.householdId,
    required this.ingredientId,
    required this.displayName,
    required this.minThresholdQuantity,
    required this.restockQuantity,
    required this.quantityUnit,
    this.triggerType = AutoReplenishTriggerType.threshold,
    this.scheduledWeekday = 7, // 1 = Monday, 7 = Sunday
    this.category = 'Staple',
    this.storageType = 'Pantry',
    this.isEnabled = true,
    this.lastTriggeredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String householdId;
  final String ingredientId;
  final String displayName;
  final double minThresholdQuantity;
  final double restockQuantity;
  final String quantityUnit;
  final AutoReplenishTriggerType triggerType;
  final int scheduledWeekday;
  final String category;
  final String storageType;
  final bool isEnabled;
  final DateTime? lastTriggeredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  AutoReplenishRule copyWith({
    String? id,
    String? householdId,
    String? ingredientId,
    String? displayName,
    double? minThresholdQuantity,
    double? restockQuantity,
    String? quantityUnit,
    AutoReplenishTriggerType? triggerType,
    int? scheduledWeekday,
    String? category,
    String? storageType,
    bool? isEnabled,
    DateTime? lastTriggeredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AutoReplenishRule(
      id: id ?? this.id,
      householdId: householdId ?? this.householdId,
      ingredientId: ingredientId ?? this.ingredientId,
      displayName: displayName ?? this.displayName,
      minThresholdQuantity: minThresholdQuantity ?? this.minThresholdQuantity,
      restockQuantity: restockQuantity ?? this.restockQuantity,
      quantityUnit: quantityUnit ?? this.quantityUnit,
      triggerType: triggerType ?? this.triggerType,
      scheduledWeekday: scheduledWeekday ?? this.scheduledWeekday,
      category: category ?? this.category,
      storageType: storageType ?? this.storageType,
      isEnabled: isEnabled ?? this.isEnabled,
      lastTriggeredAt: lastTriggeredAt ?? this.lastTriggeredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        householdId,
        ingredientId,
        displayName,
        minThresholdQuantity,
        restockQuantity,
        quantityUnit,
        triggerType,
        scheduledWeekday,
        category,
        storageType,
        isEnabled,
        lastTriggeredAt,
        createdAt,
        updatedAt,
      ];
}
