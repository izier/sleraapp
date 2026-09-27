import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/domain/entities/market_basket_trend.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/domain/services/regional_price_index_service.dart';

void main() {
  group('RegionalPriceIndex Trend & K-Anonymity Tests', () {
    test('computes rising price trend when lastPrice exceeds average by > 5%', () {
      const index = RegionalPriceIndex(
        id: 'rice_indonesia',
        ingredientId: 'rice',
        ingredient: 'Beras',
        region: 'Indonesia',
        averagePrice: 14000,
        minPrice: 13000,
        maxPrice: 16000,
        lastPrice: 15400, // +10% over average
        unit: 'kg',
        currency: 'IDR',
        sampleCount: 8,
      );

      expect(index.priceTrend, equals('rising'));
      expect(index.priceTrendDeltaPercent, equals(10.0));
      expect(index.isKAnonymityMet, isTrue);

      final evaluated = RegionalPriceIndexService.evaluatePriceTrend(index);
      expect(evaluated.trend, equals('rising'));
      expect(evaluated.deltaPercent, equals(10.0));
    });

    test('computes falling price trend when lastPrice drops by > 5%', () {
      const index = RegionalPriceIndex(
        id: 'chili_indonesia',
        ingredientId: 'chili',
        ingredient: 'Cabai Rawit',
        region: 'Indonesia',
        averagePrice: 50000,
        minPrice: 40000,
        maxPrice: 60000,
        lastPrice: 45000, // -10% under average
        unit: 'kg',
        currency: 'IDR',
        sampleCount: 12,
      );

      expect(index.priceTrend, equals('falling'));
      expect(index.priceTrendDeltaPercent, equals(-10.0));
      expect(index.isKAnonymityMet, isTrue);
    });

    test('computes stable price trend when delta is within +/- 5%', () {
      const index = RegionalPriceIndex(
        id: 'oil_indonesia',
        ingredientId: 'cooking_oil',
        ingredient: 'Minyak Goreng',
        region: 'Indonesia',
        averagePrice: 18000,
        minPrice: 16000,
        maxPrice: 20000,
        lastPrice: 18360, // +2% over average
        unit: 'l',
        currency: 'IDR',
        sampleCount: 2, // < 3 samples
      );

      expect(index.priceTrend, equals('stable'));
      expect(index.priceTrendDeltaPercent, equals(2.0));
      // Under minimum threshold of 3 samples
      expect(index.isKAnonymityMet, isFalse);
    });
  });

  group('RegionalPriceIndexService Basket & Store Calculations', () {
    test('calculateMarketBasketCost computes weighted baseline cost', () {
      final indices = [
        const RegionalPriceIndex(
          id: 'rice_indonesia',
          ingredientId: 'rice',
          ingredient: 'Beras',
          region: 'Indonesia',
          averagePrice: 14000,
          minPrice: 13000,
          maxPrice: 15000,
          unit: 'kg',
          currency: 'IDR',
          sampleCount: 5,
        ),
        const RegionalPriceIndex(
          id: 'cooking_oil_indonesia',
          ingredientId: 'cooking_oil',
          ingredient: 'Minyak Goreng',
          region: 'Indonesia',
          averagePrice: 18000,
          minPrice: 17000,
          maxPrice: 20000,
          unit: 'l',
          currency: 'IDR',
          sampleCount: 6,
        ),
      ];

      // 5 kg of rice (5 * 14000 = 70,000) + 2 L of oil (2 * 18000 = 36,000) = 106,000
      final total = RegionalPriceIndexService.calculateMarketBasketCost(
        indices: indices,
        baselineQuantities: {
          'rice': 5.0,
          'cooking_oil': 2.0,
        },
      );

      expect(total, equals(106000.0));
    });

    test('compareStoreSavings computes percentage saved between store types', () {
      // Supermarket basket: 120,000 vs Traditional Market basket: 96,000 -> 20% saved
      final savings = RegionalPriceIndexService.compareStoreSavings(
        referenceCost: 120000,
        comparisonCost: 96000,
      );

      expect(savings, equals(20.0));
    });
  });

  group('MarketBasketTrend Entity Deserialization', () {
    test('parses fromMap including commodities, store comparison, and k-anonymity', () {
      final rawData = {
        'basketId': 'sembako',
        'basketName': 'Sembako (9 Bahan Pokok)',
        'region': 'Indonesia',
        'city': 'Bandung',
        'currency': 'IDR',
        'basketCost': 145000.0,
        'minBasketCost': 130000.0,
        'maxBasketCost': 160000.0,
        'itemCount': 10,
        'coveredItemCount': 3,
        'coveragePercent': 30.0,
        'totalSamples': 18,
        'kAnonymityMet': true,
        'trustLevel': 'growing',
        'commodities': [
          {
            'ingredientId': 'rice',
            'name': 'Beras',
            'baselineQuantity': 5.0,
            'unit': 'kg',
            'averagePrice': 14000.0,
            'minPrice': 13000.0,
            'maxPrice': 15000.0,
            'lastPrice': 14500.0,
            'estimatedCost': 70000.0,
            'sampleCount': 8,
            'kAnonymityMet': true,
            'trend': 'stable',
            'trendDeltaPercent': 3.6,
          },
        ],
        'storeComparison': {
          'traditional_market': {
            'basketCost': 125000.0,
            'coveredCount': 3,
            'sampleCount': 8,
            'savingsVsSupermarketPercent': 18.5,
          },
        },
      };

      final trend = MarketBasketTrend.fromMap('indonesia_bandung_sembako', rawData);

      expect(trend.id, equals('indonesia_bandung_sembako'));
      expect(trend.basketId, equals('sembako'));
      expect(trend.basketCost, equals(145000.0));
      expect(trend.kAnonymityMet, isTrue);
      expect(trend.commodities.length, equals(1));
      expect(trend.commodities.first.name, equals('Beras'));
      expect(trend.commodities.first.trend, equals('stable'));

      expect(trend.storeComparison.containsKey('traditional_market'), isTrue);
      final tm = trend.storeComparison['traditional_market']!;
      expect(tm.basketCost, equals(125000.0));
      expect(tm.savingsVsSupermarketPercent, equals(18.5));
    });
  });
}
