import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/shared/utils/unit_converter.dart';
import 'package:bumbu/features/recipe/domain/entities/ingredient.dart';

void main() {
  group('UnitConverter and Ingredient Scaling Tests', () {
    test('UnitConverter convertForUser should format and round values cleanly', () {
      // Metric Conversions with rounding
      final c1 = UnitConverter.convertForUser(1000.0, 'g', true);
      expect(c1.quantity, 1.0);
      expect(c1.unit, 'kg');

      final c2 = UnitConverter.convertForUser(1234.56, 'g', true);
      expect(c2.quantity, 1.23); // Rounded smartly to 2 decimals
      expect(c2.unit, 'kg');

      final c3 = UnitConverter.convertForUser(5000.0, 'ml', true);
      expect(c3.quantity, 5.0);
      expect(c3.unit, 'l');

      final c4 = UnitConverter.convertForUser(0.996, 'lb', false);
      expect(c4.quantity, 15.94); // Converted to oz and rounded smartly
      expect(c4.unit, 'oz');

      final c5 = UnitConverter.convertForUser(1.002, 'lb', false);
      expect(c5.quantity, 1.0); // Rounded smartly to integer when extremely close
      expect(c5.unit, 'lb');
    });

    test('Ingredient formattedDisplayName should scale g -> kg and ml -> l automatically above 1000', () {
      const i1 = Ingredient(
        id: '1',
        name: 'chicken',
        displayName: 'chicken',
        quantity: 1000.0,
        unit: 'g',
      );
      expect(i1.formattedDisplayName, '1 kg Chicken');

      const i2 = Ingredient(
        id: '2',
        name: 'water',
        displayName: 'water',
        quantity: 5000.0,
        unit: 'ml',
      );
      expect(i2.formattedDisplayName, '5 l Water');

      const i3 = Ingredient(
        id: '3',
        name: 'flour',
        displayName: 'flour',
        quantity: 250.0,
        unit: 'g',
      );
      expect(i3.formattedDisplayName, '250 g Flour'); // Stays unchanged since it is < 1000
    });
  });
}
