import 'package:intl/intl.dart';

class GroceryPriceService {
  const GroceryPriceService();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final NumberFormat _usdFormat = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 2,
  );
  static final NumberFormat _eurFormat = NumberFormat.currency(
    locale: 'de_DE',
    symbol: '€',
    decimalDigits: 2,
  );
  static final NumberFormat _gbpFormat = NumberFormat.currency(
    locale: 'en_GB',
    symbol: '£',
    decimalDigits: 2,
  );

  static String formatCurrency(double amount, {String currency = 'IDR'}) {
    if (amount <= 0) return 'Free';

    final cleanCurrency = currency.trim().toUpperCase();
    if (cleanCurrency == 'IDR') {
      return _idrFormat.format(amount);
    } else if (cleanCurrency == 'USD') {
      return _usdFormat.format(amount);
    } else if (cleanCurrency == 'EUR') {
      return _eurFormat.format(amount);
    } else if (cleanCurrency == 'GBP') {
      return _gbpFormat.format(amount);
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
