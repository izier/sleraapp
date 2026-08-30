import 'package:intl/intl.dart';

class GroceryPriceService {
  const GroceryPriceService();

  static String formatCurrency(double amount, {String currency = 'IDR'}) {
    if (amount <= 0) return 'Free';

    final cleanCurrency = currency.trim().toUpperCase();
    if (cleanCurrency == 'IDR') {
      final formatted = NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 0,
      ).format(amount);
      return formatted;
    } else if (cleanCurrency == 'USD') {
      return NumberFormat.currency(
        locale: 'en_US',
        symbol: '\$',
        decimalDigits: 2,
      ).format(amount);
    } else if (cleanCurrency == 'EUR') {
      return NumberFormat.currency(
        locale: 'de_DE',
        symbol: '€',
        decimalDigits: 2,
      ).format(amount);
    } else if (cleanCurrency == 'GBP') {
      return NumberFormat.currency(
        locale: 'en_GB',
        symbol: '£',
        decimalDigits: 2,
      ).format(amount);
    } else {
      return '$cleanCurrency ${amount.toStringAsFixed(2)}';
    }
  }

  static String getRecipeCostSummaryLabel(
    double totalCost,
    int servings, {
    String currency = 'IDR',
  }) {
    if (totalCost <= 0) return '';
    final formattedTotal = formatCurrency(totalCost, currency: currency);

    final safeServings = servings > 0 ? servings : 1;
    final perServing = totalCost / safeServings;
    final formattedPerServing = formatCurrency(perServing, currency: currency);

    return '$formattedTotal ($formattedPerServing/serv)';
  }
}
