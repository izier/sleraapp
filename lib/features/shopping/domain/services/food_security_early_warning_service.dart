import '../entities/market_basket_trend.dart';

/// Alert status for food commodity price spikes according to national standards.
enum FoodSecurityAlertLevel {
  aman, // Normal / Stable
  waspada, // Warning: 8% to 15% 7-day spike
  siaga, // Critical Alert: > 15% 7-day spike
}

/// A strategic commodity monitored by national food security agencies (e.g. Badan Pangan Nasional).
class StrategicCommodityAlert {
  const StrategicCommodityAlert({
    required this.ingredientId,
    required this.name,
    required this.currentAveragePrice,
    required this.deltaPercent,
    required this.unit,
    required this.sampleCount,
    required this.kAnonymityMet,
    required this.alertLevel,
    required this.recommendedIntervention,
  });

  final String ingredientId;
  final String name;
  final double currentAveragePrice;
  final double deltaPercent;
  final String unit;
  final int sampleCount;
  final bool kAnonymityMet;
  final FoodSecurityAlertLevel alertLevel;
  final String recommendedIntervention;
}

/// Regional Food Security Summary for Municipalities, TPID, and Government Watchdogs.
class RegionalFoodSecurityReport {
  const RegionalFoodSecurityReport({
    required this.region,
    this.city,
    required this.overallScore, // 0 - 100
    required this.alertLevel,
    required this.strategicCommodities,
    required this.criticalSpikeCount,
    required this.warningCount,
    required this.kAnonymityMet,
    required this.generatedAt,
  });

  final String region;
  final String? city;
  final double overallScore;
  final FoodSecurityAlertLevel alertLevel;
  final List<StrategicCommodityAlert> strategicCommodities;
  final int criticalSpikeCount;
  final int warningCount;
  final bool kAnonymityMet;
  final DateTime generatedAt;
}

/// Service that evaluates regional food commodity volatility and early warning signals
/// conforming to Indonesian National Food Agency (Badan Pangan Nasional) and BI TPID parameters.
class FoodSecurityEarlyWarningService {
  const FoodSecurityEarlyWarningService();

  /// 11 Strategic Food Commodities per Badan Pangan Nasional standards.
  static const Set<String> badanPanganStrategicIds = {
    'rice', // Beras Medium / Premium
    'shallot', // Bawang Merah
    'garlic', // Bawang Putih
    'red_chili', // Cabai Merah Keriting
    'bird_eye_chili', // Cabai Rawit Merah
    'beef', // Daging Sapi Murni
    'chicken', // Daging Ayam Ras
    'chicken_egg', // Telur Ayam Ras
    'sugar', // Gula Pasir
    'cooking_oil', // Minyak Goreng Kemasan / Curah
    'wheat_flour', // Tepung Terigu
  };

  /// Evaluates early warning alerts from a list of commodity trend items.
  static List<StrategicCommodityAlert> evaluateCommodities(
    List<CommodityTrendItem> items,
  ) {
    final alerts = <StrategicCommodityAlert>[];

    for (final item in items) {
      final delta = item.trendDeltaPercent;
      FoodSecurityAlertLevel level;
      String intervention;

      if (delta >= 15.0) {
        level = FoodSecurityAlertLevel.siaga;
        intervention =
            'Perlu Operasi Pasar / Fasilitasi Distribusi Pasokan Segera';
      } else if (delta >= 8.0) {
        level = FoodSecurityAlertLevel.waspada;
        intervention = 'Pantau Distribusi Pasar & Stok Pedagang Grosir';
      } else if (delta <= -15.0) {
        level = FoodSecurityAlertLevel.waspada;
        intervention =
            'Waspada Penurunan Harga Ekstrem di Tingkat Petani / Peternak';
      } else {
        level = FoodSecurityAlertLevel.aman;
        intervention = 'Stok & Harga Terpantau Stabil';
      }

      alerts.add(
        StrategicCommodityAlert(
          ingredientId: item.ingredientId,
          name: item.name,
          currentAveragePrice: item.averagePrice,
          deltaPercent: delta,
          unit: item.unit,
          sampleCount: item.sampleCount,
          kAnonymityMet: item.kAnonymityMet,
          alertLevel: level,
          recommendedIntervention: intervention,
        ),
      );
    }

    return alerts;
  }

  /// Evaluates comprehensive regional food security health score (0 - 100).
  /// 100 = perfectly stable; < 60 = high vulnerability.
  static RegionalFoodSecurityReport generateRegionalReport({
    required String region,
    String? city,
    required List<CommodityTrendItem> items,
    DateTime? timestamp,
  }) {
    final alerts = evaluateCommodities(items);
    int criticalCount = 0;
    int warningCount = 0;
    bool allKMet = true;

    for (final a in alerts) {
      if (a.alertLevel == FoodSecurityAlertLevel.siaga) {
        criticalCount++;
      } else if (a.alertLevel == FoodSecurityAlertLevel.waspada) {
        warningCount++;
      }
      if (!a.kAnonymityMet) {
        allKMet = false;
      }
    }

    // Deduction score: start at 100, deduct 20 for critical, 8 for warning
    var score = 100.0 - (criticalCount * 20.0) - (warningCount * 8.0);
    score = score.clamp(0.0, 100.0);

    FoodSecurityAlertLevel regionalLevel;
    if (criticalCount >= 2 || score < 60.0) {
      regionalLevel = FoodSecurityAlertLevel.siaga;
    } else if (criticalCount >= 1 || warningCount >= 2 || score < 80.0) {
      regionalLevel = FoodSecurityAlertLevel.waspada;
    } else {
      regionalLevel = FoodSecurityAlertLevel.aman;
    }

    return RegionalFoodSecurityReport(
      region: region,
      city: city,
      overallScore: score,
      alertLevel: regionalLevel,
      strategicCommodities: alerts,
      criticalSpikeCount: criticalCount,
      warningCount: warningCount,
      kAnonymityMet: allKMet,
      generatedAt: timestamp ?? DateTime.now(),
    );
  }
}
