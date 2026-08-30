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
    });
  });
}
