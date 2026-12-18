import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/services/commodity_proxy_registry.dart';
import 'package:slera/features/shopping/domain/services/ingredient_cost_resolver.dart';
import 'package:slera/shared/utils/unit_converter.dart';

void main() {
  group('National pricing unit and proxy regressions', () {
    test('UnitConverter.unitFamily normalizes plural and serving units', () {
      expect(UnitConverter.unitFamily('cloves'), 'count');
      expect(UnitConverter.unitFamily('plates'), 'count');
      expect(UnitConverter.unitFamily('cups'), 'volume');
      expect(UnitConverter.unitFamily('grams'), 'mass');
    });

    test('resolves 2 cloves of garlic against kg national index using referenceGrams', () {
      final garlicIndex = RegionalPriceIndex(
        id: 'id_dki_jakarta_garlic',
        ingredientId: 'garlic',
        region: 'id_dki_jakarta',
        currency: 'IDR',
        unit: 'kg',
        averagePrice: 42000,
        minPrice: 36000,
        maxPrice: 48000,
        referenceGrams: 5,
        updatedAt: DateTime.now(),
      );

      final resolution = IngredientCostResolver.fromRegionalIndex(
        itemId: 'garlic_item',
        itemName: 'garlic',
        quantity: 2,
        unit: 'cloves',
        index: garlicIndex,
      );

      expect(resolution, isNotNull);
      // 2 cloves * 5g = 10g = 0.01 kg * Rp42,000 = Rp420
      expect(resolution!.estimatedPrice, closeTo(420.0, 0.01));
    });

    test('resolves cooked_rice and chicken_tenderloins via CommodityProxyRegistry', () {
      final riceProxy = CommodityProxyRegistry.findProxy('cooked_rice');
      expect(riceProxy, isNotNull);
      expect(riceProxy!.targetIngredientId, 'white_rice');

      final tenderProxy = CommodityProxyRegistry.findProxy('chicken_tenderloins');
      expect(tenderProxy, isNotNull);
      expect(tenderProxy!.targetIngredientId, 'chicken_breast');

      final whiteRiceIndex = RegionalPriceIndex(
        id: 'id_dki_jakarta_white_rice',
        ingredientId: 'white_rice',
        region: 'id_dki_jakarta',
        currency: 'IDR',
        unit: 'kg',
        averagePrice: 15000,
        minPrice: 14000,
        maxPrice: 16000,
        updatedAt: DateTime.now(),
      );

      final cookedRiceCost = IngredientCostResolver.fromProxyCommodityIndex(
        itemId: 'rice_item',
        itemName: 'cooked rice',
        quantity: 2,
        unit: 'plates',
        parentIndex: whiteRiceIndex,
        priceMultiplier: riceProxy.priceMultiplier,
      );

      expect(cookedRiceCost, isNotNull);
      expect(cookedRiceCost!.estimatedPrice, greaterThan(0));
    });
  });
}
