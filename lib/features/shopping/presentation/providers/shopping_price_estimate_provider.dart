import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../shared/models/integrated_ingredient.dart';
import '../../../../shared/utils/ingredient_name_cleaner.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../domain/entities/regional_price_index.dart';
import '../../domain/services/commodity_proxy_registry.dart';
import '../../domain/services/generated_ingredient_price_cache_service.dart';
import '../../domain/services/ingredient_cost_resolver.dart';
import '../../domain/services/regional_price_index_service.dart';
import '../../domain/entities/shopping_item.dart';
import 'shopping_list_provider.dart';

final shoppingTripPriceEstimateProvider =
    FutureProvider.autoDispose<ShoppingTripPriceEstimate>((ref) async {
      final items = await ref.watch(shoppingListProvider.future);
      final pricingConfig = ref.watch(
        personalizationProvider.select((asyncVal) {
          final p = asyncVal.value ?? UserPersonalization.empty();
          final preferredStore = p.preferredStores.isEmpty
              ? ''
              : p.preferredStores.first;
          return (
            region: p.effectiveRegion,
            city: p.city?.trim(),
            venueId: p.preferredVenueId?.trim(),
            preferredStore: preferredStore,
            currency: p.effectiveCurrency,
            budgetFocused: RegionalPriceIndexService.isBudgetFocused(
              primaryGoals: p.primaryGoals,
              shoppingHabits: p.shoppingHabits,
            ),
          );
        }),
      );
      final remaining = items.where((item) => !item.isChecked).toList();
      final manualEstimates = <ShoppingItemPriceEstimate>[];
      final indexedCandidates = <
        ({
          ShoppingListItem item,
          String ingredientId,
          CommodityProxy? proxy,
          List<String> candidates,
        })
      >[];
      final generatedCandidates = <ShoppingListItem>[];
      final docIds = <String>[];
      final userId = ref.watch(currentUserIdProvider);

      final region = pricingConfig.region;
      final city = pricingConfig.city;
      final venueId = pricingConfig.venueId;
      final storeType = RegionalPriceIndexService.storeTypeFromPreference(
        pricingConfig.preferredStore,
      );

      for (final item in remaining) {
        final price = item.price;
        if (price != null && price > 0) {
          manualEstimates.add(
            RegionalPriceIndexService.manualEstimate(
              itemId: item.id,
              itemName: item.name,
              price: price,
              currency: item.currency,
            ),
          );
          continue;
        }

        if (region.isEmpty) continue;

        final cleanedName = IngredientNameCleaner.displayName(item.name);
        final ingredientId = (item.ingredientId?.isNotEmpty ?? false)
            ? item.ingredientId!
            : PantryIngredientIds.localFromDisplayName(cleanedName);
        final candidates = RegionalPriceIndexService.candidateDocIds(
          ingredientId: ingredientId,
          region: region,
          city: city,
          venueId: venueId,
          storeType: storeType,
        );
        final proxy = CommodityProxyRegistry.findProxy(ingredientId);
        final proxyCandidates = proxy != null
            ? RegionalPriceIndexService.candidateDocIds(
                ingredientId: proxy.targetIngredientId,
                region: region,
                city: city,
                venueId: venueId,
                storeType: storeType,
              )
            : const <String>[];
        final allCandidates = [...candidates, ...proxyCandidates];
        if (allCandidates.isEmpty) continue;

        indexedCandidates.add((
          item: item,
          ingredientId: ingredientId,
          proxy: proxy,
          candidates: allCandidates,
        ));
        docIds.addAll(allCandidates);
      }

      final indexes = await _fetchRegionalIndexes(docIds);
      final estimates = [...manualEstimates];
      var missing = remaining.length - manualEstimates.length;

      for (final candidate in indexedCandidates) {
        final item = candidate.item;
        RegionalPriceIndex? index;
        for (final id in candidate.candidates) {
          index = indexes[id];
          if (index != null) break;
        }
        if (index == null) {
          generatedCandidates.add(item);
          continue;
        }
        final quantity = _priceQuantity(item);
        final cleanedForUnit = IngredientNameCleaner.clean(item.name);
        final proxy = candidate.proxy;

        final resolvedUnit = quantity.unit.isNotEmpty
            ? quantity.unit
            : (cleanedForUnit.extractedUnit ?? index.unit);
        final estimate =
            (proxy != null && index.ingredientId == proxy.targetIngredientId)
            ? IngredientCostResolver.fromProxyCommodityIndex(
                itemId: item.id,
                itemName: item.name,
                quantity: quantity.quantity,
                unit: resolvedUnit,
                parentIndex: index,
                priceMultiplier: proxy.priceMultiplier,
                confidenceDiscount: proxy.confidenceDiscount,
              )?.toShoppingEstimate()
            : RegionalPriceIndexService.estimateFromQuantity(
                itemId: item.id,
                itemName: item.name,
                quantity: quantity.quantity,
                unit: resolvedUnit,
                index: index,
              );
        if (estimate == null) {
          generatedCandidates.add(item);
          continue;
        }

        estimates.add(estimate);
        missing--;
      }

      if (userId != null && region.isNotEmpty && generatedCandidates.isNotEmpty) {
        final cacheService = ref.read(
          generatedIngredientPriceCacheServiceProvider,
        );
        final generatedResolutions = await Future.wait(
          generatedCandidates.map((item) async {
            final quantity = _priceQuantity(item);
            final ingredientId = (item.ingredientId?.isNotEmpty ?? false)
                ? item.ingredientId!
                : PantryIngredientIds.localFromDisplayName(item.name);
            final cache = await cacheService.getFreshEstimate(
              userId: userId,
              ingredientId: ingredientId,
              ingredient: item.name,
              region: region,
              currency: pricingConfig.currency,
              quantity: quantity.quantity,
              unit: quantity.unit,
            );
            if (cache == null) return null;
            return IngredientCostResolver.fromGeneratedEstimate(
              itemId: item.id,
              itemName: item.name,
              quantity: quantity.quantity,
              unit: quantity.unit,
              estimate: cache,
            );
          }),
        );
        for (final resolution in generatedResolutions) {
          if (resolution == null) continue;
          estimates.add(resolution.toShoppingEstimate());
          missing--;
        }
      }

      return ShoppingTripPriceEstimate(
        items: estimates,
        region: region,
        city: city,
        storeType: storeType,
        currency: pricingConfig.currency.isEmpty
            ? 'IDR'
            : pricingConfig.currency,
        missingItemCount: _clampInt(missing, 0, remaining.length),
        budgetFocused: pricingConfig.budgetFocused,
      );
    });

({double quantity, String unit}) _priceQuantity(ShoppingListItem item) {
  var qty = item.quantityValue > 0 ? item.quantityValue : 0.0;
  var unit = item.quantityUnit.trim();

  if (qty <= 0 && unit.isEmpty) {
    final parsed = IntegratedIngredient.parseQuantity(item.quantity);
    qty = parsed.quantity > 0 ? parsed.quantity : 0.0;
    unit = parsed.unit.trim();
  }

  // If quantity is 0 (e.g. 'to taste', 'secukupnya', or unquantified staple),
  // default to purchasing 1 standard retail unit for price estimation
  if (qty <= 0) {
    qty = 1.0;
  }

  return (quantity: qty, unit: unit);
}

const Duration _regionalIndexCacheTtl = Duration(minutes: 3);
const int _maxRegionalIndexCacheEntries = 300;
final Map<String, ({RegionalPriceIndex? index, DateTime fetchedAt})>
    _regionalIndexCache = {};
DateTime Function() _regionalIndexClock = DateTime.now;

/// Clears the in-memory regional index cache (for unit tests).
@visibleForTesting
void clearRegionalIndexCache() {
  _regionalIndexCache.clear();
}

/// Overrides the clock used for regional index TTL eviction (for unit tests).
@visibleForTesting
void setRegionalIndexCacheClockForTesting(DateTime Function()? clock) {
  _regionalIndexClock = clock ?? DateTime.now;
}

/// Exposed entry point for testing regional price index caching behavior.
@visibleForTesting
Future<Map<String, RegionalPriceIndex>> fetchRegionalIndexesForTesting(
  Iterable<String> docIds, {
  FirebaseFirestore? firestore,
}) {
  return _fetchRegionalIndexes(docIds, firestore: firestore);
}

void _putRegionalIndexCache(
  String id,
  RegionalPriceIndex? index,
  DateTime now,
) {
  if (_regionalIndexCache.length >= _maxRegionalIndexCacheEntries &&
      !_regionalIndexCache.containsKey(id)) {
    _regionalIndexCache.removeWhere(
      (_, entry) => now.difference(entry.fetchedAt) >= _regionalIndexCacheTtl,
    );
    if (_regionalIndexCache.length >= _maxRegionalIndexCacheEntries &&
        _regionalIndexCache.isNotEmpty) {
      _regionalIndexCache.remove(_regionalIndexCache.keys.first);
    }
  }
  _regionalIndexCache[id] = (index: index, fetchedAt: now);
}

Future<Map<String, RegionalPriceIndex>> _fetchRegionalIndexes(
  Iterable<String> docIds, {
  FirebaseFirestore? firestore,
}) async {
  final uniqueIds = docIds.toSet().where((id) => id.isNotEmpty).toList();
  if (uniqueIds.isEmpty) return const {};

  final now = _regionalIndexClock();
  final indexes = <String, RegionalPriceIndex>{};
  final misses = <String>[];

  for (final id in uniqueIds) {
    final cached = _regionalIndexCache[id];
    if (cached != null &&
        now.difference(cached.fetchedAt) < _regionalIndexCacheTtl) {
      final value = cached.index;
      if (value != null) {
        indexes[id] = value;
      }
    } else {
      misses.add(id);
    }
  }

  if (misses.isEmpty) return indexes;

  final db = firestore ?? FirebaseFirestore.instance;
  final collection = db.collection('ingredient_price_index');

  try {
    final chunks = _chunks(misses, 30);
    final snapshots = await Future.wait(
      chunks.map(
        (chunk) => collection.where(FieldPath.documentId, whereIn: chunk).get(),
      ),
    );
    final fetchedIds = <String>{};
    final fetchedAt = _regionalIndexClock();
    for (final snapshot in snapshots) {
      for (final doc in snapshot.docs) {
        final index = RegionalPriceIndex.fromMap(doc.id, doc.data());
        indexes[doc.id] = index;
        fetchedIds.add(doc.id);
        _putRegionalIndexCache(doc.id, index, fetchedAt);
      }
    }
    for (final id in misses) {
      if (!fetchedIds.contains(id)) {
        _putRegionalIndexCache(id, null, fetchedAt);
      }
    }
  } catch (e) {
    FirestorePermissionLogger.logIfPermissionDenied(
      feature: 'ShoppingPriceEstimates',
      operation: 'fetchRegionalIndexes',
      path: 'ingredient_price_index',
      error: e,
    );
  }

  return indexes;
}

Iterable<List<T>> _chunks<T>(List<T> values, int size) sync* {
  for (var i = 0; i < values.length; i += size) {
    final end = i + size > values.length ? values.length : i + size;
    yield values.sublist(i, end);
  }
}

int _clampInt(int value, int min, int max) {
  if (value < min) return min;
  if (value > max) return max;
  return value;
}
