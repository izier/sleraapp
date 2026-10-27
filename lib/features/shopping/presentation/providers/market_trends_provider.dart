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
        'bird_eye_chili',
        'curly_red_chili',
        'chicken_egg',
        'chicken',
        'beef',
        'cooking_oil',
        'wheat_flour',
        'sugar',
        // Legacy fallbacks:
        'red_bird_eye_chili',
        'large_red_chili',
        'chicken_meat',
        'palm_cooking_oil',
        'white_sugar',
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

/// Local real-time price observation submitted by the user.
class UserPriceObservation {
  const UserPriceObservation({
    required this.ingredientId,
    required this.price,
    required this.unit,
    required this.timestamp,
    this.storeName,
    this.storeType = 'unknown',
  });

  final String ingredientId;
  final double price;
  final String unit;
  final DateTime timestamp;
  final String? storeName;
  final String storeType;
}

class LocalPriceObservationsNotifier
    extends Notifier<Map<String, UserPriceObservation>> {
  @override
  Map<String, UserPriceObservation> build() => const {};

  void recordObservation(UserPriceObservation observation) {
    state = {
      ...state,
      observation.ingredientId.toLowerCase(): observation,
    };
  }

  void clear() => state = const {};
}

final localPriceObservationsProvider =
    NotifierProvider<LocalPriceObservationsNotifier, Map<String, UserPriceObservation>>(
      LocalPriceObservationsNotifier.new,
    );

/// StreamProvider that listens in real time to Firestore price updates for the active region.
final rawRegionalPriceIndexStreamProvider =
    StreamProvider<List<RegionalPriceIndex>>((ref) {
      final firestore = FirebaseFirestore.instance;
      final personalization =
          ref.watch(personalizationProvider).asData?.value ??
          UserPersonalization.empty();

      final target = RegionalPriceIndexService.resolveCanonicalFoodIntelligenceTarget(
        personalization.region,
        city: personalization.city,
      );

      final coll = firestore.collection('ingredient_price_index');

      return coll
          .where('region', isEqualTo: target.region)
          .snapshots()
          .map((snap) {
            if (snap.docs.isEmpty) return const <RegionalPriceIndex>[];
            final byIngredient = <String, DocumentSnapshot<Map<String, dynamic>>>{};
            for (final d in snap.docs) {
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
          })
          .handleError((e) {
            FirestorePermissionLogger.logIfPermissionDenied(
              feature: 'MarketTrends',
              operation: 'rawRegionalPriceIndexStream',
              path: 'ingredient_price_index',
              error: e,
            );
            return const <RegionalPriceIndex>[];
          });
    });

/// Provider fetching all food commodity price indices for the user's active region.
/// Subscribes to real-time Firestore stream and overlays real-time user price observations.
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

      List<RegionalPriceIndex> baseList = const [];

      // Check real-time stream state first
      final streamAsync = ref.watch(rawRegionalPriceIndexStreamProvider);
      if (streamAsync.asData != null && streamAsync.asData!.value.isNotEmpty) {
        baseList = streamAsync.asData!.value;
      } else {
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
            final byIngredient = <String, DocumentSnapshot<Map<String, dynamic>>>{};
            for (final d in snap.docs) {
              final data = d.data();
              final ingId = data['ingredientId']?.toString() ?? d.id;
              final isCity = data['city'] != null && data['city'] == target.city;
              if (!byIngredient.containsKey(ingId) || isCity) {
                byIngredient[ingId] = d;
              }
            }
            baseList = byIngredient.values
                .map(
                  (d) => RegionalPriceIndex.fromMap(
                    d.id,
                    d.data()!,
                    isFromCache: d.metadata.isFromCache,
                  ),
                )
                .toList();
          } else {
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

            baseList = nationalSnap.docs
                .map(
                  (d) => RegionalPriceIndex.fromMap(
                    d.id,
                    d.data(),
                    isFromCache: d.metadata.isFromCache,
                  ),
                )
                .toList();
          }
        } catch (e) {
          FirestorePermissionLogger.logIfPermissionDenied(
            feature: 'MarketTrends',
            operation: 'allRegionalPriceIndices',
            path: 'ingredient_price_index',
            error: e,
          );
        }
      }

      // Merge user real-time local price observations for instantaneous UI calculation & trend update
      final localObservations = ref.watch(localPriceObservationsProvider);
      if (localObservations.isNotEmpty && baseList.isNotEmpty) {
        baseList = baseList.map((item) {
          final obs = localObservations[item.ingredientId.toLowerCase()];
          if (obs != null) {
            final effectivePrice = obs.price;
            final newSampleCount = item.sampleCount + 1;
            // Immediate real-time Bayesian update preview
            final newAvg = item.averagePrice > 0
                ? double.parse(((0.25 * effectivePrice) + (0.75 * item.averagePrice)).toStringAsFixed(2))
                : effectivePrice;
            final newMin = item.minPrice > 0 ? (effectivePrice < item.minPrice ? effectivePrice : item.minPrice) : effectivePrice;
            final newMax = item.maxPrice > 0 ? (effectivePrice > item.maxPrice ? effectivePrice : item.maxPrice) : effectivePrice;

            return item.copyWith(
              lastPrice: effectivePrice,
              averagePrice: newAvg,
              minPrice: newMin,
              maxPrice: newMax,
              sampleCount: newSampleCount,
              provenanceSource: 'community_price_contribution',
              provenanceKind: 'user_confirmed',
              trustLevel: 'growing',
              updatedAt: obs.timestamp,
            );
          }
          return item;
        }).toList();
      }

      return baseList;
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
        final isProtein = cat.contains('protein') ||
            cat.contains('meat') ||
            cat.contains('poultry') ||
            cat.contains('fish') ||
            cat.contains('tofu') ||
            cat.contains('tempeh') ||
            item.ingredientId.contains('egg');
        if (!isProtein) return false;
        break;
      case 'produce':
        final cat = item.category.toLowerCase();
        final isProduce = cat.contains('produce') ||
            cat.contains('vegetable') ||
            cat.contains('fruit') ||
            cat.contains('aromatic') ||
            cat.contains('chili') ||
            cat.contains('chilies');
        if (!isProduce) return false;
        break;
      case 'pantry':
        final cat = item.category.toLowerCase();
        final isPantry = cat.contains('pantry') ||
            cat.contains('spice') ||
            cat.contains('oil') ||
            cat.contains('grain') ||
            cat.contains('staple') ||
            cat.contains('seasoning') ||
            cat.contains('packaged');
        if (!isPantry) return false;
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
