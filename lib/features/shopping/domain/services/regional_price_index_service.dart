import '../../../../shared/models/integrated_ingredient.dart';
import '../entities/regional_price_index.dart';
import 'ingredient_cost_resolver.dart';

class RegionalPriceIndexService {
  const RegionalPriceIndexService();

  static final RegExp _nonAlnumRegex = RegExp(r'[^a-z0-9]+');
  static final RegExp _edgeUnderscoresRegex = RegExp(r'^_+|_+$');

  static String normalizeIdPart(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(_nonAlnumRegex, '_')
        .replaceAll(_edgeUnderscoresRegex, '');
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

  /// Resolves an input region and optional city into the official Food Intelligence
  /// province code (e.g. `id_dki_jakarta`, `id_jawa_barat`, `id_jawa_timur`).
  /// Defaults to national capital baseline `id_dki_jakarta` for Indonesian users.
  static ({String region, String? city}) resolveCanonicalFoodIntelligenceTarget(
    String region, {
    String? city,
  }) {
    final normRegion = normalizeIdPart(region);
    final normCity = normalizeIdPart(city ?? '');

    // Check cities
    if (normCity.contains('jakarta')) {
      return (region: 'id_dki_jakarta', city: 'jakarta');
    }
    if (normCity.contains('bandung')) {
      return (region: 'id_jawa_barat', city: 'bandung');
    }
    if (normCity.contains('bekasi')) {
      return (region: 'id_jawa_barat', city: 'bekasi');
    }
    if (normCity.contains('bogor')) {
      return (region: 'id_jawa_barat', city: 'bogor');
    }
    if (normCity.contains('depok')) {
      return (region: 'id_jawa_barat', city: 'depok');
    }
    if (normCity.contains('semarang')) {
      return (region: 'id_jawa_tengah', city: 'semarang');
    }
    if (normCity.contains('surakarta') || normCity.contains('solo')) {
      return (region: 'id_jawa_tengah', city: 'surakarta');
    }
    if (normCity.contains('surabaya')) {
      return (region: 'id_jawa_timur', city: 'surabaya');
    }
    if (normCity.contains('malang')) {
      return (region: 'id_jawa_timur', city: 'malang');
    }
    if (normCity.contains('yogyakarta') || normCity.contains('jogja')) {
      return (region: 'id_di_yogyakarta', city: 'yogyakarta');
    }
    if (normCity.contains('tangerang')) {
      return (region: 'id_banten', city: 'tangerang');
    }
    if (normCity.contains('denpasar')) {
      return (region: 'id_bali', city: 'denpasar');
    }
    if (normCity.contains('medan')) {
      return (region: 'id_sumatera_utara', city: 'medan');
    }
    if (normCity.contains('padang')) {
      return (region: 'id_sumatera_barat', city: 'padang');
    }
    if (normCity.contains('palembang')) {
      return (region: 'id_sumatera_selatan', city: 'palembang');
    }
    if (normCity.contains('batam')) {
      return (region: 'id_kepulauan_riau', city: 'batam');
    }
    if (normCity.contains('balikpapan')) {
      return (region: 'id_kalimantan_timur', city: 'balikpapan');
    }
    if (normCity.contains('samarinda')) {
      return (region: 'id_kalimantan_timur', city: 'samarinda');
    }
    if (normCity.contains('makassar')) {
      return (region: 'id_sulawesi_selatan', city: 'makassar');
    }
    if (normCity.contains('manado')) {
      return (region: 'id_sulawesi_utara', city: 'manado');
    }

    // Check provinces
    if (normRegion.startsWith('id_')) {
      return (region: normRegion, city: normCity.isNotEmpty ? normCity : null);
    }
    if (normRegion.contains('dki') || normRegion.contains('jakarta')) {
      return (region: 'id_dki_jakarta', city: 'jakarta');
    }
    if (normRegion.contains('jawa_barat') || normRegion.contains('west_java')) {
      return (region: 'id_jawa_barat', city: null);
    }
    if (normRegion.contains('jawa_tengah') ||
        normRegion.contains('central_java')) {
      return (region: 'id_jawa_tengah', city: null);
    }
    if (normRegion.contains('jawa_timur') || normRegion.contains('east_java')) {
      return (region: 'id_jawa_timur', city: null);
    }
    if (normRegion.contains('yogyakarta')) {
      return (region: 'id_di_yogyakarta', city: 'yogyakarta');
    }
    if (normRegion.contains('banten')) return (region: 'id_banten', city: null);
    if (normRegion.contains('bali')) {
      return (region: 'id_bali', city: 'denpasar');
    }
    if (normRegion.contains('sumatera_utara')) {
      return (region: 'id_sumatera_utara', city: null);
    }
    if (normRegion.contains('sumatera_barat')) {
      return (region: 'id_sumatera_barat', city: null);
    }
    if (normRegion.contains('sumatera_selatan')) {
      return (region: 'id_sumatera_selatan', city: null);
    }
    if (normRegion.contains('kepulauan_riau')) {
      return (region: 'id_kepulauan_riau', city: null);
    }
    if (normRegion.contains('kalimantan_timur')) {
      return (region: 'id_kalimantan_timur', city: null);
    }
    if (normRegion.contains('sulawesi_selatan')) {
      return (region: 'id_sulawesi_selatan', city: null);
    }
    if (normRegion.contains('sulawesi_utara')) {
      return (region: 'id_sulawesi_utara', city: null);
    }

    // Default to Indonesia national benchmark if Indonesia or general
    if (normRegion.contains('indonesia') || normRegion == 'id') {
      return (region: 'id_dki_jakarta', city: 'jakarta');
    }

    return (region: normRegion, city: normCity.isNotEmpty ? normCity : null);
  }

  static List<String> candidateDocIds({
    required String ingredientId,
    required String region,
    String? city,
    String? venueId,
    String? storeType,
    bool includeCanonicalIntelligence = true,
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

    if (includeCanonicalIntelligence) {
      final canonical = resolveCanonicalFoodIntelligenceTarget(
        region,
        city: city,
      );
      final canReg = canonical.region;
      final canCity = canonical.city;

      if (canCity != null && normalizedVenueId.isNotEmpty) {
        ids.add(
          '${canReg}_${canCity}_${normalizedVenueId}_$normalizedIngredientId',
        );
      }
      if (canCity != null && storePart.isNotEmpty) {
        ids.add('${canReg}_${canCity}_${storePart}_$normalizedIngredientId');
      }
      if (canCity != null) {
        ids.add('${canReg}_${canCity}_$normalizedIngredientId');
      }
      ids.add('${canReg}_$normalizedIngredientId');
      if (canCity != null) {
        ids.add('${canReg}_${canCity}_wholesale_$normalizedIngredientId');
      }
      if (canReg.startsWith('id_') && canReg != 'id_dki_jakarta') {
        ids.add('id_dki_jakarta_$normalizedIngredientId');
      }
    }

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
      currency: currency.trim().toUpperCase(),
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
