import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/domain/services/fmcg_brand_intelligence_service.dart';

void main() {
  group('FmcgBrandIntelligenceService Tests', () {
    test('detectBrand accurately identifies Indonesian FMCG staple brands', () {
      expect(
        FmcgBrandIntelligenceService.detectBrand(
          'Minyak Goreng Bimoli Klasik Pouch 2L',
          'cooking_oil',
        ),
        'Bimoli',
      );

      expect(
        FmcgBrandIntelligenceService.detectBrand(
          'Indomie Goreng Spesial 85g',
          'instant_noodles',
        ),
        'Indomie',
      );

      expect(
        FmcgBrandIntelligenceService.detectBrand(
          'Kecap Manis Bango Botol 550ml',
          'sweet_soy_sauce',
        ),
        'Bango',
      );

      expect(
        FmcgBrandIntelligenceService.detectBrand(
          'Minyakita Botol 1L Standar',
          'cooking_oil',
        ),
        'Minyakita',
      );
    });

    test('calculateBrandShares computes market shares and detects subsidized items', () {
      final rawPurchases = [
        {'name': 'Minyak Goreng Bimoli 2L', 'price': 38000.0},
        {'name': 'Bimoli Special 1L', 'price': 20000.0},
        {'name': 'Minyak SunCo 2L', 'price': 36000.0},
        {'name': 'Minyakita 1L', 'price': 15500.0},
      ];

      final shares = FmcgBrandIntelligenceService.calculateBrandShares(
        category: 'cooking_oil',
        rawPurchases: rawPurchases,
      );

      expect(shares.length, 3); // Bimoli (2), SunCo (1), Minyakita (1)

      final topBrand = shares.first;
      expect(topBrand.brandName, 'Bimoli');
      expect(topBrand.occurrenceCount, 2);
      expect(topBrand.marketSharePercent, 50.0); // 2/4 = 50%
      expect(topBrand.isPrivateLabelOrSubsidized, false);

      final minyakita = shares.firstWhere((s) => s.brandName == 'Minyakita');
      expect(minyakita.marketSharePercent, 25.0);
      expect(minyakita.isPrivateLabelOrSubsidized, true);
    });

    test('evaluateSubstitution calculates trade-down savings percentage', () {
      final substitution = FmcgBrandIntelligenceService.evaluateSubstitution(
        category: 'cooking_oil',
        originalBrand: 'Bimoli',
        originalPrice: 20000.0,
        substitutedBrand: 'Minyakita',
        substitutedPrice: 15000.0,
      );

      expect(substitution.originalBrand, 'Bimoli');
      expect(substitution.substitutedBrand, 'Minyakita');
      // Savings = (20,000 - 15,000) / 20,000 = 25%
      expect(substitution.savingsPercent, 25.0);
    });
  });
}
