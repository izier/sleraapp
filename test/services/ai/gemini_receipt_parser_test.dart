import 'dart:convert';

import 'package:slera/services/ai/gemini_receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GeminiReceiptParser receipt validation', () {
    test('keeps evidenced grocery rows and drops total/payment rows', () {
      final data = GeminiReceiptParser.parseJsonForTesting(
        jsonEncode({
          'storeName': 'Pasar Slera',
          'total': 20000,
          'currency': 'IDR',
          'items': [
            {
              'name': 'Tomato',
              'quantity': 1,
              'unit': 'kg',
              'price': 20000,
              'category': 'Produce',
              'rawLine': 'TOMATO 1 KG 20000',
              'confidence': 0.93,
              'needsReview': false,
              'reviewReasons': [],
            },
            {
              'name': 'Total',
              'quantity': 1,
              'unit': 'pcs',
              'price': 20000,
              'category': 'Other',
              'rawLine': 'TOTAL 20000',
              'confidence': 0.99,
            },
          ],
        }),
      );

      expect(data, isNotNull);
      expect(data!.items, hasLength(1));
      expect(data.items.single.name, 'Tomato');
      expect(data.items.single.needsReview, isFalse);
    });

    test('marks unsupported item names as needing review', () {
      final data = GeminiReceiptParser.parseJsonForTesting(
        jsonEncode({
          'total': 12000,
          'currency': 'IDR',
          'items': [
            {
              'name': 'Premium Salmon',
              'quantity': 1,
              'unit': 'pcs',
              'price': 12000,
              'category': 'Protein',
              'rawLine': 'IKAN 1 PCS 12000',
              'confidence': 0.72,
            },
          ],
        }),
      );

      final item = data!.items.single;
      expect(item.needsReview, isTrue);
      expect(item.reviewReasons, contains('not_supported_by_raw_line'));
    });

    test(
      'marks missing quantity or price as reviewable instead of inventing',
      () {
        final data = GeminiReceiptParser.parseJsonForTesting(
          jsonEncode({
            'total': 0,
            'currency': 'IDR',
            'items': [
              {
                'name': 'Milk',
                'quantity': 0,
                'unit': '',
                'price': 0,
                'category': 'Dairy',
                'rawLine': 'MILK',
                'confidence': 0.5,
              },
            ],
          }),
        );

        final item = data!.items.single;
        expect(item.needsReview, isTrue);
        expect(item.quantity, 0);
        expect(item.price, 0);
        expect(
          item.reviewReasons,
          containsAll(['missing_quantity', 'missing_unit', 'missing_price']),
        );
      },
    );

    test(
      'marks all items when line totals do not reconcile with receipt total',
      () {
        final data = GeminiReceiptParser.parseJsonForTesting(
          jsonEncode({
            'total': 50000,
            'currency': 'IDR',
            'items': [
              {
                'name': 'Rice',
                'quantity': 1,
                'unit': 'kg',
                'price': 10000,
                'category': 'Pantry',
                'rawLine': 'RICE 1 KG 10000',
                'confidence': 0.9,
              },
            ],
          }),
        );

        expect(data!.validationWarnings, contains('line_total_mismatch'));
        expect(data.items.single.needsReview, isTrue);
        expect(
          data.items.single.reviewReasons,
          contains('receipt_total_mismatch'),
        );
      },
    );

    test('uses custom fallbackCurrency when omitted and normalizes case', () {
      final usdData = GeminiReceiptParser.parseJsonForTesting(
        jsonEncode({
          'storeName': 'Trader Joe\'s',
          'total': 14.50,
          'items': [
            {
              'name': 'Whole Milk',
              'quantity': 1,
              'unit': 'gal',
              'price': 4.50,
            },
          ],
        }),
        fallbackCurrency: 'usd',
      );
      expect(usdData, isNotNull);
      expect(usdData!.currency, equals('USD'));

      final explicitGbpData = GeminiReceiptParser.parseJsonForTesting(
        jsonEncode({
          'storeName': 'Tesco',
          'currency': 'gbp',
          'total': 8.20,
          'items': [
            {
              'name': 'Eggs',
              'quantity': 6,
              'unit': 'pcs',
              'price': 2.20,
            },
          ],
        }),
        fallbackCurrency: 'USD',
      );
      expect(explicitGbpData, isNotNull);
      expect(explicitGbpData!.currency, equals('GBP'));
    });
  });
}
