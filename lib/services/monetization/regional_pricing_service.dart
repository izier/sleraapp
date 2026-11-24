import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final regionalPricingServiceProvider = Provider<RegionalPricingService>((ref) {
  return RegionalPricingService();
});

class RegionalPricePlan {
  const RegionalPricePlan({
    required this.monthlyPriceFormatted,
    required this.annualPriceFormatted,
    required this.annualPerMonthFormatted,
    required this.currencySymbol,
    required this.currencyCode,
  });

  final String monthlyPriceFormatted;
  final String annualPriceFormatted;
  final String annualPerMonthFormatted;
  final String currencySymbol;
  final String currencyCode;
}

class RegionalPricingConfig {
  const RegionalPricingConfig({
    required this.regionCode,
    required this.regionName,
    required this.pppDiscountPercentage,
    required this.plusPlan,
    required this.proPlan,
    this.emphasizeOneTimePacks = false,
    this.showRewardedAdsOnPaywall = false,
  });

  final String regionCode;
  final String regionName;
  final int pppDiscountPercentage;
  final RegionalPricePlan plusPlan;
  final RegionalPricePlan proPlan;
  final bool emphasizeOneTimePacks;
  final bool showRewardedAdsOnPaywall;
}

class RegionalPricingService {
  static const _configs = <String, RegionalPricingConfig>{
    'ID': RegionalPricingConfig(
      regionCode: 'ID',
      regionName: 'Indonesia',
      pppDiscountPercentage: 60,
      emphasizeOneTimePacks: true,
      showRewardedAdsOnPaywall: true,
      plusPlan: RegionalPricePlan(
        monthlyPriceFormatted: 'Rp 29.000',
        annualPriceFormatted: 'Rp 249.000',
        annualPerMonthFormatted: 'Rp 20.750',
        currencySymbol: 'Rp',
        currencyCode: 'IDR',
      ),
      proPlan: RegionalPricePlan(
        monthlyPriceFormatted: 'Rp 59.000',
        annualPriceFormatted: 'Rp 499.000',
        annualPerMonthFormatted: 'Rp 41.580',
        currencySymbol: 'Rp',
        currencyCode: 'IDR',
      ),
    ),
    'IN': RegionalPricingConfig(
      regionCode: 'IN',
      regionName: 'India',
      pppDiscountPercentage: 55,
      emphasizeOneTimePacks: true,
      showRewardedAdsOnPaywall: true,
      plusPlan: RegionalPricePlan(
        monthlyPriceFormatted: '₹199',
        annualPriceFormatted: '₹1,599',
        annualPerMonthFormatted: '₹133',
        currencySymbol: '₹',
        currencyCode: 'INR',
      ),
      proPlan: RegionalPricePlan(
        monthlyPriceFormatted: '₹399',
        annualPriceFormatted: '₹3,199',
        annualPerMonthFormatted: '₹266',
        currencySymbol: '₹',
        currencyCode: 'INR',
      ),
    ),
    'MX': RegionalPricingConfig(
      regionCode: 'MX',
      regionName: 'Mexico / LatAm',
      pppDiscountPercentage: 40,
      emphasizeOneTimePacks: true,
      showRewardedAdsOnPaywall: true,
      plusPlan: RegionalPricePlan(
        monthlyPriceFormatted: '\$79 MXN',
        annualPriceFormatted: '\$699 MXN',
        annualPerMonthFormatted: '\$58 MXN',
        currencySymbol: '\$',
        currencyCode: 'MXN',
      ),
      proPlan: RegionalPricePlan(
        monthlyPriceFormatted: '\$149 MXN',
        annualPriceFormatted: '\$1,299 MXN',
        annualPerMonthFormatted: '\$108 MXN',
        currencySymbol: '\$',
        currencyCode: 'MXN',
      ),
    ),
    'EU': RegionalPricingConfig(
      regionCode: 'EU',
      regionName: 'Europe',
      pppDiscountPercentage: 0,
      emphasizeOneTimePacks: false,
      showRewardedAdsOnPaywall: false,
      plusPlan: RegionalPricePlan(
        monthlyPriceFormatted: '€4.99',
        annualPriceFormatted: '€39.99',
        annualPerMonthFormatted: '€3.33',
        currencySymbol: '€',
        currencyCode: 'EUR',
      ),
      proPlan: RegionalPricePlan(
        monthlyPriceFormatted: '€9.99',
        annualPriceFormatted: '€79.99',
        annualPerMonthFormatted: '€6.66',
        currencySymbol: '€',
        currencyCode: 'EUR',
      ),
    ),
    'US': RegionalPricingConfig(
      regionCode: 'US',
      regionName: 'United States & Global',
      pppDiscountPercentage: 0,
      emphasizeOneTimePacks: false,
      showRewardedAdsOnPaywall: false,
      plusPlan: RegionalPricePlan(
        monthlyPriceFormatted: '\$4.99',
        annualPriceFormatted: '\$39.99',
        annualPerMonthFormatted: '\$3.33',
        currencySymbol: '\$',
        currencyCode: 'USD',
      ),
      proPlan: RegionalPricePlan(
        monthlyPriceFormatted: '\$9.99',
        annualPriceFormatted: '\$79.99',
        annualPerMonthFormatted: '\$6.66',
        currencySymbol: '\$',
        currencyCode: 'USD',
      ),
    ),
  };

  /// Resolve regional pricing config based on locale or user preference region
  RegionalPricingConfig getPricingForContext(BuildContext context, {String? userRegion}) {
    if (userRegion != null && userRegion.isNotEmpty) {
      final key = _normalizeRegionKey(userRegion);
      if (_configs.containsKey(key)) return _configs[key]!;
    }

    final locale = Localizations.localeOf(context);
    final countryCode = locale.countryCode?.toUpperCase();
    final languageCode = locale.languageCode.toLowerCase();

    if (countryCode == 'ID' || languageCode == 'id') {
      return _configs['ID']!;
    }
    if (countryCode == 'IN' || languageCode == 'hi') {
      return _configs['IN']!;
    }
    if (countryCode == 'MX') {
      return _configs['MX']!;
    }
    if (countryCode != null &&
        ['DE', 'FR', 'ES', 'IT', 'NL', 'BE', 'AT', 'PT', 'FI', 'IE'].contains(countryCode)) {
      return _configs['EU']!;
    }

    return _configs['US']!;
  }

  String _normalizeRegionKey(String region) {
    final lower = region.toLowerCase();
    if (lower.contains('indonesia') || lower == 'id') return 'ID';
    if (lower.contains('india') || lower == 'in') return 'IN';
    if (lower.contains('mexico') || lower.contains('latam') || lower == 'mx') return 'MX';
    if (lower.contains('europe') || lower == 'eu') return 'EU';
    return 'US';
  }
}
