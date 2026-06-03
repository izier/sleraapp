import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/shared/utils/unit_converter.dart';
import 'package:bumbu/shared/utils/culinary_quantity_formatter.dart';
import 'package:bumbu/features/recipe/domain/entities/ingredient.dart';
import 'package:bumbu/features/pantry/domain/entities/confidence_level.dart';
import 'package:bumbu/features/pantry/domain/entities/pantry_item.dart';
import 'package:bumbu/features/pantry/domain/extensions/pantry_item_ui.dart';

void main() {
  group('UnitConverter and Ingredient Scaling Tests', () {
    test(
      'UnitConverter convertForUser should format and round values cleanly',
      () {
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
        expect(
          c5.quantity,
          1.0,
        ); // Rounded smartly to integer when extremely close
        expect(c5.unit, 'lb');
      },
    );

    test(
      'Ingredient formattedDisplayName should scale g -> kg and ml -> l automatically above 1000',
      () {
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
        expect(
          i3.formattedDisplayName,
          '250 g Flour',
        ); // Stays unchanged since it is < 1000
      },
    );

    test('UnitConverter parseSmart detects flexible as-needed phrases', () {
      final salt = UnitConverter.parseSmart('garam secukupnya');
      expect(salt.quantity, 0);
      expect(salt.unit, 'secukupnya');
      expect(salt.name, 'garam');

      final sugar = UnitConverter.parseSmart('gula sesuai selera');
      expect(sugar.quantity, 0);
      expect(sugar.unit, 'secukupnya');
      expect(sugar.name, 'gula');

      final pepper = UnitConverter.parseSmart('pepper to taste');
      expect(pepper.quantity, 0);
      expect(pepper.unit, 'secukupnya');
      expect(pepper.name, 'pepper');
    });

    test('CulinaryQuantityFormatter supports fraction and decimal display', () {
      expect(CulinaryQuantityFormatter.formatNumber(1.2), '1 1/5');
      expect(
        CulinaryQuantityFormatter.formatNumber(
          1.234,
          style: QuantityDisplayStyle.decimal,
        ),
        '1.23',
      );
      expect(
        CulinaryQuantityFormatter.formatNumber(
          1.0,
          style: QuantityDisplayStyle.decimal,
        ),
        '1',
      );
    });

    test('CulinaryQuantityFormatter localizes kitchen units by region', () {
      expect(
        CulinaryQuantityFormatter.displayAmount(
          quantity: 1.5,
          unit: 'tbsp',
          isMetric: true,
          region: 'Indonesia',
        ),
        '1 1/2 sdm',
      );
      expect(
        CulinaryQuantityFormatter.displayAmount(
          quantity: 1.5,
          unit: 'cup',
          isMetric: false,
          region: 'USA',
        ),
        '1 1/2 cup',
      );
    });

    test('shared formatter powers recipe, shopping, and pantry labels', () {
      const ingredient = Ingredient(
        id: 'salt',
        name: 'salt',
        displayName: 'salt',
        quantity: 1.5,
        unit: 'tbsp',
      );
      expect(
        ingredient.localizedDisplayName(
          true,
          region: 'Indonesia',
          style: QuantityDisplayStyle.fraction,
        ),
        '1 1/2 sdm Salt',
      );

      expect(
        CulinaryQuantityFormatter.displayStoredQuantity(
          quantity: '1.5 tbsp',
          isMetric: true,
          region: 'Indonesia',
        ),
        '1 1/2 sdm',
      );

      final pantryItem = PantryItem(
        id: 'oil',
        name: 'Oil',
        amount: 1.25,
        unit: 'l',
        confidence: ConfidenceLevel.high,
        status: 'in_stock',
        updatedAt: DateTime(2026),
      );
      expect(pantryItem.displayAmountLabel, '1 1/4 l');
    });
  });
}
