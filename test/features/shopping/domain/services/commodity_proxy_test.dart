import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/services/commodity_proxy_registry.dart';
import 'package:slera/features/shopping/domain/services/ingredient_cost_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CommodityProxyRegistry & Unreferenced Ingredient Fallback', () {
    test('identifies proxy for known meat, poultry, and fish cuts', () {
      final beefShank = CommodityProxyRegistry.findProxy('beef_shank');
      expect(beefShank, isNotNull);
      expect(beefShank!.targetIngredientId, 'beef');
      expect(beefShank.priceMultiplier, 0.95);

      final tenderloin = CommodityProxyRegistry.findProxy('beef_tenderloin');
      expect(tenderloin, isNotNull);
      expect(tenderloin!.targetIngredientId, 'beef');
      expect(tenderloin.priceMultiplier, 1.45);

      final chickenWing = CommodityProxyRegistry.findProxy('chicken_wing');
      expect(chickenWing, isNotNull);
      expect(chickenWing!.targetIngredientId, 'chicken');

      final snapper = CommodityProxyRegistry.findProxy('snapper');
      expect(snapper, isNotNull);
      expect(snapper!.targetIngredientId, 'fish');
      expect(snapper.priceMultiplier, 1.35);

      final tofu = CommodityProxyRegistry.findProxy('tofu');
      expect(tofu, isNotNull);
      expect(tofu!.targetIngredientId, 'white_tofu');
      expect(tofu.priceMultiplier, 1.0);

      final rice = CommodityProxyRegistry.findProxy('rice');
      expect(rice, isNotNull);
      expect(rice!.targetIngredientId, 'white_rice');
      expect(rice.priceMultiplier, 1.0);

      final flour = CommodityProxyRegistry.findProxy('flour');
      expect(flour, isNotNull);
      expect(flour!.targetIngredientId, 'wheat_flour');

      final fish = CommodityProxyRegistry.findProxy('fish');
      expect(fish, isNotNull);
      expect(fish!.targetIngredientId, 'mackerel_tuna');
    });

    test('returns null for unmapped niche or unknown ingredients', () {
      expect(CommodityProxyRegistry.findProxy('saffron'), isNull);
      expect(CommodityProxyRegistry.findProxy('truffle_oil'), isNull);
    });

    test('resolves ingredient cost from parent commodity with multiplier', () {
      // Mock parent beef index: Rp 140.000 / kg
      const parentBeefIndex = RegionalPriceIndex(
        id: 'id_dki_jakarta_south_jakarta_beef',
        ingredientId: 'beef',
        ingredient: 'Daging Sapi',
        region: 'id_dki_jakarta',
        city: 'south_jakarta',
        averagePrice: 140000,
        minPrice: 130000,
        maxPrice: 155000,
        unit: 'kg',
        currency: 'IDR',
        sampleCount: 8,
        confidence: 'high',
      );

      // Recipe calls for 500g Daging Sengkel (beef_shank, multiplier 0.95)
      final proxy = CommodityProxyRegistry.findProxy('beef_shank')!;
      final resolution = IngredientCostResolver.fromProxyCommodityIndex(
        itemId: 'item_beef_shank',
        itemName: 'Daging Sengkel',
        quantity: 500,
        unit: 'g',
        parentIndex: parentBeefIndex,
        priceMultiplier: proxy.priceMultiplier,
        confidenceDiscount: proxy.confidenceDiscount,
      );

      expect(resolution, isNotNull);
      expect(resolution!.source, IngredientCostSource.proxyCommodityIndex);
      expect(resolution.requiresReview, true);

      // 140,000 * 0.95 = 133,000 / kg -> 500g = 66,500
      expect(resolution.estimatedPrice, 66500);
      expect(resolution.minPrice, 130000 * 0.95 * 0.5); // 61,750
      expect(resolution.maxPrice, 155000 * 0.95 * 0.5); // 73,625
      expect(resolution.confidence, lessThan(0.85)); // Discounted confidence
    });

    test('converts proxy commodity resolution to shopping estimate', () {
      const parentChickenIndex = RegionalPriceIndex(
        id: 'id_dki_jakarta_south_jakarta_chicken',
        ingredientId: 'chicken',
        ingredient: 'Daging Ayam',
        region: 'id_dki_jakarta',
        city: 'south_jakarta',
        averagePrice: 42000,
        minPrice: 38000,
        maxPrice: 46000,
        unit: 'kg',
        currency: 'IDR',
        sampleCount: 10,
        confidence: 'high',
      );

      // Recipe calls for 1 kg chicken_wing (multiplier 0.95)
      final proxy = CommodityProxyRegistry.findProxy('chicken_wing')!;
      final resolution = IngredientCostResolver.fromProxyCommodityIndex(
        itemId: 'item_chicken_wing',
        itemName: 'Sayap Ayam',
        quantity: 1,
        unit: 'kg',
        parentIndex: parentChickenIndex,
        priceMultiplier: proxy.priceMultiplier,
      );

      final estimate = resolution!.toShoppingEstimate();
      expect(estimate.source, 'proxy_commodity_index');
      expect(estimate.requiresReview, true);
      expect(estimate.estimatedPrice, 42000 * 0.95);
    });

    test('identifies proxies for western recipe items and produce varieties', () {
      final filetMignon = CommodityProxyRegistry.findProxy('filet_mignon');
      expect(filetMignon, isNotNull);
      expect(filetMignon!.targetIngredientId, 'beef');
      expect(filetMignon.priceMultiplier, 1.45);

      final yukon = CommodityProxyRegistry.findProxy('yukon_gold_potatoes');
      expect(yukon, isNotNull);
      expect(yukon!.targetIngredientId, 'potato');
      expect(yukon.priceMultiplier, 1.15);

      final potatoes = CommodityProxyRegistry.findProxy('potatoes');
      expect(potatoes, isNotNull);
      expect(potatoes!.targetIngredientId, 'potato');

      final whiteOnion = CommodityProxyRegistry.findProxy('white_onion');
      expect(whiteOnion, isNotNull);
      expect(whiteOnion!.targetIngredientId, 'shallot_onion');
      expect(whiteOnion.priceMultiplier, 1.05);

      final vineTomato = CommodityProxyRegistry.findProxy('vine_tomato');
      expect(vineTomato, isNotNull);
      expect(vineTomato!.targetIngredientId, 'tomato');
      expect(vineTomato.priceMultiplier, 1.20);

      final sweetPeppers = CommodityProxyRegistry.findProxy('sweet_peppers');
      expect(sweetPeppers, isNotNull);
      expect(sweetPeppers!.targetIngredientId, 'bell_pepper');

      final smallSweetPeppers = CommodityProxyRegistry.findProxy('small_sweet_peppers');
      expect(smallSweetPeppers, isNotNull);
      expect(smallSweetPeppers!.targetIngredientId, 'bell_pepper');

      final bbqSauce = CommodityProxyRegistry.findProxy('bbq_sauce');
      expect(bbqSauce, isNotNull);
      expect(bbqSauce!.targetIngredientId, 'chili_sauce');
      expect(bbqSauce.priceMultiplier, 1.35);

      final barbecueSauce = CommodityProxyRegistry.findProxy('barbecue_sauce');
      expect(barbecueSauce, isNotNull);
      expect(barbecueSauce!.targetIngredientId, 'chili_sauce');
    });

    test('resolves nominal seasoning cost for "to taste" / "secukupnya" without rejecting', () {
      const saltIndex = RegionalPriceIndex(
        id: 'id_dki_jakarta_salt_table',
        ingredientId: 'salt_table',
        ingredient: 'Garam Dapur',
        region: 'id_dki_jakarta',
        city: 'jakarta',
        averagePrice: 12000, // Rp 12,000 / kg
        minPrice: 10000,
        maxPrice: 15000,
        unit: 'kg',
        currency: 'IDR',
        sampleCount: 15,
        confidence: 'high',
      );

      final resolution = IngredientCostResolver.fromRegionalIndex(
        itemId: 'item_salt',
        itemName: 'Salt and pepper to taste',
        quantity: 1,
        unit: 'to taste',
        index: saltIndex,
      );

      expect(resolution, isNotNull);
      expect(resolution!.conversionKind, 'as_needed_nominal');
      // 12000 * 0.01 = 120 IDR
      expect(resolution.estimatedPrice, 120);
      expect(resolution.minPrice, 100);
      expect(resolution.maxPrice, 150);

      // Also Indonesian 'secukupnya'
      final resolutionSecukupnya = IngredientCostResolver.fromRegionalIndex(
        itemId: 'item_salt',
        itemName: 'Garam secukupnya',
        quantity: 1,
        unit: 'secukupnya',
        index: saltIndex,
      );
      expect(resolutionSecukupnya, isNotNull);
      expect(resolutionSecukupnya!.estimatedPrice, 120);
    });
  });
}
