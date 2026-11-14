import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../shared/models/integrated_ingredient.dart';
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
      final personalization =
          ref.watch(personalizationProvider).value ??
          UserPersonalization.empty();
      final remaining = items.where((item) => !item.isChecked).toList();
      final manualEstimates = <ShoppingItemPriceEstimate>[];
      final indexedCandidates = <ShoppingListItem, List<String>>{};
      final generatedCandidates = <ShoppingListItem>[];
      final docIds = <String>[];
      final user = ref.watch(authStateProvider).value;

      final region = personalization.region.trim();
      final city = personalization.city?.trim();
      final venueId = personalization.preferredVenueId?.trim();
      final preferredStore = personalization.preferredStores.isEmpty
          ? ''
          : personalization.preferredStores.first;
      final storeType = RegionalPriceIndexService.storeTypeFromPreference(
        preferredStore,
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

        final ingredientId = (item.ingredientId?.isNotEmpty ?? false)
            ? item.ingredientId!
            : PantryIngredientIds.localFromDisplayName(item.name);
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

        indexedCandidates[item] = allCandidates;
        docIds.addAll(allCandidates);
      }

      final indexes = await _fetchRegionalIndexes(docIds);
      final estimates = [...manualEstimates];
      var missing = remaining.length - manualEstimates.length;

      for (final entry in indexedCandidates.entries) {
        RegionalPriceIndex? index;
        for (final id in entry.value) {
          index = indexes[id];
          if (index != null) break;
        }
        if (index == null) {
          generatedCandidates.add(entry.key);
          continue;
        }
        final quantity = _priceQuantity(entry.key);

        final rawId = (entry.key.ingredientId?.isNotEmpty ?? false)
            ? entry.key.ingredientId!
            : PantryIngredientIds.localFromDisplayName(entry.key.name);
        final proxy = CommodityProxyRegistry.findProxy(rawId);

        final resolvedUnit = quantity.unit.isNotEmpty
            ? quantity.unit
            : index.unit;
        final estimate =
            (proxy != null && index.ingredientId == proxy.targetIngredientId)
            ? IngredientCostResolver.fromProxyCommodityIndex(
                itemId: entry.key.id,
                itemName: entry.key.name,
                quantity: quantity.quantity,
                unit: resolvedUnit,
                parentIndex: index,
                priceMultiplier: proxy.priceMultiplier,
                confidenceDiscount: proxy.confidenceDiscount,
              )?.toShoppingEstimate()
            : RegionalPriceIndexService.estimateFromQuantity(
                itemId: entry.key.id,
                itemName: entry.key.name,
                quantity: quantity.quantity,
                unit: resolvedUnit,
                index: index,
              );
        if (estimate == null) {
          generatedCandidates.add(entry.key);
          continue;
        }

        estimates.add(estimate);
        missing--;
      }

      if (user != null && region.isNotEmpty) {
        for (final item in generatedCandidates) {
          final quantity = _priceQuantity(item);
          final ingredientId = (item.ingredientId?.isNotEmpty ?? false)
              ? item.ingredientId!
              : PantryIngredientIds.localFromDisplayName(item.name);
          final cache = await ref
              .read(generatedIngredientPriceCacheServiceProvider)
              .getFreshEstimate(
                userId: user.id,
                ingredientId: ingredientId,
                ingredient: item.name,
                region: region,
                currency: personalization.currency,
                quantity: quantity.quantity,
                unit: quantity.unit,
              );
          if (cache == null) continue;
          final resolution = IngredientCostResolver.fromGeneratedEstimate(
            itemId: item.id,
            itemName: item.name,
            quantity: quantity.quantity,
            unit: quantity.unit,
            estimate: cache,
          );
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
        currency: personalization.currency.isEmpty
            ? 'IDR'
            : personalization.currency,
        missingItemCount: _clampInt(missing, 0, remaining.length),
        budgetFocused: RegionalPriceIndexService.isBudgetFocused(
          primaryGoals: personalization.primaryGoals,
          shoppingHabits: personalization.shoppingHabits,
        ),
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

Future<Map<String, RegionalPriceIndex>> _fetchRegionalIndexes(
  Iterable<String> docIds,
) async {
  final uniqueIds = docIds.toSet().where((id) => id.isNotEmpty).toList();
  if (uniqueIds.isEmpty) return const {};

  final indexes = <String, RegionalPriceIndex>{};
  final collection = FirebaseFirestore.instance.collection(
    'ingredient_price_index',
  );

  try {
    for (final chunk in _chunks(uniqueIds, 10)) {
      final snapshot = await collection
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final doc in snapshot.docs) {
        indexes[doc.id] = RegionalPriceIndex.fromMap(doc.id, doc.data());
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
