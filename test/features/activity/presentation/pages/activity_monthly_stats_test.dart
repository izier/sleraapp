import 'package:slera/features/activity/presentation/pages/activity_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ActivityMonthlyStatsData', () {
    test('uses the selected month instead of the current month', () {
      final stats = ActivityMonthlyStatsData.fromHistory(
        month: DateTime(2026, 6),
        fallbackCurrency: 'IDR',
        shopping: [
          {
            'completedAt': DateTime(2026, 5, 20),
            'costTotal': 50000,
            'costCurrency': 'IDR',
          },
          {
            'completedAt': DateTime(2026, 6, 2),
            'costTotal': 125000,
            'costCurrency': 'IDR',
          },
        ],
        cooking: [
          {
            'completedAt': DateTime(2026, 6, 3),
            'costTotal': 80000,
            'costCurrency': 'IDR',
            'costServings': 4,
            'costMissingPriceCount': 1,
          },
          {
            'completedAt': DateTime(2026, 7, 1),
            'costTotal': 240000,
            'costCurrency': 'IDR',
            'costServings': 6,
            'costMissingPriceCount': 4,
          },
        ],
      );

      expect(stats.shoppingSpend, 125000);
      expect(stats.cookingCost, 80000);
      expect(stats.cookingCount, 1);
      expect(stats.averageCostPerServing, 20000);
      expect(stats.missingPriceCount, 1);
      expect(stats.currency, 'IDR');
    });

    test('uses local month boundaries for utc timestamps', () {
      final localJuneStart = DateTime(2026, 6);
      final firstInstantInLocalJune = localJuneStart.toUtc();
      final lastInstantBeforeLocalJune = localJuneStart
          .subtract(const Duration(microseconds: 1))
          .toUtc();

      expect(
        activityDateFallsInMonth(firstInstantInLocalJune, DateTime(2026, 6)),
        isTrue,
      );
      expect(
        activityDateFallsInMonth(lastInstantBeforeLocalJune, DateTime(2026, 6)),
        isFalse,
      );
    });

    test('parses history dates and computes shopping totals safely', () {
      expect(parseActivityHistoryDate(DateTime(2026, 6, 5)), DateTime(2026, 6, 5));
      expect(
        parseActivityHistoryDate('2026-06-05T12:30:00.000Z'),
        DateTime.utc(2026, 6, 5, 12, 30),
      );
      expect(parseActivityHistoryDate(12345), isNull);

      expect(activityShoppingHistoryTotal(const {'costTotal': 42000}), 42000);
      expect(
        activityShoppingHistoryTotal(const {
          'items': [
            {'price': 10000},
            {'price': 15500},
            'invalid',
          ],
        }),
        25500,
      );
    });
  });
}
