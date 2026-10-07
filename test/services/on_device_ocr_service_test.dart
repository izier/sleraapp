import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/ai/on_device_ocr_service.dart';

void main() {
  const ocrService = OnDeviceOcrService();

  group('OnDeviceOcrService Deterministic Parser Tests', () {
    test('detectStoreChain correctly identifies Indonesian retail brands', () {
      expect(
        ocrService.detectStoreChain('PT INDOMARCO PRISMATAMA\nINDOMARET TEBET'),
        'indomaret',
      );
      expect(
        ocrService.detectStoreChain('ALFAMART FATMAWATI\nPT SUMBER ALFARIA TRIJAYA'),
        'alfamart',
      );
      expect(
        ocrService.detectStoreChain('LION SUPER INDO\nSUPER INDO KEMANG'),
        'super_indo',
      );
      expect(
        ocrService.detectStoreChain('HYPERMART PURI INDAH\nPT MATAHARI PUTRA PRIMA'),
        'hypermart',
      );
      expect(
        ocrService.detectStoreChain('WARUNG KOPI BU JOKO\nTEBET BARAT'),
        isNull,
      );
    });

    test('parses Indomaret single-line receipt layout accurately', () {
      const indomaretText = '''
PT INDOMARCO PRISMATAMA
INDOMARET TEBET TIMUR
JL. TEBET TIMUR DALAM NO. 12
TGL. 25-09-2026  14:32  KASIR: ANDI
--------------------------------
BIMOLI MINYAK GOR 2L       38.500
INDOMIE MI GORENG 85G       3.100
ULTRA MILK PLAIN 1L        19.500
POTONGAN PROMO            -2.000
--------------------------------
TOTAL                      59.100
BAYAR CASH                 60.000
KEMBALIAN                     900
''';

      final data = ocrService.tryParseIndonesianSupermarket(indomaretText);

      expect(data, isNotNull);
      expect(data!.storeName, 'Indomaret');
      expect(data.date, '2026-09-25');
      expect(data.currency, 'IDR');
      expect(data.total, 59100.0);
      expect(data.items.length, 3);

      final bimoli = data.items[0];
      expect(bimoli.name, 'BIMOLI MINYAK GOR 2L');
      expect(bimoli.price, 38500.0);
      expect(bimoli.quantity, 1.0);
      expect(bimoli.category, 'Pantry');

      final indomie = data.items[1];
      expect(indomie.name, 'INDOMIE MI GORENG 85G');
      expect(indomie.price, 3100.0);

      final milk = data.items[2];
      expect(milk.name, 'ULTRA MILK PLAIN 1L');
      expect(milk.price, 19500.0);
      expect(milk.category, 'Dairy');
    });

    test('parses Alfamart receipt format cleanly', () {
      const alfamartText = '''
ALFAMART FATMAWATI
PT SUMBER ALFARIA TRIJAYA TBK
2026-09-26 10:15  KASIR: SITI
BIMOLI SPCL PCH 2L      39.200
BANGO KECAP MNS 520ML   26.500
GULAKU KUNING 1KG       17.500
TOTAL                   83.200
TUNAI                  100.000
KEMBALI                 16.800
''';

      final data = ocrService.tryParseIndonesianSupermarket(alfamartText);

      expect(data, isNotNull);
      expect(data!.storeName, 'Alfamart');
      expect(data.date, '2026-09-26');
      expect(data.total, 83200.0);
      expect(data.items.length, 3);
      expect(data.items[0].name, 'BIMOLI SPCL PCH 2L');
      expect(data.items[0].price, 39200.0);
      expect(data.items[1].name, 'BANGO KECAP MNS 520ML');
      expect(data.items[1].price, 26500.0);
    });

    test('parses multi-line receipt layout (item name on line 1, qty & price on line 2)', () {
      const multiLineText = '''
PT INDOMARCO PRISMATAMA
INDOMARET
2026-08-15
BML MYK GOR PCH 2L
  1    38.500    38.500
INDOMIE GRG SPCL 85G
  2     3.100     6.200
TOTAL BELANJA    44.700
TUNAI            50.000
KEMBALI           5.300
''';

      final data = ocrService.tryParseIndonesianSupermarket(multiLineText);

      expect(data, isNotNull);
      expect(data!.storeName, 'Indomaret');
      expect(data.total, 44700.0);
      expect(data.items.length, 2);

      expect(data.items[0].name, 'BML MYK GOR PCH 2L');
      expect(data.items[0].price, 38500.0);
      expect(data.items[0].quantity, 1.0);

      expect(data.items[1].name, 'INDOMIE GRG SPCL 85G');
      expect(data.items[1].price, 6200.0);
      expect(data.items[1].quantity, 2.0);
    });

    test('returns null when text is empty, noise, or unparseable', () {
      expect(ocrService.tryParseIndonesianSupermarket(''), isNull);
      expect(ocrService.tryParseIndonesianSupermarket('Random blurred photo noise'), isNull);
      expect(
        ocrService.tryParseIndonesianSupermarket('Selamat Datang\nTerima Kasih\nKasir 01'),
        isNull,
      );
    });
  });
}
