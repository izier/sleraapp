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

    test('detectBrand supports dynamic and cached brand dictionaries', () {
      final customDict = {
        'cooking_oil': ['Barco', 'Kelapa Hijau'],
      };

      expect(
        FmcgBrandIntelligenceService.detectBrand(
          'Minyak Kelapa Barco 1L',
          'cooking_oil',
          customDictionary: customDict,
        ),
        'Barco',
      );

      // Updates cached dictionary globally
      FmcgBrandIntelligenceService.setCachedBrandDictionary({
        'cooking_oil': ['Barco', 'SunCo'],
      });
      expect(
        FmcgBrandIntelligenceService.detectBrand(
          'Minyak Kelapa Barco 1L',
          'cooking_oil',
        ),
        'Barco',
      );

      // Restore baseline
      FmcgBrandIntelligenceService.setCachedBrandDictionary(
        FmcgBrandIntelligenceService.baselineBrandDictionary,
      );
    });

    test(
      'calculateBrandShares computes market shares and detects subsidized items',
      () {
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
      },
    );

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

    test('UserBrandPurchaseTelemetry serializes telemetry payload correctly', () {
      final telemetry = UserBrandPurchaseTelemetry(
        brandName: 'Bimoli',
        category: 'cooking_oil',
        price: 38000.0,
        userId: 'user_123',
        storeName: 'Indomaret',
        timestamp: DateTime(2026, 10, 7),
      );

      final map = telemetry.toMap();
      expect(map['brandName'], 'Bimoli');
      expect(map['category'], 'cooking_oil');
      expect(map['price'], 38000.0);
      expect(map['userId'], 'user_123');
      expect(map['storeName'], 'Indomaret');
      expect(map['timestamp'], isNotNull);
    });
  });
}
