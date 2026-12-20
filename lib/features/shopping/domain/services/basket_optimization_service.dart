import '../../../../shared/utils/unit_converter.dart';
import '../../../nutrition/domain/entities/product_sku.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../entities/basket_optimization_result.dart';
import '../entities/shopping_item.dart';
import 'fmcg_brand_intelligence_service.dart';

/// Domain service that calculates multi-store basket totals, brand trade-down opportunities,
/// and meso-level split-trip shopping routes.
class BasketOptimizationService {
  const BasketOptimizationService();

  static const List<Map<String, String>> defaultStoreChains = [
    {'id': 'indomaret', 'name': 'Indomaret', 'type': 'supermarket'},
    {'id': 'alfamart', 'name': 'Alfamart', 'type': 'supermarket'},
    {'id': 'super_indo', 'name': 'Super Indo', 'type': 'supermarket'},
    {
      'id': 'pasar_tradisional',
      'name': 'Pasar Tradisional',
      'type': 'traditional_market',
    },
  ];

  static const Map<String, List<Map<String, dynamic>>> brandTiersByCategory = {
    'cooking_oil': [
      {'brand': 'Bimoli Special', 'tier': 'premium', 'multiplier': 1.12},
      {'brand': 'SunCo', 'tier': 'premium', 'multiplier': 1.10},
      {'brand': 'Filma', 'tier': 'popular', 'multiplier': 1.00},
      {'brand': 'Tropical', 'tier': 'popular', 'multiplier': 1.00},
      {'brand': 'Sania', 'tier': 'value', 'multiplier': 0.92},
      {'brand': 'Fortune', 'tier': 'value', 'multiplier': 0.90},
      {
        'brand': 'Store Brand Private Label',
        'tier': 'private_label',
        'multiplier': 0.85,
      },
      {'brand': 'Minyakita (HET)', 'tier': 'subsidized', 'multiplier': 0.70},
    ],
    'dairy_milk': [
      {'brand': 'Greenfields', 'tier': 'premium', 'multiplier': 1.45},
      {'brand': 'Diamond Fresh', 'tier': 'premium', 'multiplier': 1.25},
      {'brand': 'Ultra Milk', 'tier': 'popular', 'multiplier': 1.00},
      {'brand': 'Indomilk', 'tier': 'value', 'multiplier': 0.90},
      {'brand': 'Frisian Flag', 'tier': 'value', 'multiplier': 0.88},
    ],
    'sweet_soy_sauce': [
      {'brand': 'Bango', 'tier': 'premium', 'multiplier': 1.25},
      {'brand': 'ABC', 'tier': 'popular', 'multiplier': 1.00},
      {'brand': 'Sedap', 'tier': 'value', 'multiplier': 0.92},
    ],
    'rice': [
      {'brand': 'Pandan Wangi Cianjur', 'tier': 'premium', 'multiplier': 1.30},
      {'brand': 'Rojolele', 'tier': 'popular', 'multiplier': 1.05},
      {'brand': 'Sania Beras Premium', 'tier': 'popular', 'multiplier': 1.00},
      {'brand': 'Beras Medium Pasar', 'tier': 'value', 'multiplier': 0.85},
      {'brand': 'Beras SPHP Bulog', 'tier': 'subsidized', 'multiplier': 0.72},
    ],
    'wheat_flour': [
      {'brand': 'Cakra Kembar', 'tier': 'premium', 'multiplier': 1.15},
      {'brand': 'Segitiga Biru', 'tier': 'popular', 'multiplier': 1.00},
      {'brand': 'Kunci Biru', 'tier': 'popular', 'multiplier': 0.98},
      {'brand': 'Kompas / Mila', 'tier': 'value', 'multiplier': 0.84},
    ],
    'instant_noodles': [
      {'brand': 'Indomie Goreng', 'tier': 'popular', 'multiplier': 1.00},
      {'brand': 'Mie Sedaap', 'tier': 'value', 'multiplier': 0.96},
      {'brand': 'Sarimi / Supermi', 'tier': 'value', 'multiplier': 0.80},
    ],
  };

  BasketOptimizationResult optimizeBasket({
    required List<ShoppingListItem> items,
    required String region,
    String currency = 'IDR',
    List<ProductSku> knownSkus = const [],
    Map<String, double> fallbackIngredientPrices = const {},
    bool isPlusUser = false,
  }) {
    final unbought = items.where((i) => !i.isChecked).toList();
    if (unbought.isEmpty) {
      return BasketOptimizationResult(
        region: region,
        currency: currency,
        originalEstimatedTotal: 0.0,
        storeComparisons: const [],
        cheapestStoreChain: '',
        brandTradeDowns: const [],
        optimizedWithBrandsTotal: 0.0,
        maxBrandSavings: 0.0,
        isPlusUnlocked: isPlusUser,
      );
    }

    final effectiveRegion = region.trim().isNotEmpty
        ? region.trim().toLowerCase()
        : 'id_dki_jakarta';

    final storeBreakdowns = <StoreBasketBreakdown>[];
    double highestStoreCost = 0.0;

    for (final chainMeta in defaultStoreChains) {
      final chainId = chainMeta['id']!;
      final chainName = chainMeta['name']!;
      final chainType = chainMeta['type']!;

      double chainTotal = 0.0;
      int matchedCount = 0;
      final itemBreakdowns = <StoreItemPriceBreakdown>[];

      for (final item in unbought) {
        final ingredientId = _resolveIngredientId(item);
        final qty = item.quantityValue > 0 ? item.quantityValue : 1.0;

        final matchedSku = _findSkuForChain(
          ingredientId: ingredientId,
          itemName: item.name,
          chain: chainId,
          region: effectiveRegion,
          knownSkus: knownSkus,
        );

        double unitPrice = 0.0;
        double lineTotal = 0.0;
        bool isEstimated = false;
        final unitFamily = UnitConverter.unitFamily(item.quantityUnit);
        final normalizedItemQty = UnitConverter.normalize(qty, item.quantityUnit);
        final canonicalQty = (unitFamily == 'mass' || unitFamily == 'volume')
            ? ((normalizedItemQty.unit == 'g' || normalizedItemQty.unit == 'ml')
                  ? normalizedItemQty.quantity / 1000.0
                  : normalizedItemQty.quantity)
            : qty;

        if (matchedSku != null) {
          final obs = matchedSku.priceFor(effectiveRegion, chainId);
          final skuPackPrice = (obs != null && obs.lastPrice > 0)
              ? obs.lastPrice
              : ((matchedSku.nationalAveragePrice != null &&
                        matchedSku.nationalAveragePrice! > 0)
                    ? matchedSku.nationalAveragePrice!
                    : 0.0);
          if (skuPackPrice > 0) {
            isEstimated = obs == null || obs.lastPrice <= 0;
            if (!isEstimated) matchedCount++;
            final packGrams = matchedSku.packageGrams;
            double packCount = qty;
            if ((unitFamily == 'mass' || unitFamily == 'volume') &&
                packGrams != null &&
                packGrams > 0) {
              packCount = (canonicalQty * 1000.0) / packGrams;
            }
            lineTotal = skuPackPrice * packCount;
            unitPrice = qty > 0 ? lineTotal / qty : skuPackPrice;
          }
        }

        if (lineTotal <= 0) {
          final modifier = _storeTypePriceModifier(
            chainId,
            chainType,
            ingredientId,
          );
          final fallbackPerCanonical = fallbackIngredientPrices[ingredientId];
          if (fallbackPerCanonical != null && fallbackPerCanonical > 0) {
            lineTotal = fallbackPerCanonical * modifier * canonicalQty;
            unitPrice = qty > 0 ? lineTotal / qty : fallbackPerCanonical * modifier;
          } else if (item.price != null && item.price! > 0) {
            // ShoppingListItem.price is already a line total, not a per-unit price.
            lineTotal = item.price! * modifier;
            unitPrice = qty > 0 ? lineTotal / qty : lineTotal;
          } else {
            final fallbackLine = 15000.0 * modifier;
            lineTotal = fallbackLine;
            unitPrice = qty > 0 ? lineTotal / qty : fallbackLine;
          }
          isEstimated = true;
        }
        chainTotal += lineTotal;

        itemBreakdowns.add(
          StoreItemPriceBreakdown(
            shoppingItemId: item.id,
            itemName: item.name,
            ingredientId: ingredientId,
            quantity: qty,
            unitPrice: unitPrice,
            totalPrice: lineTotal,
            isEstimated: isEstimated,
            matchedSkuId: matchedSku?.id,
            matchedSkuDisplayName: matchedSku?.displayName,
            brand:
                matchedSku?.brand ?? _detectBrandName(item.name, ingredientId),
            brandTier: matchedSku?.brandTier,
          ),
        );
      }

      if (chainTotal > highestStoreCost) {
        highestStoreCost = chainTotal;
      }

      storeBreakdowns.add(
        StoreBasketBreakdown(
          storeChain: chainId,
          storeDisplayName: chainName,
          storeType: chainType,
          totalCost: chainTotal,
          itemCount: unbought.length,
          matchedItemCount: matchedCount,
          itemBreakdowns: itemBreakdowns,
        ),
      );
    }

    storeBreakdowns.sort((a, b) => a.totalCost.compareTo(b.totalCost));

    final decoratedStores = storeBreakdowns.map((s) {
      final isCheapest = s == storeBreakdowns.first;
      final diff = highestStoreCost - s.totalCost;
      return StoreBasketBreakdown(
        storeChain: s.storeChain,
        storeDisplayName: s.storeDisplayName,
        storeType: s.storeType,
        totalCost: s.totalCost,
        itemCount: s.itemCount,
        matchedItemCount: s.matchedItemCount,
        itemBreakdowns: s.itemBreakdowns,
        isCheapestOneStop: isCheapest,
        savingsVsHighest: diff > 0 ? diff : 0.0,
      );
    }).toList();

    final cheapestChain = decoratedStores.isNotEmpty
        ? decoratedStores.first.storeChain
        : '';
    final cheapestStoreBreakdown = decoratedStores.firstOrNull;

    final brandSuggestions = <BrandTradeDownSuggestion>[];
    double totalBrandSavings = 0.0;

    if (cheapestStoreBreakdown != null) {
      for (final itemBreakdown in cheapestStoreBreakdown.itemBreakdowns) {
        final category = _resolveBrandCategory(itemBreakdown.ingredientId);
        if (category == null) continue;

        final detectedBrand =
            itemBreakdown.brand ??
            _detectBrandName(itemBreakdown.itemName, category);
        final tiers = brandTiersByCategory[category];
        if (tiers == null || tiers.isEmpty) continue;

        final currentMeta = tiers.firstWhere(
          (t) =>
              detectedBrand != null &&
              t['brand'].toString().toLowerCase().contains(
                detectedBrand.toLowerCase(),
              ),
          orElse: () => tiers.first,
        );
        final currentMultiplier = (currentMeta['multiplier'] as num).toDouble();

        for (final candidate in tiers) {
          final candMultiplier = (candidate['multiplier'] as num).toDouble();
          if (candMultiplier < currentMultiplier) {
            final suggestedBrand = candidate['brand'] as String;
            final suggestedTier = candidate['tier'] as String;
            final ratio = candMultiplier / currentMultiplier;
            final suggestedUnitPrice = itemBreakdown.unitPrice * ratio;
            final lineSavings =
                (itemBreakdown.unitPrice - suggestedUnitPrice) *
                itemBreakdown.quantity;

            if (lineSavings >= 500) {
              final savingsPct =
                  ((itemBreakdown.unitPrice - suggestedUnitPrice) /
                      itemBreakdown.unitPrice) *
                  100;
              brandSuggestions.add(
                BrandTradeDownSuggestion(
                  shoppingItemId: itemBreakdown.shoppingItemId,
                  itemName: itemBreakdown.itemName,
                  category: category,
                  currentBrand: detectedBrand ?? currentMeta['brand'] as String,
                  currentPrice: itemBreakdown.totalPrice,
                  suggestedBrand: suggestedBrand,
                  suggestedTier: suggestedTier,
                  suggestedSkuName:
                      '$suggestedBrand (${itemBreakdown.itemName})',
                  suggestedPrice: suggestedUnitPrice * itemBreakdown.quantity,
                  savingsAmount: lineSavings,
                  savingsPercent: savingsPct,
                ),
              );
              totalBrandSavings += lineSavings;
              break;
            }
          }
        }
      }
    }

    final originalEstimatedTotal = cheapestStoreBreakdown?.totalCost ?? 0.0;
    final optimizedWithBrandsTotal = originalEstimatedTotal - totalBrandSavings;

    SplitTripRoute? splitRoute;
    final fmcgItems = <String>[];
    double fmcgCost = 0.0;
    final freshItems = <String>[];
    double freshCost = 0.0;

    final indomaret = decoratedStores.firstWhere(
      (s) => s.storeChain == 'indomaret',
      orElse: () => decoratedStores.first,
    );
    final pasar = decoratedStores.firstWhere(
      (s) => s.storeChain == 'pasar_tradisional',
      orElse: () => decoratedStores.last,
    );

    for (final item in unbought) {
      final ingredientId = _resolveIngredientId(item);
      final isFresh = _isFreshMarketCommodity(ingredientId);

      if (isFresh) {
        freshItems.add(item.name);
        final breakdown = pasar.itemBreakdowns.firstWhere(
          (b) => b.shoppingItemId == item.id,
          orElse: () => pasar.itemBreakdowns.first,
        );
        freshCost += breakdown.totalPrice;
      } else {
        fmcgItems.add(item.name);
        final breakdown = indomaret.itemBreakdowns.firstWhere(
          (b) => b.shoppingItemId == item.id,
          orElse: () => indomaret.itemBreakdowns.first,
        );
        fmcgCost += breakdown.totalPrice;
      }
    }

    if (fmcgItems.isNotEmpty && freshItems.isNotEmpty) {
      final totalSplit = fmcgCost + freshCost;
      final bestSingle = cheapestStoreBreakdown?.totalCost ?? totalSplit;
      final splitSavings = bestSingle - totalSplit;

      if (splitSavings > 1000) {
        splitRoute = SplitTripRoute(
          primaryStoreChain: indomaret.storeChain,
          primaryStoreDisplayName: indomaret.storeDisplayName,
          primaryItems: fmcgItems,
          primaryCost: fmcgCost,
          secondaryStoreChain: pasar.storeChain,
          secondaryStoreDisplayName: pasar.storeDisplayName,
          secondaryItems: freshItems,
          secondaryCost: freshCost,
          totalSplitCost: totalSplit,
          savingsVsBestSingleStore: splitSavings,
        );
      }
    }

    return BasketOptimizationResult(
      region: effectiveRegion,
      currency: currency,
      originalEstimatedTotal: originalEstimatedTotal,
      storeComparisons: decoratedStores,
      cheapestStoreChain: cheapestChain,
      brandTradeDowns: brandSuggestions,
      optimizedWithBrandsTotal: optimizedWithBrandsTotal,
      maxBrandSavings: totalBrandSavings,
      splitTripRoute: splitRoute,
      isPlusUnlocked: isPlusUser,
    );
  }

  String _resolveIngredientId(ShoppingListItem item) {
    if (item.ingredientId != null && item.ingredientId!.isNotEmpty) {
      return item.ingredientId!;
    }
    return PantryIngredientIds.localFromDisplayName(item.name);
  }

  String? _resolveBrandCategory(String ingredientId) {
    final lower = ingredientId.toLowerCase();
    if (lower.contains('oil') || lower.contains('minyak')) return 'cooking_oil';
    if (lower.contains('milk') || lower.contains('susu')) return 'dairy_milk';
    if (lower.contains('soy') || lower.contains('kecap')) {
      return 'sweet_soy_sauce';
    }
    if (lower.contains('rice') || lower.contains('beras')) return 'rice';
    if (lower.contains('flour') || lower.contains('terigu')) {
      return 'wheat_flour';
    }
    if (lower.contains('noodle') ||
        lower.contains('mie') ||
        lower.contains('mi')) {
      return 'instant_noodles';
    }
    return null;
  }

  String? _detectBrandName(String rawText, String categoryOrIngredient) {
    final category =
        _resolveBrandCategory(categoryOrIngredient) ?? categoryOrIngredient;
    return FmcgBrandIntelligenceService.detectBrand(rawText, category);
  }

  ProductSku? _findSkuForChain({
    required String ingredientId,
    required String itemName,
    required String chain,
    required String region,
    required List<ProductSku> knownSkus,
  }) {
    final lowerName = itemName.toLowerCase();

    for (final sku in knownSkus) {
      if (sku.ingredientId == ingredientId ||
          lowerName.contains(sku.name.toLowerCase())) {
        if (sku.pricingMatrix[region]?.containsKey(chain) == true ||
            sku.storePosAliases.containsKey(chain)) {
          return sku;
        }
      }
    }
    return null;
  }

  bool _isFreshMarketCommodity(String ingredientId) {
    final lower = ingredientId.toLowerCase();
    return lower.contains('shallot') ||
        lower.contains('garlic') ||
        lower.contains('chili') ||
        lower.contains('cabbage') ||
        lower.contains('spinach') ||
        lower.contains('tomato') ||
        lower.contains('chicken') ||
        lower.contains('egg') ||
        lower.contains('sayur') ||
        lower.contains('bawang') ||
        lower.contains('cabai') ||
        lower.contains('ayam') ||
        lower.contains('ikan');
  }

  double _storeTypePriceModifier(
    String chainId,
    String storeType,
    String ingredientId,
  ) {
    final isFresh = _isFreshMarketCommodity(ingredientId);

    if (chainId == 'pasar_tradisional' || storeType == 'traditional_market') {
      return isFresh ? 0.82 : 1.02;
    }
    if (chainId == 'super_indo') {
      return isFresh ? 0.92 : 0.98;
    }
    if (chainId == 'indomaret') {
      return isFresh ? 1.10 : 0.99;
    }
    if (chainId == 'alfamart') {
      return isFresh ? 1.10 : 1.01;
    }
    return 1.0;
  }
}
