import '../../../../shared/models/integrated_ingredient.dart';
import '../entities/regional_price_index.dart';
import 'ingredient_cost_resolver.dart';

class RegionalPriceIndexService {
  const RegionalPriceIndexService();

  static String normalizeIdPart(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  static String storeTypeFromPreference(String value) {
    final normalized = normalizeIdPart(value);
    if (const {
      'traditional_market',
      'supermarket',
      'specialty',
      'online',
      'wholesale',
      'unknown',
    }.contains(normalized)) {
      return normalized;
    }

    if (normalized.contains('market') ||
        normalized.contains('pasar') ||
        normalized.contains('farmer')) {
      return 'traditional_market';
    }
    if (normalized.contains('supermarket') ||
        normalized.contains('grocery') ||
        normalized.contains('mart') ||
        normalized.contains('hyper')) {
      return 'supermarket';
    }
    if (normalized.contains('butcher') ||
        normalized.contains('fish') ||
        normalized.contains('bakery') ||
        normalized.contains('special')) {
      return 'specialty';
    }
    if (normalized.contains('online') || normalized.contains('delivery')) {
      return 'online';
    }
    if (normalized.contains('wholesale') || normalized.contains('bulk')) {
      return 'wholesale';
    }
    return 'unknown';
  }

  static List<String> candidateDocIds({
    required String ingredientId,
    required String region,
    String? city,
    String? venueId,
    String? storeType,
  }) {
    final normalizedIngredientId = normalizeIdPart(ingredientId);
    if (normalizedIngredientId.isEmpty) return const [];

    final normalizedRegion = normalizeIdPart(region);
    if (normalizedRegion.isEmpty) return const [];

    final normalizedCity = normalizeIdPart(city ?? '');
    final normalizedVenueId = normalizeIdPart(venueId ?? '');
    final normalizedStoreType = storeTypeFromPreference(storeType ?? '');
    final storePart = normalizedStoreType == 'unknown'
        ? ''
        : normalizedStoreType;

    final ids = <String>[
      // 1. Region-First: Venue-specific (e.g. id_dki_jakarta_south_jakarta_pasar_minggu_shallot)
      if (normalizedCity.isNotEmpty && normalizedVenueId.isNotEmpty)
        '${normalizedRegion}_${normalizedCity}_${normalizedVenueId}_$normalizedIngredientId',

      // 2. Region-First: City + StoreType (e.g. id_dki_jakarta_south_jakarta_traditional_market_shallot)
      if (normalizedCity.isNotEmpty && storePart.isNotEmpty)
        '${normalizedRegion}_${normalizedCity}_${storePart}_$normalizedIngredientId',

      // 3. Region-First: City Benchmark (e.g. id_dki_jakarta_south_jakarta_shallot)
      if (normalizedCity.isNotEmpty)
        '${normalizedRegion}_${normalizedCity}_$normalizedIngredientId',

      // 4. Region-First: Provincial/Regional Baseline (e.g. id_dki_jakarta_shallot)
      '${normalizedRegion}_$normalizedIngredientId',

      // 5. Legacy Item-First: Fallback compatibility
      if (normalizedCity.isNotEmpty && storePart.isNotEmpty)
        '${normalizedIngredientId}_${normalizedRegion}_${normalizedCity}_$storePart',
      if (normalizedCity.isNotEmpty)
        '${normalizedIngredientId}_${normalizedRegion}_$normalizedCity',
      if (storePart.isNotEmpty)
        '${normalizedIngredientId}_${normalizedRegion}_$storePart',
      '${normalizedIngredientId}_$normalizedRegion',
    ];

    return ids.toSet().toList(growable: false);
  }

  static ShoppingItemPriceEstimate manualEstimate({
    required String itemId,
    required String itemName,
    required double price,
    required String currency,
  }) {
    final resolvedPrice = price < 0 ? 0.0 : price;
    return IngredientCostResolver.manual(
      itemId: itemId,
      itemName: itemName,
      price: resolvedPrice,
      currency: currency.isEmpty ? 'IDR' : currency,
    ).toShoppingEstimate();
  }

  static ShoppingItemPriceEstimate? estimateFromIndex({
    required String itemId,
    required String itemName,
    required String quantityLabel,
    required RegionalPriceIndex index,
  }) {
    final parsed = IntegratedIngredient.parseQuantity(quantityLabel);
    final itemQuantity = parsed.quantity > 0 ? parsed.quantity : 1.0;
    final itemUnit = parsed.unit.trim().isNotEmpty ? parsed.unit : index.unit;
    return estimateFromQuantity(
      itemId: itemId,
      itemName: itemName,
      quantity: itemQuantity,
      unit: itemUnit,
      index: index,
    );
  }

  static ShoppingItemPriceEstimate? estimateFromQuantity({
    required String itemId,
    required String itemName,
    required double quantity,
    required String unit,
    required RegionalPriceIndex index,
  }) {
    return IngredientCostResolver.fromRegionalIndex(
      itemId: itemId,
      itemName: itemName,
      quantity: quantity,
      unit: unit,
      index: index,
    )?.toShoppingEstimate();
  }

  static bool isBudgetFocused({
    required Iterable<String> primaryGoals,
    required Iterable<String> shoppingHabits,
  }) {
    final joined = [...primaryGoals, ...shoppingHabits].join(' ').toLowerCase();
    return joined.contains('budget') ||
        joined.contains('hemat') ||
        joined.contains('save') ||
        joined.contains('cheap') ||
        joined.contains('money') ||
        joined.contains('cost');
  }

  /// Evaluates commodity price trend and delta percentage.
  static ({String trend, double deltaPercent}) evaluatePriceTrend(
    RegionalPriceIndex index,
  ) {
    return (
      trend: index.priceTrend,
      deltaPercent: index.priceTrendDeltaPercent,
    );
  }

  /// Calculates the total cost of a basket from a set of regional price indices.
  static double calculateMarketBasketCost({
    required Iterable<RegionalPriceIndex> indices,
    Map<String, double> baselineQuantities = const {},
  }) {
    var total = 0.0;
    for (final index in indices) {
      final qty = baselineQuantities[index.ingredientId] ?? 1.0;
      total += index.averagePrice * qty;
    }
    return double.parse(total.toStringAsFixed(2));
  }

  /// Calculates percentage savings between a baseline store cost and a comparison store cost.
  static double compareStoreSavings({
    required double referenceCost,
    required double comparisonCost,
  }) {
    if (referenceCost <= 0) return 0.0;
    final diff = referenceCost - comparisonCost;
    return double.parse(((diff / referenceCost) * 100).toStringAsFixed(1));
  }
}
