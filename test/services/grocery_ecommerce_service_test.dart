import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/services/grocery/grocery_ecommerce_service.dart';

void main() {
  group('GroceryEcommerceService Unit Tests', () {
    late GroceryEcommerceService service;

    setUp(() {
      service = const GroceryEcommerceService();
    });

    test('generates formatted cart text', () {
      final items = [
        ShoppingListItem(
          id: '1',
          name: 'Garlic',
          quantity: '3 cloves',
          quantityValue: 3,
          quantityUnit: 'cloves',
          category: 'Produce',
          isChecked: false,
          pantrySynced: false,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
        ShoppingListItem(
          id: '2',
          name: 'Chicken Breast',
          quantity: '500 g',
          quantityValue: 500,
          quantityUnit: 'g',
          category: 'Meat',
          isChecked: false,
          pantrySynced: false,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      ];

      final text = service.generateCartText(items);
      expect(text, contains('Slera Kitchen Grocery Export:'));
      expect(text, contains('• 3.0 cloves Garlic'));
      expect(text, contains('• 500.0 g Chicken Breast'));
    });

    test('generates platform search URLs correctly', () {
      final sayurboxUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.sayurbox,
        'Bawang Putih',
      );
      expect(sayurboxUrl, contains('sayurbox.com/search?q=Bawang%20Putih'));

      final astroUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.astro,
        'Milk',
      );
      expect(astroUrl, contains('astro.co.id/search?q=Milk'));

      final tokopediaUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.tokopedia,
        'Eggs',
      );
      expect(tokopediaUrl, contains('tokopedia.com/search?st=product&q=Eggs'));

      final walmartUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.walmart,
        'Eggs',
      );
      expect(walmartUrl, contains('walmart.com/search?q=Eggs'));

      expect(
        service.generatePlatformSearchUrl(GroceryEcommercePlatform.tesco, 'Eggs'),
        'https://www.tesco.com/groceries/en-GB/search?query=Eggs',
      );
      expect(
        service.generatePlatformSearchUrl(GroceryEcommercePlatform.amazonUk, 'Eggs'),
        'https://www.amazon.co.uk/s?k=Eggs&i=amazonfresh',
      );
      expect(
        service.generatePlatformSearchUrl(GroceryEcommercePlatform.carrefour, 'Eggs'),
        'https://www.carrefour.fr/s?q=Eggs',
      );
      expect(
        service.generatePlatformSearchUrl(GroceryEcommercePlatform.amazonEu, 'Eggs'),
        'https://www.amazon.de/s?k=Eggs&i=grocery',
      );
      expect(
        service.generatePlatformSearchUrl(GroceryEcommercePlatform.woolworths, 'Eggs'),
        'https://www.woolworths.com.au/shop/search/products?searchTerm=Eggs',
      );
      expect(
        service.generatePlatformSearchUrl(GroceryEcommercePlatform.coles, 'Eggs'),
        'https://www.coles.com.au/search/products?q=Eggs',
      );
    });

    test('platformsForRegion returns localized storefronts by region', () {
      expect(
        GroceryEcommerceService.platformsForRegion(region: 'Indonesia'),
        containsAllInOrder([
          GroceryEcommercePlatform.sayurbox,
          GroceryEcommercePlatform.astro,
          GroceryEcommercePlatform.tokopedia,
          GroceryEcommercePlatform.shopee,
          GroceryEcommercePlatform.whatsapp,
        ]),
      );

      final usPlatforms = GroceryEcommerceService.platformsForRegion(
        region: 'USA',
      );
      expect(
        usPlatforms,
        containsAllInOrder([
          GroceryEcommercePlatform.instacart,
          GroceryEcommercePlatform.amazonFresh,
          GroceryEcommercePlatform.walmart,
          GroceryEcommercePlatform.whatsapp,
        ]),
      );
      expect(usPlatforms, isNot(contains(GroceryEcommercePlatform.sayurbox)));

      expect(
        GroceryEcommerceService.platformsForRegion(region: 'UK'),
        [
          GroceryEcommercePlatform.tesco,
          GroceryEcommercePlatform.amazonUk,
          GroceryEcommercePlatform.whatsapp,
        ],
      );

      expect(
        GroceryEcommerceService.platformsForRegion(region: 'Europe'),
        [
          GroceryEcommercePlatform.carrefour,
          GroceryEcommercePlatform.amazonEu,
          GroceryEcommercePlatform.whatsapp,
        ],
      );

      expect(
        GroceryEcommerceService.platformsForRegion(region: 'Australia'),
        [
          GroceryEcommercePlatform.woolworths,
          GroceryEcommercePlatform.coles,
          GroceryEcommercePlatform.whatsapp,
        ],
      );

      expect(
        GroceryEcommerceService.platformsForRegion(region: 'Japan'),
        [
          GroceryEcommercePlatform.amazonFresh,
          GroceryEcommercePlatform.whatsapp,
        ],
      );
    });
  });
}
