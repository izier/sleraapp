import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/domain/entities/product_sku.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/domain/services/basket_optimization_service.dart';

void main() {
  late BasketOptimizationService service;

  setUp(() {
    service = const BasketOptimizationService();
  });

  group('BasketOptimizationService Tests', () {
    test('returns empty result when shopping list is empty or all checked', () {
      final result = service.optimizeBasket(
        items: const [
          ShoppingListItem(
            id: 'item_1',
            name: 'Beras',
            quantity: '1 kg',
            category: 'Grains',
            isChecked: true,
            pantrySynced: false,
            createdAt: 1000,
          ),
        ],
        region: 'id_dki_jakarta',
      );

      expect(result.originalEstimatedTotal, 0.0);
      expect(result.storeComparisons, isEmpty);
      expect(result.cheapestStoreChain, isEmpty);
      expect(result.brandTradeDowns, isEmpty);
    });

    test('evaluates multi-store basket prices and identifies cheapest one-stop store', () {
      final knownSkus = [
        const ProductSku(
          id: 'bimoli_special_2l',
          productId: 'bimoli_special_2l',
          displayName: 'Bimoli Special Minyak Goreng 2L',
          name: 'bimoli special minyak goreng 2l',
          brand: 'Bimoli Special',
          brandTier: 'premium',
          ingredientId: 'cooking_oil',
          pricingMatrix: {
            'id_dki_jakarta': {
              'indomaret': SkuPriceObservation(lastPrice: 38500),
              'alfamart': SkuPriceObservation(lastPrice: 39500),
              'super_indo': SkuPriceObservation(lastPrice: 37500),
            },
          },
        ),
      ];

      const items = [
        ShoppingListItem(
          id: 'item_oil',
          name: 'Bimoli Special Minyak Goreng 2L',
          quantity: '1',
          quantityValue: 1.0,
          category: 'Oils',
          ingredientId: 'cooking_oil',
          isChecked: false,
          pantrySynced: false,
          createdAt: 1000,
        ),
      ];

      final result = service.optimizeBasket(
        items: items,
        region: 'id_dki_jakarta',
        knownSkus: knownSkus,
        isPlusUser: true,
      );

      expect(result.storeComparisons, isNotEmpty);
      expect(result.cheapestStore, isNotNull);
      expect(result.cheapestStoreChain, isNotEmpty);
      expect(result.cheapestStore!.totalCost, greaterThan(0));
      expect(result.isPlusUnlocked, isTrue);
    });

    test('generates brand trade-down suggestions for premium items', () {
      const items = [
        ShoppingListItem(
          id: 'item_oil',
          name: 'Minyak Goreng Bimoli Special 2L',
          quantity: '1',
          quantityValue: 1.0,
          category: 'Oils',
          ingredientId: 'cooking_oil',
          price: 40000,
          isChecked: false,
          pantrySynced: false,
          createdAt: 1000,
        ),
        ShoppingListItem(
          id: 'item_soy',
          name: 'Kecap Manis Bango 520ml',
          quantity: '1',
          quantityValue: 1.0,
          category: 'Condiments',
          ingredientId: 'sweet_soy_sauce',
          price: 26000,
          isChecked: false,
          pantrySynced: false,
          createdAt: 1000,
        ),
      ];

      final result = service.optimizeBasket(
        items: items,
        region: 'id_dki_jakarta',
      );

      expect(result.hasBrandSavings, isTrue);
      expect(result.brandTradeDowns, isNotEmpty);

      final oilSuggestion = result.brandTradeDowns.firstWhere(
        (s) => s.category == 'cooking_oil',
      );
      expect(oilSuggestion.currentBrand, contains('Bimoli'));
      expect(oilSuggestion.savingsAmount, greaterThan(0));
      expect(oilSuggestion.savingsPercent, greaterThan(0));
      expect(result.optimizedWithBrandsTotal, lessThan(result.originalEstimatedTotal));
    });

    test('computes meso split-trip route combining minimarket and traditional market', () {
      const items = [
        ShoppingListItem(
          id: 'item_oil',
          name: 'Minyak Goreng 2L',
          quantity: '1',
          quantityValue: 1.0,
          category: 'Oils',
          ingredientId: 'cooking_oil',
          price: 38000,
          isChecked: false,
          pantrySynced: false,
          createdAt: 1000,
        ),
        ShoppingListItem(
          id: 'item_shallot',
          name: 'Bawang Merah 500g',
          quantity: '1',
          quantityValue: 1.0,
          category: 'Vegetables',
          ingredientId: 'shallot',
          price: 25000,
          isChecked: false,
          pantrySynced: false,
          createdAt: 1000,
        ),
      ];

      final result = service.optimizeBasket(
        items: items,
        region: 'id_dki_jakarta',
      );

      expect(result.splitTripRoute, isNotNull);
      final split = result.splitTripRoute!;
      expect(split.primaryStoreChain, 'indomaret');
      expect(split.secondaryStoreChain, 'pasar_tradisional');
      expect(split.primaryItems, contains('Minyak Goreng 2L'));
      expect(split.secondaryItems, contains('Bawang Merah 500g'));
      expect(split.savingsVsBestSingleStore, greaterThan(0));
    });

    test('does not multiply line-total item.price by gram quantity (500 g beef)', () {
      const items = [
        ShoppingListItem(
          id: 'item_beef',
          name: 'Daging Sapi',
          quantity: '500 g',
          quantityValue: 500.0,
          quantityUnit: 'g',
          category: 'Meat',
          ingredientId: 'beef_unknown_fallback',
          price: 60000,
          isChecked: false,
          pantrySynced: false,
          createdAt: 1000,
        ),
      ];
      final result = service.optimizeBasket(
        items: items,
        region: 'id_dki_jakarta',
      );
      expect(result.cheapestStore, isNotNull);
      expect(result.cheapestStore!.totalCost, lessThan(100000));
    });
  });
}
