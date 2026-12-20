import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/utils/kitchen_quantity_stepper.dart';

void main() {
  group('KitchenQuantityStepper.decrement', () {
    test('decrements grams and milliliters by 10', () {
      expect(KitchenQuantityStepper.decrement(250, 'g'), 240);
      expect(KitchenQuantityStepper.decrement(100, 'ml'), 90);
    });

    test('decrements kilograms and liters by 0.1 without zeroing small stock', () {
      expect(KitchenQuantityStepper.decrement(0.5, 'kg'), 0.4);
      expect(KitchenQuantityStepper.decrement(0.3, 'l'), 0.2);
    });

    test('decrements count units by 1 and clamps at zero', () {
      expect(KitchenQuantityStepper.decrement(3, 'pcs'), 2);
      expect(KitchenQuantityStepper.decrement(0.5, 'pcs'), 0);
    });
  });
}
