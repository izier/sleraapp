import 'package:test/test.dart';
import 'package:bumbu/features/shopping/domain/services/purchase_unit_resolver.dart';
import 'package:bumbu/shared/models/integrated_ingredient.dart';

void main() {
  group('PurchaseUnitResolver', () {
    test('turns small sauce quantities into a bottle purchase', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('soy sauce', 1, 'tbsp'),
        region: 'Indonesia',
      );

      expect(result.quantityLabel, '1 bottle');
      expect(result.quantity, 1);
      expect(result.unit, 'bottle');
      expect(result.intent, 'measured');
    });

    test('turns lemon juice spoon quantities into a bottle purchase', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('lemon juice', 1, 'tbsp'),
        region: 'Indonesia',
      );

      expect(result.quantityLabel, '1 bottle');
      expect(result.quantity, 1);
      expect(result.unit, 'bottle');
    });

    test('turns small citrus quantities into a single piece purchase', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('lemon', 1, 'tbsp'),
        region: 'Indonesia',
      );

      expect(result.quantityLabel, '1 pcs');
      expect(result.quantity, 1);
      expect(result.unit, 'pcs');
    });

    test('turns garlic cloves into a bulb purchase', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('garlic', 2, 'clove'),
        region: 'United States',
      );

      expect(result.quantityLabel, '1 bulb');
      expect(result.quantity, 1);
      expect(result.unit, 'bulb');
    });

    test('turns canned ingredients into a can purchase', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('canned tomatoes', 400, 'g'),
      );

      expect(result.quantityLabel, '1 can');
      expect(result.quantity, 1);
      expect(result.unit, 'can');
    });

    test('turns small dry staple quantities into a bag purchase', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('rice', 100, 'g'),
        region: 'Indonesia',
      );

      expect(result.quantityLabel, '1 bag');
      expect(result.quantity, 1);
      expect(result.unit, 'bag');
    });

    test('uses bulk shopping habits for larger staple package choices', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('rice', 800, 'g'),
        region: 'Indonesia',
        shoppingHabits: const ['Monthly Bulk'],
      );

      expect(result.quantityLabel, '1 bag');
      expect(result.unit, 'bag');
    });

    test('uses bulk shopping habits for egg package choices', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('eggs', 2, 'pcs'),
        shoppingHabits: const ['Bulk Shopping'],
      );

      expect(result.quantityLabel, '1 dozen');
      expect(result.quantity, 1);
      expect(result.unit, 'dozen');
    });

    test('uses region habit for milk package size', () {
      final us = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('milk', 250, 'ml'),
        region: 'United States',
      );
      final indonesia = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('milk', 250, 'ml'),
        region: 'Indonesia',
      );

      expect(us.quantityLabel, '1 gal');
      expect(us.unit, 'gal');
      expect(indonesia.quantityLabel, '1 carton');
      expect(indonesia.unit, 'carton');
    });

    test('preserves ordinary measured ingredients', () {
      final result = PurchaseUnitResolver.resolve(
        ingredient: _ingredient('chicken breast', 500, 'g'),
      );

      expect(result.quantityLabel, '500 g');
      expect(result.quantity, 500);
      expect(result.unit, 'g');
    });
  });
}

IntegratedIngredient _ingredient(String name, double quantity, String unit) {
  return IntegratedIngredient(
    name: name,
    normalizedName: IntegratedIngredient.normalizeName(name),
    quantity: quantity,
    unit: unit,
    source: IngredientSource.recipe,
  );
}
