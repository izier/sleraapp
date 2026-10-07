import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/domain/entities/market_basket_trend.dart';
import 'package:slera/features/shopping/domain/services/food_security_early_warning_service.dart';

void main() {
  group('FoodSecurityEarlyWarningService Tests', () {
    test('evaluateCommodities flags critical spike when delta >= 15%', () {
      final items = [
        const CommodityTrendItem(
          ingredientId: 'bird_eye_chili',
          name: 'Cabai Rawit Merah',
          baselineQuantity: 1.0,
          unit: 'kg',
          averagePrice: 75000,
          minPrice: 65000,
          maxPrice: 85000,
          estimatedCost: 75000,
          sampleCount: 52,
          kAnonymityMet: true,
          trend: 'rising',
          trendDeltaPercent: 18.2,
        ),
        const CommodityTrendItem(
          ingredientId: 'rice',
          name: 'Beras Medium',
          baselineQuantity: 1.0,
          unit: 'kg',
          averagePrice: 14500,
          minPrice: 14000,
          maxPrice: 15000,
          estimatedCost: 14500,
          sampleCount: 80,
          kAnonymityMet: true,
          trend: 'stable',
          trendDeltaPercent: 1.0,
        ),
      ];

      final alerts = FoodSecurityEarlyWarningService.evaluateCommodities(items);
      expect(alerts.length, 2);

      final chili = alerts.firstWhere(
        (a) => a.ingredientId == 'bird_eye_chili',
      );
      expect(chili.alertLevel, FoodSecurityAlertLevel.siaga);
      expect(chili.recommendedIntervention, contains('Operasi Pasar'));

      final rice = alerts.firstWhere((a) => a.ingredientId == 'rice');
      expect(rice.alertLevel, FoodSecurityAlertLevel.aman);
      expect(rice.recommendedIntervention, contains('Stabil'));
    });

    test(
      'generateRegionalReport computes overall score and composite alert status',
      () {
        final items = [
          const CommodityTrendItem(
            ingredientId: 'shallot',
            name: 'Bawang Merah',
            baselineQuantity: 1.0,
            unit: 'kg',
            averagePrice: 42000,
            minPrice: 38000,
            maxPrice: 45000,
            estimatedCost: 42000,
            sampleCount: 65,
            kAnonymityMet: true,
            trendDeltaPercent: 16.0, // Critical: -20
          ),
          const CommodityTrendItem(
            ingredientId: 'chicken_egg',
            name: 'Telur Ayam',
            baselineQuantity: 1.0,
            unit: 'kg',
            averagePrice: 29000,
            minPrice: 27000,
            maxPrice: 31000,
            estimatedCost: 29000,
            sampleCount: 55,
            kAnonymityMet: true,
            trendDeltaPercent: 10.0, // Warning: -8
          ),
          const CommodityTrendItem(
            ingredientId: 'cooking_oil',
            name: 'Minyak Goreng',
            baselineQuantity: 1.0,
            unit: 'l',
            averagePrice: 16500,
            minPrice: 16000,
            maxPrice: 17000,
            estimatedCost: 16500,
            sampleCount: 70,
            kAnonymityMet: true,
            trendDeltaPercent: -1.5,
          ),
        ];

        final report = FoodSecurityEarlyWarningService.generateRegionalReport(
          region: 'DKI Jakarta',
          city: 'Jakarta Selatan',
          items: items,
        );

        expect(report.region, 'DKI Jakarta');
        expect(report.city, 'Jakarta Selatan');
        expect(report.criticalSpikeCount, 1);
        expect(report.warningCount, 1);
        // Score: 100 - 20 - 8 = 72
        expect(report.overallScore, 72.0);
        expect(report.alertLevel, FoodSecurityAlertLevel.waspada);
        expect(report.kAnonymityMet, true);
      },
    );

    test(
      'generateRegionalReport triggers siaga when 2 critical spikes occur',
      () {
        final items = [
          const CommodityTrendItem(
            ingredientId: 'bird_eye_chili',
            name: 'Cabai Rawit Merah',
            baselineQuantity: 1.0,
            unit: 'kg',
            averagePrice: 75000,
            minPrice: 65000,
            maxPrice: 85000,
            estimatedCost: 75000,
            sampleCount: 52,
            kAnonymityMet: true,
            trendDeltaPercent: 25.0, // Critical
          ),
          const CommodityTrendItem(
            ingredientId: 'red_chili',
            name: 'Cabai Merah Keriting',
            baselineQuantity: 1.0,
            unit: 'kg',
            averagePrice: 60000,
            minPrice: 50000,
            maxPrice: 70000,
            estimatedCost: 60000,
            sampleCount: 55,
            kAnonymityMet: true,
            trendDeltaPercent: 19.5, // Critical
          ),
        ];

        final report = FoodSecurityEarlyWarningService.generateRegionalReport(
          region: 'Jawa Barat',
          city: 'Bandung',
          items: items,
        );

        expect(report.criticalSpikeCount, 2);
        expect(report.overallScore, 60.0);
        expect(report.alertLevel, FoodSecurityAlertLevel.siaga);
      },
    );
  });
}
