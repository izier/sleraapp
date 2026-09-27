/// Brand basket occurrence and market penetration telemetry.
class BrandBasketTelemetry {
  const BrandBasketTelemetry({
    required this.brandName,
    required this.category,
    required this.occurrenceCount,
    required this.totalCategoryBaskets,
    required this.averagePrice,
    required this.marketSharePercent,
    required this.isPrivateLabelOrSubsidized,
  });

  final String brandName;
  final String category;
  final int occurrenceCount;
  final int totalCategoryBaskets;
  final double averagePrice;
  final double marketSharePercent;
  final bool isPrivateLabelOrSubsidized;

  double get penetrationPercent => totalCategoryBaskets > 0
      ? (occurrenceCount / totalCategoryBaskets) * 100
      : 0.0;
}

/// Substitution event telemetry when consumers trade down or switch brands.
class BrandSubstitutionEvent {
  const BrandSubstitutionEvent({
    required this.category,
    required this.originalBrand,
    required this.originalPrice,
    required this.substitutedBrand,
    required this.substitutedPrice,
    required this.savingsPercent,
  });

  final String category;
  final String originalBrand;
  final double originalPrice;
  final String substitutedBrand;
  final double substitutedPrice;
  final double savingsPercent;
}

/// Service providing brand penetration, market share telemetry, and consumer price elasticity
/// insights for FMCG brands and modern trade retailers.
class FmcgBrandIntelligenceService {
  const FmcgBrandIntelligenceService();

  /// Known Indonesian staple brand dictionary mapped to categories.
  static const Map<String, List<String>> stapleBrandDictionary = {
    'cooking_oil': [
      'Bimoli',
      'SunCo',
      'Filma',
      'Tropical',
      'Sania',
      'Fortune',
      'Kunci Mas',
      'Minyakita', // Subsidized
    ],
    'instant_noodles': ['Indomie', 'Mie Sedaap', 'Sarimi', 'Supermi', 'Gaga'],
    'sweet_soy_sauce': ['Bango', 'ABC', 'Sedap', 'National'],
    'wheat_flour': [
      'Segitiga Biru',
      'Cakra Kembar',
      'Kunci Biru',
      'Kompas',
      'Mila',
    ],
    'sugar': ['Gulaku', 'Rose Brand', 'GMP', 'PSM'],
    'dairy_milk': ['Ultra Milk', 'Indomilk', 'Frisian Flag', 'Greenfields'],
  };

  /// Extracts identified staple brands from receipt line descriptions.
  static String? detectBrand(String rawText, String category) {
    final lower = rawText.toLowerCase();
    final brands = stapleBrandDictionary[category] ?? const [];
    for (final brand in brands) {
      if (lower.contains(brand.toLowerCase())) {
        return brand;
      }
    }
    return null;
  }

  /// Calculates brand market shares and penetration across scanned receipt lines.
  static List<BrandBasketTelemetry> calculateBrandShares({
    required String category,
    required List<Map<String, dynamic>> rawPurchases,
  }) {
    final occurrences = <String, int>{};
    final prices = <String, List<double>>{};
    int totalCategoryCount = 0;

    for (final p in rawPurchases) {
      final name = p['name']?.toString() ?? '';
      final price = (p['price'] as num?)?.toDouble() ?? 0.0;
      final brand = detectBrand(name, category) ?? 'Lainnya / Curah';

      occurrences[brand] = (occurrences[brand] ?? 0) + 1;
      if (price > 0) {
        prices.putIfAbsent(brand, () => []).add(price);
      }
      totalCategoryCount++;
    }

    if (totalCategoryCount == 0) return const [];

    final result = <BrandBasketTelemetry>[];
    for (final entry in occurrences.entries) {
      final brand = entry.key;
      final count = entry.value;
      final priceList = prices[brand] ?? const [];
      final avgPrice = priceList.isNotEmpty
          ? priceList.reduce((a, b) => a + b) / priceList.length
          : 0.0;
      final marketShare = (count / totalCategoryCount) * 100.0;
      final isSubsidized =
          brand.toLowerCase().contains('minyakita') ||
          brand.toLowerCase().contains('curah');

      result.add(
        BrandBasketTelemetry(
          brandName: brand,
          category: category,
          occurrenceCount: count,
          totalCategoryBaskets: totalCategoryCount,
          averagePrice: avgPrice,
          marketSharePercent: marketShare,
          isPrivateLabelOrSubsidized: isSubsidized,
        ),
      );
    }

    // Sort descending by market share
    result.sort((a, b) => b.marketSharePercent.compareTo(a.marketSharePercent));
    return result;
  }

  /// Evaluates trade-down substitution savings between premium and value brand.
  static BrandSubstitutionEvent evaluateSubstitution({
    required String category,
    required String originalBrand,
    required double originalPrice,
    required String substitutedBrand,
    required double substitutedPrice,
  }) {
    final diff = originalPrice - substitutedPrice;
    final savingsPct = originalPrice > 0 ? (diff / originalPrice) * 100 : 0.0;

    return BrandSubstitutionEvent(
      category: category,
      originalBrand: originalBrand,
      originalPrice: originalPrice,
      substitutedBrand: substitutedBrand,
      substitutedPrice: substitutedPrice,
      savingsPercent: savingsPct > 0 ? savingsPct : 0.0,
    );
  }
}
