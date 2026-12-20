import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/utils/unit_converter.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/shared/utils/kitchen_quantity_stepper.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/pantry/domain/entities/confidence_level.dart';
import 'package:slera/features/pantry/domain/entities/pantry_item.dart';
import 'package:slera/features/pantry/domain/extensions/pantry_item_ui.dart';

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

    test(
      'UnitConverter parseSmart handles voice-style pantry and shopping commands',
      () {
        final eggs = UnitConverter.parseSmart('add two eggs');
        expect(eggs.quantity, 2);
        expect(eggs.unit, '');
        expect(eggs.name, 'eggs');

        final chicken = UnitConverter.parseSmart(
          'add 500 grams chicken to shopping',
        );
        expect(chicken.quantity, 500);
        expect(chicken.unit, 'grams');
        expect(chicken.name, 'chicken');

        final milk = UnitConverter.parseSmart('I bought one liter milk');
        expect(milk.quantity, 1);
        expect(milk.unit, 'liter');
        expect(milk.name, 'milk');

        final rice = UnitConverter.parseSmart('add rice to pantry');
        expect(rice.quantity, 1);
        expect(rice.unit, '');
        expect(rice.name, 'rice');

        final telur = UnitConverter.parseSmart('tambah dua telur ke belanja');
        expect(telur.quantity, 2);
        expect(telur.unit, '');
        expect(telur.name, 'telur');

        final halfMilk = UnitConverter.parseSmart('half liter milk');
        expect(halfMilk.quantity, 0.5);
        expect(halfMilk.unit, 'liter');
        expect(halfMilk.name, 'milk');

        final halfKiloSugar = UnitConverter.parseSmart('half a kilo of sugar');
        expect(halfKiloSugar.quantity, 0.5);
        expect(halfKiloSugar.unit, 'kg');
        expect(halfKiloSugar.name, 'sugar');

        final setengahWortel = UnitConverter.parseSmart('setengah kilo wortel');
        expect(setengahWortel.quantity, 0.5);
        expect(setengahWortel.unit, 'kg');
        expect(setengahWortel.name, 'wortel');

        final duaBelasTelur = UnitConverter.parseSmart('dua belas butir telur');
        expect(duaBelasTelur.quantity, 12);
        expect(duaBelasTelur.unit, 'butir');
        expect(duaBelasTelur.name, 'telur');

        final twentyEggs = UnitConverter.parseSmart('twenty eggs');
        expect(twentyEggs.quantity, 20);
        expect(twentyEggs.unit, '');
        expect(twentyEggs.name, 'eggs');

        final seratusTepung = UnitConverter.parseSmart('seratus gram tepung');
        expect(seratusTepung.quantity, 100);
        expect(seratusTepung.unit, 'gram');
        expect(seratusTepung.name, 'tepung');
      },
    );

    test('UnitConverter parseSmartBatch handles voice item lists', () {
      final items = UnitConverter.parseSmartBatch(
        'add two eggs, 1 liter milk and rice to pantry',
      );

      expect(items, hasLength(3));
      expect(items[0].name, 'eggs');
      expect(items[0].quantity, 2);
      expect(items[1].name, 'milk');
      expect(items[1].unit, 'liter');
      expect(items[2].name, 'rice');

      // Continuous input batch splitting
      final continuous = UnitConverter.parseSmartBatch(
        'two eggs three apples one milk',
      );
      expect(continuous, hasLength(3));
      expect(continuous[0].name, 'eggs');
      expect(continuous[0].quantity, 2);
      expect(continuous[1].name, 'apples');
      expect(continuous[1].quantity, 3);
      expect(continuous[2].name, 'milk');
      expect(continuous[2].quantity, 1);

      // Preposition ignore rule
      final preposition = UnitConverter.parseSmartBatch(
        '3 oz of 80 percent lean beef',
      );
      expect(preposition, hasLength(1));
      expect(preposition[0].name, '80 percent lean beef');
      expect(preposition[0].unit, 'oz');
      expect(preposition[0].quantity, 3);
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

    test(
      'CulinaryQuantityFormatter separates region norms from display language',
      () {
        expect(
          CulinaryQuantityFormatter.displayAmount(
            quantity: 500,
            unit: 'g',
            isMetric: true,
            region: 'Indonesia',
            languageCode: 'en',
          ),
          '500 g',
        );

        expect(
          CulinaryQuantityFormatter.displayAmount(
            quantity: 1,
            unit: 'bonggol',
            isMetric: true,
            region: 'Indonesia',
            languageCode: 'en',
          ),
          '1 bulb',
        );

        expect(
          CulinaryQuantityFormatter.displayStoredQuantity(
            quantity: '1 bonggol garlic',
            isMetric: true,
            region: 'Indonesia',
            languageCode: 'en',
          ),
          '1 bulb',
        );

        expect(
          CulinaryQuantityFormatter.displayAmount(
            quantity: 2,
            unit: 'buah',
            isMetric: true,
            region: 'Indonesia',
            languageCode: 'en',
          ),
          '2 pcs',
        );

        expect(
          CulinaryQuantityFormatter.displayAmount(
            quantity: 1.5,
            unit: 'tbsp',
            isMetric: false,
            region: 'United States',
            languageCode: 'id',
          ),
          '1 1/2 sdm',
        );

        expect(
          CulinaryQuantityFormatter.displayAmount(
            quantity: 250,
            unit: 'g',
            isMetric: true,
            region: 'Indonesia',
            languageCode: 'en',
          ),
          isNot(contains('oz')),
        );

        final indonesiaImperialInput = CulinaryQuantityFormatter.displayAmount(
          quantity: 1,
          unit: 'lb',
          isMetric: false,
          region: 'Indonesia',
          languageCode: 'en',
          style: QuantityDisplayStyle.decimal,
        );
        expect(indonesiaImperialInput, contains('1 lb'));
        expect(indonesiaImperialInput, contains('g'));
      },
    );

    test('CulinaryQuantityFormatter shows dual before and after conversion labels', () {
      final dualVolume = CulinaryQuantityFormatter.displayAmount(
        quantity: 1,
        unit: 'cup',
        isMetric: true,
        region: 'Indonesia',
      );
      expect(dualVolume, contains('1 cup'));
      expect(dualVolume, contains('240 ml'));

      final dualMass = CulinaryQuantityFormatter.displayAmount(
        quantity: 500,
        unit: 'g',
        isMetric: false,
        region: 'USA',
      );
      expect(dualMass, contains('500 g'));
      expect(dualMass, contains('lb'));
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

    test('KitchenQuantityStepper uses practical unit-aware increments', () {
      expect(KitchenQuantityStepper.increment(500, 'g'), 510);
      expect(KitchenQuantityStepper.decrement(500, 'g'), 490);

      expect(KitchenQuantityStepper.increment(1, 'kg'), 1.1);
      expect(KitchenQuantityStepper.decrement(1, 'kg'), 0.9);

      expect(KitchenQuantityStepper.increment(1, 'tbsp'), 1.5);
      expect(KitchenQuantityStepper.decrement(1, 'tbsp'), 0.5);

      expect(KitchenQuantityStepper.increment(2, 'pcs'), 3);
      expect(KitchenQuantityStepper.decrement(1, 'pcs'), 0);
      expect(KitchenQuantityStepper.decrement(0.5, 'pcs'), 0);
    });

    test('parseSmart extracts spoken prices in Indonesian and English', () {
      final p1 = UnitConverter.parseSmart('1 ekor ayam 35 ribu');
      expect(p1.name, 'ayam');
      expect(p1.quantity, 1);
      expect(p1.unit, 'ekor');
      expect(p1.price, 35000);

      final p2 = UnitConverter.parseSmart('telur 10 butir seharga 25.000');
      expect(p2.name, 'telur');
      expect(p2.quantity, 10);
      expect(p2.unit, 'butir');
      expect(p2.price, 25000);

      final p3 = UnitConverter.parseSmart('2 kg beras 28k');
      expect(p3.name, 'beras');
      expect(p3.quantity, 2);
      expect(p3.unit, 'kg');
      expect(p3.price, 28000);

      final p4 = UnitConverter.parseSmart('salmon 500g for \$15');
      expect(p4.name, 'salmon');
      expect(p4.quantity, 500);
      expect(p4.unit, 'g');
      expect(p4.price, 15);
    });

    test('parseSmartBatch extracts multiple items with prices correctly', () {
      final batch = UnitConverter.parseSmartBatch(
        '1 ekor ayam 35 ribu, 1 kg beras 15 ribu',
      );
      expect(batch, hasLength(2));
      expect(batch[0].name, 'ayam');
      expect(batch[0].price, 35000);
      expect(batch[1].name, 'beras');
      expect(batch[1].price, 15000);
    });

    test('parseSmart handles plural culinary and packaging units canonically', () {
      final cloves = UnitConverter.parseSmart('3 cloves Garlic');
      expect(cloves.quantity, 3);
      expect(cloves.unit, 'clove');
      expect(cloves.name, 'garlic');

      final bottles = UnitConverter.parseSmart('2 bottles soy sauce');
      expect(bottles.quantity, 2);
      expect(bottles.unit, 'bottle');
      expect(bottles.name, 'soy sauce');

      final liters = UnitConverter.parseSmart('1.5 liters water');
      expect(liters.quantity, 1.5);
      expect(liters.unit, 'liters');
      expect(liters.name, 'water');

      final tbsp = UnitConverter.parseSmart('4 tablespoons olive oil');
      expect(tbsp.quantity, 4);
      expect(tbsp.unit, 'tablespoons');
      expect(tbsp.name, 'olive oil');

      final cans = UnitConverter.parseSmart('2 cans crushed tomatoes');
      expect(cans.quantity, 2);
      expect(cans.unit, 'can');
      expect(cans.name, 'crushed tomatoes');
    });

    test('convertForMeasurementSystem respects explicit metric and imperial overrides', () {
      final toMetric = UnitConverter.convertForMeasurementSystem(
        8.0,
        'oz',
        measurementSystem: 'metric',
        fallbackIsMetric: false,
      );
      expect(toMetric.isMetric, isTrue);
      expect(toMetric.isConverted, isTrue);
      expect(toMetric.unit, 'g');
      expect(toMetric.quantity, closeTo(227, 5));

      final toImperial = UnitConverter.convertForMeasurementSystem(
        500.0,
        'ml',
        measurementSystem: 'imperial',
        fallbackIsMetric: true,
      );
      expect(toImperial.isMetric, isFalse);
      expect(toImperial.isConverted, isTrue);
      expect(toImperial.unit, 'cup');
      expect(toImperial.quantity, closeTo(2.1, 0.2));
    });

    test('convertTemperaturesInText translates oven temps cleanly', () {
      expect(
        UnitConverter.convertTemperaturesInText(
          'Bake at 350°F for 25 minutes.',
          measurementSystem: 'metric',
        ),
        equals('Bake at 175°C for 25 minutes.'),
      );
      expect(
        UnitConverter.convertTemperaturesInText(
          'Panggang di suhu 180°C.',
          measurementSystem: 'imperial',
        ),
        equals('Panggang di suhu 355°F.'),
      );
      expect(
        UnitConverter.convertTemperaturesInText(
          'Bake at 350°F for 25 minutes.',
          measurementSystem: 'auto',
        ),
        equals('Bake at 350°F for 25 minutes.'),
      );
      expect(
        UnitConverter.convertTemperaturesInText(
          'Mix 2 c flour with water',
          measurementSystem: 'imperial',
        ),
        equals('Mix 2 c flour with water'),
      );
    });

    test('handles plural/aliased units, count multipliers, gr, fl_oz, and vitamin A', () {
      expect(UnitConverter.convert(2, 'cups', 'ml'), closeTo(480.0, 0.1));
      expect(UnitConverter.convert(1, 'pound', 'g'), closeTo(453.59, 0.1));
      expect(UnitConverter.convert(500, 'gr', 'kg'), closeTo(0.5, 0.001));
      expect(UnitConverter.convert(1, 'fl_oz', 'ml'), closeTo(29.57, 0.05));
      expect(UnitConverter.add(1, 'dozen', 2, 'pcs'), (quantity: 14.0, unit: 'pcs'));
      expect(UnitConverter.convert(1, 'pcs', 'secukupnya'), isNull);
      expect(UnitConverter.parseSmart('1 vitamin a capsule').name, contains('vitamin a'));
      expect(CulinaryQuantityFormatter.formatNumber(0.02), '0.02');
      expect(CulinaryQuantityFormatter.formatNumber(0.05), '0.05');
    });
  });
}
