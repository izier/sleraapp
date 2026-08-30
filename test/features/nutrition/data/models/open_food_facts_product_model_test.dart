import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/data/models/open_food_facts_product_model.dart';

void main() {
  group('OpenFoodFactsProductModel Parser', () {
    test('parses rich product JSON from OpenFoodFacts successfully', () {
      final mockJson = {
        'product_name': 'Organic Oat Milk',
        'brands': 'Oatly',
        'categories': 'Plant-based beverages, Oat milks',
        'image_url': 'https://images.openfoodfacts.org/images/products/123.jpg',
        'quantity': '1 L',
        'ingredients_text': 'Oat base (water, oats 10%), rapeseed oil, sea salt.',
        'allergens_tags': ['en:gluten', 'en:oats'],
        'nutriscore_grade': 'b',
        'nova_group': 3,
        'ecoscore_grade': 'a',
        'serving_size': '250ml',
        'nutriments': {
          'energy-kcal_100g': 45.0,
          'proteins_100g': 1.0,
          'carbohydrates_100g': 6.5,
          'fat_100g': 1.5,
          'saturated-fat_100g': 0.2,
          'fiber_100g': 0.8,
          'sugars_100g': 4.0,
          'sodium_100g': 0.04,
        },
      };

      final product = OpenFoodFactsProductModel.fromOffJson('7394376616038', mockJson);

      expect(product.barcode, '7394376616038');
      expect(product.name, 'Organic Oat Milk');
      expect(product.brand, 'Oatly');
      expect(product.displayName, 'Oatly Organic Oat Milk');
      expect(product.category, 'Plant-based beverages');
      expect(product.quantity, '1 L');
      expect(product.nutriScore, 'b');
      expect(product.novaGroup, 3);
      expect(product.ecoScore, 'a');
      expect(product.allergens, contains('en:gluten'));

      expect(product.nutrition, isNotNull);
      expect(product.nutrition!.calories, 45.0);
      expect(product.nutrition!.protein, 1.0);
      expect(product.nutrition!.carbohydrates, 6.5);
      expect(product.nutrition!.fat, 1.5);
      expect(product.nutrition!.sugar, 4.0);
      expect(product.nutrition!.sodium, closeTo(40.0, 0.1)); // 0.04g * 1000 = 40mg
    });

    test('converts kJ to kcal when kcal is missing', () {
      final mockJson = {
        'product_name': 'Energy Bar',
        'nutriments': {
          'energy-kj_100g': 836.8, // 836.8 kJ = 200 kcal
          'proteins_100g': 10.0,
          'carbohydrates_100g': 25.0,
          'fat_100g': 5.0,
        },
      };

      final product = OpenFoodFactsProductModel.fromOffJson('123456789', mockJson);
      expect(product.nutrition, isNotNull);
      expect(product.nutrition!.calories, closeTo(200.0, 1.0));
    });

    test('matches prohibited allergens correctly', () {
      final mockJson = {
        'product_name': 'Peanut Butter Crunch',
        'allergens_tags': ['en:peanuts', 'en:milk', 'en:soybeans'],
      };

      final product = OpenFoodFactsProductModel.fromOffJson('987654321', mockJson);
      final matched = product.findMatchedAllergens(['peanuts', 'eggs', 'shellfish']);

      expect(matched, contains('peanuts'));
      expect(matched, isNot(contains('eggs')));
      expect(matched, isNot(contains('shellfish')));
    });
  });
}
