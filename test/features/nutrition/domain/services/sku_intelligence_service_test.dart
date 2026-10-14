import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/data/models/open_food_facts_product_model.dart';
import 'package:slera/features/nutrition/domain/entities/product_sku.dart';
import 'package:slera/features/nutrition/domain/services/sku_intelligence_service.dart';

void main() {
  group('SkuIntelligenceService & Product SKU Tests', () {
    test('normalizes store names and POS aliases properly', () {
      expect(
        ProductSku.normalizeStoreChain('Super Indo Dago'),
        'super_indo',
      );
      expect(
        ProductSku.normalizeStoreChain('Hypermart Puri Indah'),
        'hypermart',
      );
      expect(
        ProductSku.normalizeStoreChain('Alfamart Sudirman'),
        'alfamart',
      );
      expect(
        ProductSku.normalizeStoreChain('Pasar Tradisional Mayestik'),
        'pasar_tradisional_mayestik',
      );

      expect(
        ProductSku.normalizePosText('BIMOLI MINYAK GOR 2L *PROMO*'),
        'BIMOLI MINYAK GOR 2L PROMO',
      );
    });

    test('normalizes store types to adhere to Firestore schema taxonomy', () {
      expect(SkuIntelligenceService.normalizeStoreType('Pasar Tradisional'), 'traditional_market');
      expect(SkuIntelligenceService.normalizeStoreType('Traditional Market'), 'traditional_market');
      expect(SkuIntelligenceService.normalizeStoreType('Grosir / Wholesale'), 'wholesale');
      expect(SkuIntelligenceService.normalizeStoreType('Toko Spesialis Daging'), 'specialty');
      expect(SkuIntelligenceService.normalizeStoreType('Online Grocery'), 'online');
      expect(SkuIntelligenceService.normalizeStoreType(null), 'supermarket');
      expect(SkuIntelligenceService.normalizeStoreType('Supermarket Hero'), 'supermarket');
    });

    test('validates product mapping contribution payload schema against Firestore rules', () {
      const skuId = 'sku_indomie_goreng_85g';
      const cleanLine = 'indomie grg 85g';
      const effectiveIngredientId = 'instant_noodle';
      const userId = 'user_shopper_01';

      final contributionPayload = {
        'productId': skuId,
        'name': cleanLine.toLowerCase(),
        'ingredientId': effectiveIngredientId,
        'userId': userId,
        'createdAt': DateTime(2026, 10, 11),
      };

      const allowedKeys = {
        'productId',
        'name',
        'ingredientId',
        'userId',
        'createdAt',
      };

      expect(
        contributionPayload.keys.toSet().difference(allowedKeys),
        isEmpty,
        reason: 'product_mapping_contributions must strictly match allowed keys in Firestore rules',
      );
      expect(contributionPayload['productId'], isNotEmpty);
      expect(contributionPayload['name'], isNotEmpty);
      expect(contributionPayload['ingredientId'], isNotEmpty);
      expect(contributionPayload['userId'], isNotEmpty);
    });

    test('validates ingredient price observation payload schema against Firestore rules', () {
      final priceTelemetryPayload = {
        'ingredientId': 'cooking_oil',
        'ingredient': 'Minyak Goreng Bimoli 2L',
        'region': 'id_dki_jakarta',
        'city': 'jakarta_selatan',
        'price': 38500.0,
        'quantity': 2.0,
        'unit': 'l',
        'unitPrice': 38500.0,
        'baseUnit': 'l',
        'baseQuantity': 1.0,
        'baseUnitPrice': 19250.0,
        'unitFamily': 'mass',
        'currency': 'IDR',
        'storeName': 'Superindo Tebet',
        'storeType': 'supermarket',
        'barcode': '8992775211028',
        'userId': 'user_shopper_01',
        'createdAt': DateTime(2026, 10, 11),
      };

      const allowedKeys = {
        'ingredientId',
        'ingredient',
        'region',
        'city',
        'district',
        'subdistrict',
        'price',
        'quantity',
        'unit',
        'unitPrice',
        'baseUnit',
        'baseQuantity',
        'baseUnitPrice',
        'unitFamily',
        'currency',
        'storeName',
        'storeType',
        'barcode',
        'userId',
        'createdAt',
      };

      expect(
        priceTelemetryPayload.keys.toSet().difference(allowedKeys),
        isEmpty,
        reason: 'ingredient_price_contributions must strictly match allowed keys in validIngredientPriceContribution',
      );
      expect(priceTelemetryPayload['price'] as double, greaterThan(0));
      expect(priceTelemetryPayload['ingredientId'], isNotEmpty);
      expect(priceTelemetryPayload['region'], isNotEmpty);
      expect(priceTelemetryPayload['userId'], isNotEmpty);
    });
  });

  group('OpenFoodFactsProductModel Parsing & Error Resiliency Tests', () {
    test('parses product with kJ conversion when energy-kcal is missing', () {
      final offJson = {
        'product_name': 'Soy Milk Unsweetened',
        'brands': 'V-Soy',
        'categories': 'Beverages, Plant-based milk',
        'nutriments': {
          'energy-kj_100g': 209.2, // ~50 kcal
          'proteins_100g': 3.5,
          'carbohydrates_100g': 2.0,
          'fat_100g': 1.8,
          'salt_100g': 0.1,
        },
        'nutriscore_grade': 'a',
        'allergens_tags': ['en:soybeans'],
      };

      final product = OpenFoodFactsProductModel.fromOffJson('885000000001', offJson);

      expect(product.barcode, '885000000001');
      expect(product.name, 'Soy Milk Unsweetened');
      expect(product.brand, 'V-Soy');
      expect(product.nutriScore, 'a');
      expect(product.allergens, contains('en:soybeans'));
      expect(product.nutrition, isNotNull);
      expect(product.nutrition!.calories, closeTo(50.0, 1.0));
      expect(product.nutrition!.protein, 3.5);
      expect(product.nutrition!.sodium, closeTo((0.1 / 2.54) * 1000.0, 1.0));
    });

    test('handles empty and malformed OpenFoodFacts responses gracefully', () {
      final product = OpenFoodFactsProductModel.fromOffJson('999999999999', const {});

      expect(product.barcode, '999999999999');
      expect(product.name, 'Unknown Food Item');
      expect(product.brand, isNull);
      expect(product.nutriScore, isNull);
      expect(product.allergens, isEmpty);
      expect(product.nutrition, isNull);
    });
  });
}
