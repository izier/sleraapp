import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/domain/entities/nutrition_info.dart';

void main() {
  group('NutritionInfo Entity', () {
    const testNutrition = NutritionInfo(
      calories: 400.0,
      protein: 30.0,
      carbohydrates: 40.0,
      fat: 10.0,
      saturatedFat: 2.5,
      fiber: 6.0,
      sugar: 5.0,
      sodium: 120.0,
      nutriScore: 'a',
      novaGroup: 1,
      ecoScore: 'b',
      servingSize: '1 bowl (300g)',
    );

    test('scales correctly with multiplier', () {
      final scaled = testNutrition.scaled(2.0);
      expect(scaled.calories, 800.0);
      expect(scaled.protein, 60.0);
      expect(scaled.carbohydrates, 80.0);
      expect(scaled.fat, 20.0);
      expect(scaled.saturatedFat, 5.0);
      expect(scaled.fiber, 12.0);
      expect(scaled.sugar, 10.0);
      expect(scaled.sodium, 240.0);
      expect(scaled.nutriScore, 'a');
      expect(scaled.novaGroup, 1);
    });

    test('ignores scale <= 0', () {
      final scaled = testNutrition.scaled(0.0);
      expect(scaled.calories, 400.0);
    });

    test('calculates macro percentages correctly', () {
      // protein: 30g * 4 = 120 kcal
      // carbs: 40g * 4 = 160 kcal
      // fat: 10g * 9 = 90 kcal
      // total = 370 kcal
      final macros = testNutrition.macroPercentages;
      expect(macros['protein']!, closeTo(120 / 370, 0.01));
      expect(macros['carbs']!, closeTo(160 / 370, 0.01));
      expect(macros['fat']!, closeTo(90 / 370, 0.01));
    });

    test('evaluates health tags correctly', () {
      final tags = testNutrition.healthTags;
      expect(tags.contains('highProtein'), isTrue); // protein >= 20
      expect(tags.contains('highFiber'), isTrue); // fiber >= 5
      expect(tags.contains('lowSodium'), isTrue); // sodium <= 140
    });

    test('serializes to and from Map correctly', () {
      final map = testNutrition.toMap();
      final restored = NutritionInfo.fromMap(map);

      expect(restored.calories, testNutrition.calories);
      expect(restored.protein, testNutrition.protein);
      expect(restored.carbohydrates, testNutrition.carbohydrates);
      expect(restored.fat, testNutrition.fat);
      expect(restored.saturatedFat, testNutrition.saturatedFat);
      expect(restored.fiber, testNutrition.fiber);
      expect(restored.sugar, testNutrition.sugar);
      expect(restored.sodium, testNutrition.sodium);
      expect(restored.nutriScore, testNutrition.nutriScore);
      expect(restored.novaGroup, testNutrition.novaGroup);
      expect(restored.ecoScore, testNutrition.ecoScore);
      expect(restored.servingSize, testNutrition.servingSize);
    });
  });
}
