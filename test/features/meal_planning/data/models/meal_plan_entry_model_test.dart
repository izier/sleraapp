import 'package:slera/features/meal_planning/data/models/meal_plan_entry_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MealPlanEntryModel', () {
    test('parses rich meal plan fields with safe defaults', () {
      final plannedAt = Timestamp.fromDate(DateTime(2026, 5, 31, 12));
      final plannedFor = Timestamp.fromDate(DateTime(2026, 6, 1, 18));

      final entry = MealPlanEntryModel.fromMap('recipe-1', {
        'recipeId': 'recipe-1',
        'type': 'asap',
        'plannedAt': plannedAt,
        'plannedFor': plannedFor,
        'servings': 4,
        'leftoversPlanned': true,
        'leftoverServings': 2,
        'householdId': 'private_user',
        'assigneeIds': ['user'],
        'budgetTarget': '50000',
        'currency': 'IDR',
        'generatedShoppingGroupId': 'group-1',
        'shoppingGroupStatus': 'generated',
        'createdBy': 'user',
        'updatedAt': plannedAt,
        'source': 'pantry_recommendation',
        'trustSummary': {'reason': 'Uses expiring tomato'},
      });

      expect(entry.recipeId, 'recipe-1');
      expect(entry.type, 'asap');
      expect(entry.plannedFor, DateTime(2026, 6, 1, 18));
      expect(entry.servings, 4);
      expect(entry.leftoversPlanned, isTrue);
      expect(entry.leftoverServings, 2);
      expect(entry.assigneeIds, ['user']);
      expect(entry.budgetTarget, 50000);
      expect(entry.hasShoppingGroup, isTrue);
      expect(entry.trustSummary['reason'], contains('tomato'));
    });

    test('clamps unsafe serving counts from Firestore data', () {
      final entry = MealPlanEntryModel.fromMap('recipe-1', {
        'recipeId': 'recipe-1',
        'type': 'planned',
        'servings': 1000,
        'leftoverServings': -4,
      }, now: DateTime(2026, 5, 31));

      expect(entry.servings, 100);
      expect(entry.leftoverServings, 0);
    });
  });
}
