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

    test('serializes basis, source, confidence and normalizes grades cleanly', () {
      const full = NutritionInfo(
        calories: 480.0,
        protein: 32.0,
        carbohydrates: 44.0,
        fat: 18.0,
        nutriScore: 'B',
        ecoScore: 'unknown',
        novaGroup: 2,
        servingSize: '1 bowl',
        basis: 'per_serving',
        source: 'ai_estimate',
        confidence: 'medium',
      );

      final map = full.toMap();
      expect(map['nutriScore'], 'b');
      expect(map.containsKey('ecoScore'), isFalse);
      expect(map.containsKey('fiber'), isFalse);
      expect(map['basis'], 'per_serving');
      expect(map['source'], 'ai_estimate');
      expect(map['confidence'], 'medium');

      final restored = NutritionInfo.fromMap(map);
      expect(restored.nutriScore, 'b');
      expect(restored.ecoScore, isNull);
      expect(restored.basis, 'per_serving');
      expect(restored.source, 'ai_estimate');
      expect(restored.confidence, 'medium');

      final scaled = restored.scaled(2.0);
      expect(scaled.basis, 'per_serving');
      expect(scaled.source, 'ai_estimate');
      expect(scaled.confidence, 'medium');

      final copied = restored.copyWith(source: 'manual', confidence: 'high');
      expect(copied.source, 'manual');
      expect(copied.confidence, 'high');
      expect(copied, isNot(restored));

      final rejectedCrossSource = NutritionInfo.fromMap(const {
        'calories': 300,
        'source': 'kalre_catalog',
      });
      expect(rejectedCrossSource.source, isNull);
    });

    test('tryFromMap parses valid AI and Schema.org maps and rejects empty maps', () {
      expect(NutritionInfo.tryFromMap(null), isNull);
      expect(NutritionInfo.tryFromMap(const {}), isNull);

      final parsed = NutritionInfo.tryFromMap(
        const {
          'calories': '420 kcal',
          'proteinContent': '28 g',
          'carbohydrateContent': '45 g',
          'fatContent': '12 g',
          'fiberContent': '6 g',
          'sodiumContent': '380 mg',
        },
        fallbackBasis: 'per_serving',
        fallbackSource: 'manual',
        fallbackConfidence: 'high',
      );

      expect(parsed, isNotNull);
      expect(parsed!.calories, 420.0);
      expect(parsed.protein, 28.0);
      expect(parsed.carbohydrates, 45.0);
      expect(parsed.fat, 12.0);
      expect(parsed.fiber, 6.0);
      expect(parsed.sodium, 380.0);
      expect(parsed.basis, 'per_serving');
      expect(parsed.source, 'manual');
      expect(parsed.confidence, 'high');
    });
  });
}
