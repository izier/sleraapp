import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/shared/utils/unit_converter.dart';

void main() {
  group('Flexible Indonesian units & smart parsing', () {
    test('parseSmart parses 1 kg Telur ayam cleanly', () {
      final parsed = UnitConverter.parseSmart('1 kg Telur ayam');
      expect(parsed.quantity, equals(1));
      expect(parsed.unit, equals('kg'));
      expect(parsed.name.toLowerCase(), equals('telur ayam'));
    });

    test('parseSmart recognizes bh, btr, lbr, btg, bks, ptg aliases', () {
      expect(UnitConverter.parseSmart('10 bh jengkol').unit, equals('buah'));
      expect(UnitConverter.parseSmart('6 btr telur').unit, equals('butir'));
      expect(UnitConverter.parseSmart('3 lbr daun salam').unit, equals('lembar'));
      expect(UnitConverter.parseSmart('2 btg serai').unit, equals('batang'));
      expect(UnitConverter.parseSmart('1 bks santan').unit, equals('bungkus'));
      expect(UnitConverter.parseSmart('4 ptg ayam').unit, equals('potong'));
    });

    test('Metric mass/volume avoids ugly mixed fractions like 187 1/2 g', () {
      final label = CulinaryQuantityFormatter.displayAmount(
        quantity: 187.5,
        unit: 'g',
        isMetric: true,
        region: 'Indonesia',
        languageCode: 'en',
        style: QuantityDisplayStyle.fraction,
        showDualUnit: false,
      );
      expect(label, equals('187.5 g'));
      expect(label.contains('1/2'), isFalse);
    });

    test('displayUnitForRegion formats bh as buah (ID) and pcs (EN)', () {
      expect(
        CulinaryQuantityFormatter.displayUnitForRegion(
          'bh',
          'Indonesia',
          languageCode: 'id',
        ),
        equals('buah'),
      );
      expect(
        CulinaryQuantityFormatter.displayUnitForRegion(
          'bh',
          'Indonesia',
          languageCode: 'en',
        ),
        equals('pcs'),
      );
    });
  });
}
