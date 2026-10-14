import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../domain/entities/market_basket_trend.dart';
import '../../domain/entities/regional_price_index.dart';
import '../../domain/services/regional_price_index_service.dart';

/// Provider for regional market basket trends (e.g. Sembako).
/// Pulls from Firestore `market_trends_aggregated`, dynamically assembling
/// from `ingredient_price_index` benchmarks when pre-aggregated documents are not yet written.
final regionalMarketBasketProvider =
    FutureProvider.family<MarketBasketTrend, String>((
      ref,
      basketId,
    ) async {
      final firestore = FirebaseFirestore.instance;
      final personalization =
          ref.watch(personalizationProvider).asData?.value ??
          UserPersonalization.empty();

      final region = personalization.region.trim().isNotEmpty
          ? personalization.region.trim()
          : 'indonesia';
      final city = personalization.city?.trim().isNotEmpty == true
          ? personalization.city!.trim()
          : null;

      String normalize(String? s) {
        if (s == null) return '';
        return s
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
            .replaceAll(RegExp(r'^_+|_+$'), '');
      }

      final normRegion = normalize(region);
      final normCity = normalize(city);
      final normBasket = normalize(basketId.isNotEmpty ? basketId : 'sembako');

      final candidateDocIds = <String>[];
      if (normCity.isNotEmpty) {
        candidateDocIds.add('${normRegion}_${normCity}_$normBasket');
      }
      candidateDocIds.add('${normRegion}_$normBasket');
      candidateDocIds.add('indonesia_sembako');

      final coll = firestore.collection('market_trends_aggregated');

      for (final docId in candidateDocIds) {
        try {
          DocumentSnapshot<Map<String, dynamic>> snap;
          try {
            snap = await coll.doc(docId).get(const GetOptions(source: Source.serverAndCache));
          } catch (_) {
            snap = await coll.doc(docId).get(const GetOptions(source: Source.cache));
          }

          if (snap.exists && snap.data() != null) {
            final trend = MarketBasketTrend.fromMap(
              snap.id,
              snap.data()!,
              isFromCache: snap.metadata.isFromCache,
            );
            if (trend.commodities.isNotEmpty) {
              return trend;
            }
          }
        } catch (e) {
          FirestorePermissionLogger.logIfPermissionDenied(
            feature: 'MarketTrends',
            operation: 'get_aggregated',
            path: 'market_trends_aggregated/$docId',
            error: e,
          );
        }
      }

      // If pre-aggregated market_trends_aggregated document is not generated yet,
      // dynamically assemble the strategic Sembako basket from ingredient_price_index!
      final allIndices = await ref.watch(allRegionalPriceIndicesProvider.future);
      const sembakoStrategicKeys = [
        'white_rice',
        'shallot',
        'garlic',
        'red_bird_eye_chili',
        'large_red_chili',
        'beef',
        'chicken_meat',
        'chicken_egg',
        'palm_cooking_oil',
        'white_sugar',
        'wheat_flour',
      ];

      final sembakoItems = allIndices
          .where((i) => sembakoStrategicKeys.contains(i.ingredientId) || i.category == 'staples')
          .take(9)
          .toList();

      if (sembakoItems.isNotEmpty) {
        final commodities = sembakoItems.map((item) {
          return CommodityTrendItem(
            ingredientId: item.ingredientId,
            name: item.ingredient,
            baselineQuantity: 1.0,
            unit: item.unit,
            averagePrice: item.averagePrice,
            minPrice: item.minPrice,
            maxPrice: item.maxPrice,
            lastPrice: item.lastPrice,
            estimatedCost: item.averagePrice,
            sampleCount: item.sampleCount,
            kAnonymityMet: true,
            trend: item.priceTrend,
            trendDeltaPercent: item.priceTrendDeltaPercent,
          );
        }).toList();

        final totalCost = commodities.fold<double>(0.0, (acc, c) => acc + c.averagePrice);
        final minCost = commodities.fold<double>(0.0, (acc, c) => acc + c.minPrice);
        final maxCost = commodities.fold<double>(0.0, (acc, c) => acc + c.maxPrice);

        return MarketBasketTrend(
          id: 'sembako_dynamic_${normRegion}_${normCity.isNotEmpty ? normCity : "prov"}',
          basketId: 'sembako',
          basketName: '9 Bahan Pokok',
          region: region,
          city: city,
          currency: personalization.currency.isNotEmpty ? personalization.currency : 'IDR',
          basketCost: totalCost,
          minBasketCost: minCost,
          maxBasketCost: maxCost,
          itemCount: sembakoStrategicKeys.length,
          coveredItemCount: commodities.length,
          coveragePercent: (commodities.length / sembakoStrategicKeys.length) * 100,
          totalSamples: commodities.fold<int>(0, (acc, c) => acc + c.sampleCount),
          kAnonymityMet: true,
          trustLevel: 'verified_benchmark',
          commodities: commodities,
          storeComparison: const {},
          isFromCache: sembakoItems.any((i) => i.isFromCache),
        );
      }

      // Return honest empty state with zero fake/hardcoded numbers
      return MarketBasketTrend.empty(
        region: region,
        city: city,
        currency: personalization.currency.isNotEmpty
            ? personalization.currency
            : 'IDR',
      );
    });

/// Provider fetching all food commodity price indices for the user's active region.
final allRegionalPriceIndicesProvider =
    FutureProvider<List<RegionalPriceIndex>>((ref) async {
      final firestore = FirebaseFirestore.instance;
      final personalization =
          ref.watch(personalizationProvider).asData?.value ??
          UserPersonalization.empty();

      final target = RegionalPriceIndexService.resolveCanonicalFoodIntelligenceTarget(
        personalization.region,
        city: personalization.city,
      );

      final coll = firestore.collection('ingredient_price_index');

      try {
        QuerySnapshot<Map<String, dynamic>> snap;
        try {
          snap = await coll
              .where('region', isEqualTo: target.region)
              .get(const GetOptions(source: Source.serverAndCache));
        } catch (_) {
          snap = await coll
              .where('region', isEqualTo: target.region)
              .get(const GetOptions(source: Source.cache));
        }

        if (snap.docs.isNotEmpty) {
          final docs = snap.docs;
          final byIngredient = <String, DocumentSnapshot<Map<String, dynamic>>>{};
          for (final d in docs) {
            final data = d.data();
            final ingId = data['ingredientId']?.toString() ?? d.id;
            final isCity = data['city'] != null && data['city'] == target.city;
            if (!byIngredient.containsKey(ingId) || isCity) {
              byIngredient[ingId] = d;
            }
          }

          return byIngredient.values
              .map(
                (d) => RegionalPriceIndex.fromMap(
                  d.id,
                  d.data()!,
                  isFromCache: d.metadata.isFromCache,
                ),
              )
              .toList();
        }

        // Global national fallback query (DKI Jakarta baseline)
        QuerySnapshot<Map<String, dynamic>> nationalSnap;
        try {
          nationalSnap = await coll
              .where('region', isEqualTo: 'id_dki_jakarta')
              .limit(50)
              .get(const GetOptions(source: Source.serverAndCache));
        } catch (_) {
          nationalSnap = await coll
              .where('region', isEqualTo: 'id_dki_jakarta')
              .limit(50)
              .get(const GetOptions(source: Source.cache));
        }

        return nationalSnap.docs
            .map(
              (d) => RegionalPriceIndex.fromMap(
                d.id,
                d.data(),
                isFromCache: d.metadata.isFromCache,
              ),
            )
            .toList();
      } catch (e) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'MarketTrends',
          operation: 'allRegionalPriceIndices',
          path: 'ingredient_price_index',
          error: e,
        );
        return const <RegionalPriceIndex>[];
      }
    });

/// Provider for top moving commodities (top spikes & top drops like stock/crypto movers).
final topMoversPriceIndexProvider =
    Provider<List<RegionalPriceIndex>>((ref) {
      final allIndices =
          ref.watch(allRegionalPriceIndicesProvider).asData?.value ?? const [];
      final movers = allIndices
          .where((i) => i.priceTrendDeltaPercent.abs() > 0.0)
          .toList();
      movers.sort(
        (a, b) => b.priceTrendDeltaPercent
            .abs()
            .compareTo(a.priceTrendDeltaPercent.abs()),
      );
      return movers.take(10).toList();
    });

/// Filter state for commodity ticker search and categories.
class FoodIndexFilter {
  const FoodIndexFilter({
    this.searchQuery = '',
    this.selectedCategory = 'all',
    this.sortBy = 'movers', // 'movers', 'price_asc', 'price_desc', 'name'
  });

  final String searchQuery;
  final String selectedCategory; // 'all', 'strategic', 'protein', 'produce', 'pantry'
  final String sortBy;

  FoodIndexFilter copyWith({
    String? searchQuery,
    String? selectedCategory,
    String? sortBy,
  }) {
    return FoodIndexFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

class FoodIndexFilterNotifier extends Notifier<FoodIndexFilter> {
  @override
  FoodIndexFilter build() => const FoodIndexFilter();

  void setSearch(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setSort(String sort) {
    state = state.copyWith(sortBy: sort);
  }
}

final foodIndexFilterProvider =
    NotifierProvider<FoodIndexFilterNotifier, FoodIndexFilter>(
      FoodIndexFilterNotifier.new,
    );

/// Filtered and sorted commodity list according to user's search and category chip.
final filteredFoodIndexProvider = Provider<List<RegionalPriceIndex>>((ref) {
  final allIndices =
      ref.watch(allRegionalPriceIndicesProvider).asData?.value ?? const [];
  final filter = ref.watch(foodIndexFilterProvider);

  var list = allIndices.where((item) {
    // Search filter
    if (filter.searchQuery.trim().isNotEmpty) {
      final q = filter.searchQuery.trim().toLowerCase();
      final matchName = item.ingredient.toLowerCase().contains(q) ||
          item.ingredientId.toLowerCase().contains(q);
      final matchSynonym =
          item.allSynonyms.any((s) => s.toLowerCase().contains(q));
      if (!matchName && !matchSynonym) return false;
    }

    // Category filter
    switch (filter.selectedCategory) {
      case 'strategic':
        if (!item.isStrategic) return false;
        break;
      case 'protein':
        final cat = item.category.toLowerCase();
        if (!cat.contains('protein') &&
            !cat.contains('meat') &&
            !cat.contains('poultry') &&
            !cat.contains('fish')) {
          return false;
        }
        break;
      case 'produce':
        final cat = item.category.toLowerCase();
        if (!cat.contains('produce') &&
            !cat.contains('vegetable') &&
            !cat.contains('fruit')) {
          return false;
        }
        break;
      case 'pantry':
        final cat = item.category.toLowerCase();
        if (!cat.contains('pantry') &&
            !cat.contains('spice') &&
            !cat.contains('oil') &&
            !cat.contains('grain')) {
          return false;
        }
        break;
      default:
        break;
    }

    return true;
  }).toList();

  // Sorting
  switch (filter.sortBy) {
    case 'price_asc':
      list.sort((a, b) => a.averagePrice.compareTo(b.averagePrice));
      break;
    case 'price_desc':
      list.sort((a, b) => b.averagePrice.compareTo(a.averagePrice));
      break;
    case 'name':
      list.sort((a, b) => a.ingredient.compareTo(b.ingredient));
      break;
    case 'movers':
    default:
      list.sort(
        (a, b) => b.priceTrendDeltaPercent
            .abs()
            .compareTo(a.priceTrendDeltaPercent.abs()),
      );
      break;
  }

  return list;
});
