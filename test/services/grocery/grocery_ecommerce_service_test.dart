import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/services/grocery/grocery_ecommerce_service.dart';

void main() {
  group('GroceryEcommerceService Unit Tests', () {
    const service = GroceryEcommerceService();

    final testItems = [
      const ShoppingListItem(
        id: '1',
        name: 'Organic Milk',
        quantity: '2 liters',
        quantityValue: 2,
        quantityUnit: 'liters',
        category: 'Dairy',
        isChecked: false,
        pantrySynced: false,
        createdAt: 1700000000,
      ),
      const ShoppingListItem(
        id: '2',
        name: 'Eggs',
        quantity: '12 pcs',
        quantityValue: 12,
        quantityUnit: 'pcs',
        category: 'Dairy',
        isChecked: true,
        pantrySynced: true,
        createdAt: 1700000000,
      ),
    ];

    test('generateCartText formats items with checkboxes and quantities', () {
      final cartText = service.generateCartText(testItems);

      expect(cartText, contains('Slera Kitchen Grocery Export:'));
      expect(cartText, contains('[ ] • 2.0 liters Organic Milk'));
      expect(cartText, contains('[x] • 12.0 pcs Eggs'));
      expect(cartText, contains('Generated via Slera App'));
    });

    test('generatePlatformSearchUrl generates valid URLs for platforms', () {
      final sayurboxUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.sayurbox,
        'Organic Milk',
      );
      expect(sayurboxUrl, equals('https://www.sayurbox.com/search?q=Organic%20Milk'));

      final amazonUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.amazonFresh,
        'Organic Milk',
      );
      expect(amazonUrl, equals('https://www.amazon.com/s?k=Organic%20Milk&i=amazonfresh'));

      final instacartUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.instacart,
        'Organic Milk',
      );
      expect(instacartUrl, equals('https://www.instacart.com/store/search/Organic%20Milk'));

      final walmartUrl = service.generatePlatformSearchUrl(
        GroceryEcommercePlatform.walmart,
        'Organic Milk',
      );
      expect(walmartUrl, equals('https://www.walmart.com/search?q=Organic%20Milk'));
    });
  });
}
