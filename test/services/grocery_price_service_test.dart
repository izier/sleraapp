import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/grocery/grocery_price_service.dart';

void main() {
  group('GroceryPriceService Unit Tests', () {
    test('formatCurrency formats IDR correctly', () {
      final formatted = GroceryPriceService.formatCurrency(45000, currency: 'IDR');
      expect(formatted, contains('45'));
      expect(formatted, contains('Rp'));
    });

    test('formatCurrency formats USD correctly', () {
      final formatted = GroceryPriceService.formatCurrency(3.5, currency: 'USD');
      expect(formatted, contains('3.50'));
      expect(formatted, contains('\$'));
    });

    test('formatCurrency returns Free for 0 or negative amounts', () {
      expect(GroceryPriceService.formatCurrency(0), equals('Free'));
      expect(GroceryPriceService.formatCurrency(-10), equals('Free'));
    });

    test('getRecipeCostSummaryLabel computes per serving cost', () {
      final label = GroceryPriceService.getRecipeCostSummaryLabel(40000, 4, currency: 'IDR');
      expect(label, contains('serv'));
      expect(label, contains('40'));
      expect(label, contains('10'));
    });
  });
}
