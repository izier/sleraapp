import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/profile/domain/services/kitchen_savings_calculator.dart';

void main() {
  group('KitchenSavingsCalculator', () {
    test('provides regional takeout comparison baselines for all supported currencies', () {
      expect(KitchenSavingsCalculator.takeoutBaselinePerServing('USD'), 18.0);
      expect(KitchenSavingsCalculator.takeoutBaselinePerServing('CAD'), 22.0);
      expect(KitchenSavingsCalculator.takeoutBaselinePerServing('GBP'), 14.0);
      expect(KitchenSavingsCalculator.takeoutBaselinePerServing('EUR'), 15.0);
      expect(KitchenSavingsCalculator.takeoutBaselinePerServing('AUD'), 22.0);
      expect(KitchenSavingsCalculator.takeoutBaselinePerServing('IDR'), 45000.0);
      expect(KitchenSavingsCalculator.takeoutBaselinePerServing('JPY'), isNull);
    });

    test('calculateCookSavings computes max(0, baseline*servings - homeCostTotal)', () {
      expect(
        KitchenSavingsCalculator.calculateCookSavings(
          homeCostTotal: 10.0,
          servings: 2,
          currency: 'USD',
        ),
        equals(26.0), // (18 * 2) - 10 = 26
      );
      expect(
        KitchenSavingsCalculator.calculateCookSavings(
          homeCostTotal: 60.0,
          servings: 2,
          currency: 'USD',
        ),
        equals(0.0), // Clamped at 0
      );
      expect(
        KitchenSavingsCalculator.calculateCookSavings(
          homeCostTotal: 0.0,
          servings: 2,
          currency: 'USD',
        ),
        equals(0.0),
      );
    });

    test('calculateMonthly filters current month, skips undone cooks, and computes savings', () {
      final refMonth = DateTime(2027, 2, 15);
      final history = <Map<String, dynamic>>[
        {
          'completedAt': DateTime(2027, 2, 10),
          'costTotal': 12.0,
          'costCurrency': 'USD',
          'costServings': 2,
        },
        {
          'completedAt': DateTime(2027, 2, 12).millisecondsSinceEpoch,
          'costTotal': 8.0,
          'costCurrency': 'USD',
          'costServings': 1,
        },
        // Undone cook should be excluded
        {
          'completedAt': DateTime(2027, 2, 13),
          'costTotal': 5.0,
          'costCurrency': 'USD',
          'costServings': 2,
          'pantryDeductionUndone': true,
        },
        // Previous month should be excluded
        {
          'completedAt': DateTime(2027, 1, 28),
          'costTotal': 10.0,
          'costCurrency': 'USD',
          'costServings': 2,
        },
      ];

      final result = KitchenSavingsCalculator.calculateMonthly(
        cookingHistory: history,
        rescuedItemsCount: 4,
        currency: 'USD',
        referenceMonth: refMonth,
      );

      expect(result.mealsCooked, equals(2));
      expect(result.itemsRescued, equals(4));
      expect(result.homeCostTotal, equals(20.0));
      expect(result.takeoutComparisonTotal, equals(54.0)); // 36 + 18
      expect(result.estimatedSavings, equals(34.0)); // 24 + 10
      expect(result.currency, equals('USD'));
      expect(result.hasPriceData, isTrue);
      expect(result.hasEstimatedSavings, isTrue);
    });

    test('degrades cleanly when no price data exists in cooking history', () {
      final refMonth = DateTime(2027, 2, 15);
      final history = <Map<String, dynamic>>[
        {
          'completedAt': DateTime(2027, 2, 5).toIso8601String(),
          'costTotal': 0.0,
          'costCurrency': 'USD',
          'costServings': 2,
        },
        {
          'completedAt': DateTime(2027, 2, 9),
        },
      ];

      final result = KitchenSavingsCalculator.calculateMonthly(
        cookingHistory: history,
        rescuedItemsCount: 3,
        currency: 'USD',
        referenceMonth: refMonth,
      );

      expect(result.mealsCooked, equals(2));
      expect(result.itemsRescued, equals(3));
      expect(result.homeCostTotal, equals(0.0));
      expect(result.estimatedSavings, equals(0.0));
      expect(result.hasPriceData, isFalse);
      expect(result.hasEstimatedSavings, isFalse);
    });

    test('excludes incomplete pricing, unsupported currency, and nets negative meal deltas', () {
      final refMonth = DateTime(2027, 2, 15);
      final history = <Map<String, dynamic>>[
        // Incomplete pricing should not inflate savings
        {
          'completedAt': DateTime(2027, 2, 4),
          'costTotal': 2.0,
          'costCurrency': 'USD',
          'costServings': 4,
          'missingPriceCount': 3,
        },
        // Complete meal that saved $10 (baseline $18 - $8 = +$10)
        {
          'completedAt': DateTime(2027, 2, 5),
          'costTotal': 8.0,
          'costCurrency': 'USD',
          'costServings': 1,
          'hasCompletePricing': true,
        },
        // Complete meal that cost MORE than takeout (baseline $18 - $24 = -$6)
        {
          'completedAt': DateTime(2027, 2, 6),
          'costTotal': 24.0,
          'costCurrency': 'USD',
          'costServings': 1,
          'hasCompletePricing': true,
        },
      ];

      final result = KitchenSavingsCalculator.calculateMonthly(
        cookingHistory: history,
        rescuedItemsCount: 0,
        currency: 'USD',
        referenceMonth: refMonth,
      );

      expect(result.mealsCooked, equals(3));
      expect(result.homeCostTotal, equals(32.0));
      expect(result.takeoutComparisonTotal, equals(36.0));
      expect(result.estimatedSavings, equals(4.0)); // +10 - 6 = 4

      expect(
        KitchenSavingsCalculator.calculateCookSavings(
          homeCostTotal: 500.0,
          servings: 2,
          currency: 'JPY',
        ),
        equals(0.0),
      );
    });
  });
}
