import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/meal_plan_entry.dart';

abstract final class MealPlanEntryModel {
  static MealPlanEntry fromMap(
    String recipeId,
    Map<String, dynamic> data, {
    DateTime? now,
  }) {
    return MealPlanEntry(
      recipeId: data['recipeId']?.toString() ?? recipeId,
      type: data['type']?.toString() ?? 'planned',
      plannedAt: _dateTime(data['plannedAt']) ?? now ?? DateTime.now(),
      plannedFor: _dateTime(data['plannedFor']),
      servings: _intInRange(data['servings'], fallback: 1, min: 1, max: 100),
      leftoversPlanned: data['leftoversPlanned'] == true,
      leftoverServings: _intInRange(
        data['leftoverServings'],
        fallback: 0,
        min: 0,
        max: 100,
      ),
      householdId: _nullableString(data['householdId']),
      assigneeIds: _stringList(data['assigneeIds']),
      budgetTarget: _doubleOrNull(data['budgetTarget']),
      currency: data['currency']?.toString() ?? 'IDR',
      generatedShoppingGroupId: _nullableString(
        data['generatedShoppingGroupId'],
      ),
      shoppingGroupStatus:
          data['shoppingGroupStatus']?.toString() ?? 'not_generated',
      createdBy: _nullableString(data['createdBy']),
      updatedAt: _dateTime(data['updatedAt']),
      source: data['source']?.toString() ?? 'manual',
      trustSummary: Map<String, dynamic>.from(data['trustSummary'] ?? {}),
    );
  }

  static Map<String, dynamic> createMap({
    required String recipeId,
    required String type,
    required String createdBy,
    required String householdId,
    int servings = 1,
    DateTime? plannedFor,
    bool leftoversPlanned = false,
    int leftoverServings = 0,
    List<String> assigneeIds = const [],
    double? budgetTarget,
    String currency = 'IDR',
    String? generatedShoppingGroupId,
    String shoppingGroupStatus = 'not_generated',
    String source = 'manual',
    Map<String, dynamic> trustSummary = const {},
  }) {
    return {
      'recipeId': recipeId,
      'type': type,
      'plannedAt': FieldValue.serverTimestamp(),
      'plannedFor': plannedFor == null
          ? null
          : Timestamp.fromDate(plannedFor.toUtc()),
      'servings': servings.clamp(1, 100).toInt(),
      'leftoversPlanned': leftoversPlanned,
      'leftoverServings': leftoverServings.clamp(0, 100).toInt(),
      'householdId': householdId,
      'assigneeIds': assigneeIds,
      'budgetTarget': budgetTarget,
      'currency': currency,
      'generatedShoppingGroupId': generatedShoppingGroupId,
      'shoppingGroupStatus': shoppingGroupStatus,
      'createdBy': createdBy,
      'updatedAt': FieldValue.serverTimestamp(),
      'source': source,
      'trustSummary': trustSummary,
    };
  }

  static DateTime? _dateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static String? _nullableString(dynamic value) {
    final text = value?.toString();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList(growable: false);
  }

  static double? _doubleOrNull(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int _intInRange(
    dynamic value, {
    required int fallback,
    required int min,
    required int max,
  }) {
    final parsed = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');
    if (parsed == null) return fallback;
    return parsed.clamp(min, max).toInt();
  }
}
