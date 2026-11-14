/// Item-level price breakdown within a specific store chain.
class StoreItemPriceBreakdown {
  const StoreItemPriceBreakdown({
    required this.shoppingItemId,
    required this.itemName,
    required this.ingredientId,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.isEstimated,
    this.matchedSkuId,
    this.matchedSkuDisplayName,
    this.brand,
    this.brandTier,
  });

  final String shoppingItemId;
  final String itemName;
  final String ingredientId;
  final double quantity;
  final double unitPrice;
  final double totalPrice;
  final bool isEstimated;
  final String? matchedSkuId;
  final String? matchedSkuDisplayName;
  final String? brand;
  final String? brandTier;
}

/// Store-level basket cost breakdown across recognized retail chains.
class StoreBasketBreakdown {
  const StoreBasketBreakdown({
    required this.storeChain,
    required this.storeDisplayName,
    required this.storeType,
    required this.totalCost,
    required this.itemCount,
    required this.matchedItemCount,
    required this.itemBreakdowns,
    this.isCheapestOneStop = false,
    this.savingsVsHighest = 0.0,
  });

  final String
  storeChain; // e.g. 'indomaret', 'alfamart', 'super_indo', 'pasar_tradisional'
  final String
  storeDisplayName; // e.g. 'Indomaret', 'Alfamart', 'Super Indo', 'Pasar Tradisional'
  final String storeType; // 'supermarket', 'traditional_market', etc.
  final double totalCost;
  final int itemCount;
  final int matchedItemCount;
  final List<StoreItemPriceBreakdown> itemBreakdowns;
  final bool isCheapestOneStop;
  final double savingsVsHighest;

  double get coveragePercent =>
      itemCount > 0 ? (matchedItemCount / itemCount) * 100 : 0.0;
}

/// Trade-down substitution opportunity for an item in the shopping basket.
class BrandTradeDownSuggestion {
  const BrandTradeDownSuggestion({
    required this.shoppingItemId,
    required this.itemName,
    required this.category,
    required this.currentBrand,
    required this.currentPrice,
    required this.suggestedBrand,
    required this.suggestedTier, // 'popular', 'value', 'private_label', 'subsidized'
    required this.suggestedSkuName,
    required this.suggestedPrice,
    required this.savingsAmount,
    required this.savingsPercent,
    this.suggestedSkuId,
  });

  final String shoppingItemId;
  final String itemName;
  final String category;
  final String currentBrand;
  final double currentPrice;
  final String suggestedBrand;
  final String suggestedTier;
  final String suggestedSkuName;
  final double suggestedPrice;
  final double savingsAmount;
  final double savingsPercent;
  final String? suggestedSkuId;
}

/// Meso-level split shopping trip recommendation combining modern trade and traditional market.
class SplitTripRoute {
  const SplitTripRoute({
    required this.primaryStoreChain,
    required this.primaryStoreDisplayName,
    required this.primaryItems,
    required this.primaryCost,
    required this.secondaryStoreChain,
    required this.secondaryStoreDisplayName,
    required this.secondaryItems,
    required this.secondaryCost,
    required this.totalSplitCost,
    required this.savingsVsBestSingleStore,
  });

  final String primaryStoreChain;
  final String primaryStoreDisplayName;
  final List<String> primaryItems;
  final double primaryCost;

  final String secondaryStoreChain;
  final String secondaryStoreDisplayName;
  final List<String> secondaryItems;
  final double secondaryCost;

  final double totalSplitCost;
  final double savingsVsBestSingleStore;
}

/// Comprehensive result of optimizing a user's active shopping basket across stores and brands.
class BasketOptimizationResult {
  const BasketOptimizationResult({
    required this.region,
    required this.currency,
    required this.originalEstimatedTotal,
    required this.storeComparisons,
    required this.cheapestStoreChain,
    required this.brandTradeDowns,
    required this.optimizedWithBrandsTotal,
    required this.maxBrandSavings,
    this.splitTripRoute,
    this.isPlusUnlocked = false,
  });

  final String region;
  final String currency;
  final double originalEstimatedTotal;
  final List<StoreBasketBreakdown> storeComparisons;
  final String cheapestStoreChain;
  final List<BrandTradeDownSuggestion> brandTradeDowns;
  final double optimizedWithBrandsTotal;
  final double maxBrandSavings;
  final SplitTripRoute? splitTripRoute;
  final bool isPlusUnlocked;

  StoreBasketBreakdown? get cheapestStore {
    try {
      return storeComparisons.firstWhere(
        (s) => s.storeChain == cheapestStoreChain,
      );
    } catch (_) {
      return storeComparisons.firstOrNull;
    }
  }

  bool get hasBrandSavings => maxBrandSavings > 0;
  bool get hasSplitTripSavings =>
      splitTripRoute != null && splitTripRoute!.savingsVsBestSingleStore > 0;
}
