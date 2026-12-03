import 'dart:math' as math;

class MonthlyKitchenSavings {
  const MonthlyKitchenSavings({
    required this.mealsCooked,
    required this.itemsRescued,
    required this.homeCostTotal,
    required this.takeoutComparisonTotal,
    required this.estimatedSavings,
    required this.currency,
  });

  final int mealsCooked;
  final int itemsRescued;
  final double homeCostTotal;
  final double takeoutComparisonTotal;
  final double estimatedSavings;
  final String currency;

  /// True only when at least one priced cook contributes real cost data.
  bool get hasPriceData => homeCostTotal > 0;

  /// True only when real price data exists and home cooking cost less than
  /// the regional takeout comparison baseline.
  bool get hasEstimatedSavings => hasPriceData && estimatedSavings > 0;
}

/// Computes monthly home-cooking counts, pantry rescues, and estimated
/// delivery/takeout savings anchored to Slera's `resolveRecipeCostScope`
/// currencies.
class KitchenSavingsCalculator {
  const KitchenSavingsCalculator._();

  static const Map<String, double> takeoutBaselineByCurrency = {
    'USD': 18.0,
    'CAD': 22.0,
    'GBP': 14.0,
    'EUR': 15.0,
    'AUD': 22.0,
    'IDR': 45000.0,
  };

  static double? takeoutBaselinePerServing(String currency) {
    final normalized = currency.trim().toUpperCase();
    return takeoutBaselineByCurrency[normalized];
  }

  /// Estimates savings for a single cooked meal:
  /// `max(0, (baselinePerServing * servings) - homeCostTotal)`.
  /// Returns `0` when [homeCostTotal] is zero/missing or currency is unsupported.
  static double calculateCookSavings({
    required double homeCostTotal,
    required int servings,
    required String currency,
  }) {
    if (homeCostTotal <= 0) return 0.0;
    final baseline = takeoutBaselinePerServing(currency);
    if (baseline == null) return 0.0;
    final safeServings = servings <= 0 ? 1 : servings;
    final baselineTotal = baseline * safeServings;
    return math.max(0.0, baselineTotal - homeCostTotal);
  }

  static DateTime? parseCompletedAt(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    if (value is String) {
      final iso = DateTime.tryParse(value);
      if (iso != null) return iso;
      final millis = int.tryParse(value);
      if (millis != null) {
        return DateTime.fromMillisecondsSinceEpoch(millis);
      }
      return null;
    }
    try {
      final dynamic dynamicValue = value;
      final converted = dynamicValue.toDate();
      if (converted is DateTime) return converted;
    } catch (_) {}
    return null;
  }

  static MonthlyKitchenSavings calculateMonthly({
    required List<Map<String, dynamic>> cookingHistory,
    required int rescuedItemsCount,
    required String currency,
    DateTime? referenceMonth,
  }) {
    final targetMonth = referenceMonth ?? DateTime.now();
    final defaultCurrency = currency.trim().toUpperCase();

    var mealsCooked = 0;
    var homeCostTotal = 0.0;
    var takeoutComparisonTotal = 0.0;
    String? pricedCurrency;

    for (final entry in cookingHistory) {
      if (entry['pantryDeductionUndone'] == true) continue;

      final completedAt = parseCompletedAt(entry['completedAt']);
      if (completedAt == null) continue;
      if (completedAt.year != targetMonth.year ||
          completedAt.month != targetMonth.month) {
        continue;
      }

      mealsCooked++;

      if (entry['hasCompletePricing'] == false) continue;
      final missingPriceCount = (entry['missingPriceCount'] as num?)?.toInt() ?? 0;
      if (missingPriceCount > 0) continue;

      final entryCost = (entry['costTotal'] as num?)?.toDouble() ?? 0.0;
      if (entryCost <= 0) continue;

      final rawCurrency = entry['costCurrency']?.toString().trim().toUpperCase();
      final entryCurrency = (rawCurrency != null && rawCurrency.isNotEmpty)
          ? rawCurrency
          : defaultCurrency;
      final baselinePerServing = takeoutBaselinePerServing(entryCurrency);
      if (baselinePerServing == null) continue;

      pricedCurrency ??= entryCurrency;

      // Keep currency totals consistent when a user has mixed historical entries.
      if (entryCurrency != pricedCurrency) continue;

      final rawServings = (entry['costServings'] as num?)?.toInt() ?? 1;
      final servings = rawServings <= 0 ? 1 : rawServings;
      final baselineTotal = baselinePerServing * servings;

      homeCostTotal += entryCost;
      takeoutComparisonTotal += baselineTotal;
    }

    final estimatedSavings = math.max(0.0, takeoutComparisonTotal - homeCostTotal);

    return MonthlyKitchenSavings(
      mealsCooked: mealsCooked,
      itemsRescued: math.max(0, rescuedItemsCount),
      homeCostTotal: homeCostTotal,
      takeoutComparisonTotal: takeoutComparisonTotal,
      estimatedSavings: estimatedSavings,
      currency: pricedCurrency ?? defaultCurrency,
    );
  }
}
