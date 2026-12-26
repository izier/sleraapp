import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/services/pantry_ingredient.dart';
import 'package:slera/features/shopping/domain/services/commodity_proxy_registry.dart';
import 'package:slera/features/shopping/domain/services/ingredient_cost_resolver.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/shared/utils/ingredient_analyzer.dart';

void main() {
  group('PantryIngredientIds unit & modifier stripping', () {
    test('strips Indonesian unit prefixes and prep modifiers for Gulai Ayam Jengkol', () {
      expect(PantryIngredientIds.localFromDisplayName('Bh jengkol'), 'jengkol');
      expect(
        PantryIngredientIds.localFromDisplayName('Santan kekentalan sedang'),
        'coconut_milk',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('Santan encer'),
        'coconut_milk',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('Cabe merah halus'),
        'red_chili',
      );
      expect(PantryIngredientIds.localFromDisplayName('Btr kemiri'), 'candlenut');
      expect(PantryIngredientIds.localFromDisplayName('Bh pala'), 'nutmeg');
      expect(PantryIngredientIds.localFromDisplayName('Bh kapulaga'), 'cardamom');
      expect(
        PantryIngredientIds.localFromDisplayName('Bh bunga lawang'),
        'star_anise',
      );
    });

    test('maps coriander and apple via CommodityProxyRegistry', () {
      expect(
        CommodityProxyRegistry.findProxy('coriander')?.targetIngredientId,
        'coriander_seed',
      );
      expect(
        CommodityProxyRegistry.findProxy('apple')?.targetIngredientId,
        'malang_apple',
      );
    });

    test('categorizes Apel as Produce', () {
      final result = IngredientAnalyzer.analyze('Apel');
      expect(result.category, 'Produce');
    });

    test('prices small spices with realistic piece weights', () {
      final nutmegIndex = RegionalPriceIndex(
        id: 'id_dki_jakarta_nutmeg',
        ingredientId: 'nutmeg',
        region: 'id_dki_jakarta',
        city: 'jakarta',
        storeType: 'traditional_market',
        unit: 'kg',
        averagePrice: 120000,
        minPrice: 95000,
        maxPrice: 150000,
        currency: 'IDR',
        confidence: 'high',
        sampleCount: 0,
        updatedAt: DateTime(2026, 9, 22),
      );
      final resolution = IngredientCostResolver.fromRegionalIndex(
        itemId: 'pala',
        itemName: 'Bh pala',
        quantity: 0.125,
        unit: 'bh',
        index: nutmegIndex,
      );
      expect(resolution, isNotNull);
      // 0.125 * 5g = 0.625g of Rp120,000/kg = Rp75 (not 15g = Rp1,800)
      expect(resolution!.estimatedPrice, closeTo(75.0, 1.0));
    });
  });
}
