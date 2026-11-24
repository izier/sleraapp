import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/shopping/domain/entities/market_basket_trend.dart';
import 'package:slera/features/shopping/domain/entities/regional_price_index.dart';
import 'package:slera/features/shopping/presentation/providers/market_trends_provider.dart';
import 'package:slera/features/shopping/presentation/widgets/subwidgets/slera_market_radar_sheet.dart';
import 'package:slera/shared/widgets/inputs/app_search_bar.dart';
import 'package:slera/l10n/app_localizations.dart';

MarketBasketTrend _buildSampleSembakoTrend() {
  return const MarketBasketTrend(
    id: 'test_sembako',
    basketId: 'sembako',
    basketName: '9 Bahan Pokok',
    region: 'DKI Jakarta',
    city: 'Jakarta Selatan',
    currency: 'IDR',
    basketCost: 385000,
    minBasketCost: 350000,
    maxBasketCost: 440000,
    itemCount: 9,
    coveredItemCount: 9,
    coveragePercent: 100.0,
    totalSamples: 124,
    kAnonymityMet: true,
    commodities: [
      CommodityTrendItem(
        ingredientId: 'rice',
        name: 'Beras Premium',
        baselineQuantity: 5.0,
        unit: 'kg',
        averagePrice: 15500,
        minPrice: 14000,
        maxPrice: 17500,
        estimatedCost: 77500,
        sampleCount: 124,
        kAnonymityMet: true,
        trend: 'rising',
        trendDeltaPercent: 1.97,
      ),
      CommodityTrendItem(
        ingredientId: 'cooking_oil',
        name: 'Minyak Goreng',
        baselineQuantity: 2.0,
        unit: 'l',
        averagePrice: 18500,
        minPrice: 16500,
        maxPrice: 21000,
        estimatedCost: 37000,
        sampleCount: 98,
        kAnonymityMet: true,
        trend: 'stable',
        trendDeltaPercent: 0.0,
      ),
      CommodityTrendItem(
        ingredientId: 'chicken_egg',
        name: 'Telur Ayam Ras',
        baselineQuantity: 1.0,
        unit: 'kg',
        averagePrice: 28000,
        minPrice: 26000,
        maxPrice: 31000,
        estimatedCost: 28000,
        sampleCount: 110,
        kAnonymityMet: true,
        trend: 'rising',
        trendDeltaPercent: 3.7,
      ),
      CommodityTrendItem(
        ingredientId: 'chili_red',
        name: 'Cabai Merah Keriting',
        baselineQuantity: 1.0,
        unit: 'kg',
        averagePrice: 45000,
        minPrice: 38000,
        maxPrice: 55000,
        estimatedCost: 45000,
        sampleCount: 75,
        kAnonymityMet: true,
        trend: 'falling',
        trendDeltaPercent: -4.26,
      ),
    ],
    storeComparison: {
      'traditional_market': StoreTypeBasketCost(
        storeType: 'traditional_market',
        basketCost: 385000,
        coveredCount: 9,
        sampleCount: 124,
        savingsVsSupermarketPercent: 16.3,
      ),
      'supermarket': StoreTypeBasketCost(
        storeType: 'supermarket',
        basketCost: 460000,
        coveredCount: 9,
        sampleCount: 88,
        savingsVsSupermarketPercent: 0.0,
      ),
    },
  );
}

final _sampleIndices = [
  const RegionalPriceIndex(
    id: 'idx_rice',
    ingredientId: 'rice',
    ingredient: 'Beras Premium',
    region: 'dki jakarta',
    averagePrice: 15500,
    minPrice: 14000,
    maxPrice: 17500,
    unit: 'kg',
    lastPrice: 15800,
    category: 'pantry',
  ),
  const RegionalPriceIndex(
    id: 'idx_chili',
    ingredientId: 'bird_eye_chili',
    ingredient: 'Cabai Rawit Merah',
    region: 'dki jakarta',
    averagePrice: 65000,
    minPrice: 55000,
    maxPrice: 80000,
    unit: 'kg',
    lastPrice: 72000,
    category: 'produce',
  ),
];

Widget _buildTestableWidget(Widget child, {Locale locale = const Locale('id')}) {
  return ProviderScope(
    overrides: [
      regionalMarketBasketProvider('sembako').overrideWith(
        (ref) => _buildSampleSembakoTrend(),
      ),
      allRegionalPriceIndicesProvider.overrideWith(
        (ref) => _sampleIndices,
      ),
    ],
    child: MaterialApp(
      locale: locale,
      theme: ThemeData.light().copyWith(
        extensions: const [AppThemeExtension.light],
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  group('MarketBasketTrend & RegionalMarketBasketProvider', () {
    test('sample sembako trend contains staple commodities and market spread', () {
      final trend = _buildSampleSembakoTrend();

      expect(trend.basketId, 'sembako');
      expect(trend.commodities.length, 4);
      expect(trend.coveredItemCount, 9);
      expect(trend.coveragePercent, 100.0);

      // Check store comparison
      final trad = trend.storeComparison['traditional_market'];
      final supermarket = trend.storeComparison['supermarket'];
      expect(trad, isNotNull);
      expect(supermarket, isNotNull);
      expect(trad!.savingsVsSupermarketPercent, greaterThan(15.0));
      expect(trad.basketCost, lessThan(supermarket!.basketCost));

      // Check key commodity trends
      final rice = trend.commodities.firstWhere((c) => c.ingredientId == 'rice');
      expect(rice.name, 'Beras Premium');
      expect(rice.trend, 'rising');

      final chili = trend.commodities.firstWhere((c) => c.ingredientId == 'chili_red');
      expect(chili.name, 'Cabai Merah Keriting');
      expect(chili.trend, 'falling');
    });
  });

  group('SleraMarketRadarSheet Widget Tests', () {
    testWidgets('renders commodity directory with search, movers, and category chips (Indonesian)', (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(const SleraMarketRadarSheet(), locale: const Locale('id')),
      );
      await tester.pumpAndSettle();

      // Verify search field exists
      expect(find.byType(AppSearchBar), findsOneWidget);

      // Verify category chips exist in Indonesian
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Komoditas Strategis'), findsOneWidget);

      // Verify commodity items render in Tab 0
      expect(find.text('Beras Premium'), findsWidgets);
      expect(find.text('Cabai Rawit Merah'), findsWidgets);
    });

    testWidgets('switches to 9 Bahan Pokok tab and renders store spread comparison (Indonesian)', (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(const SleraMarketRadarSheet(), locale: const Locale('id')),
      );
      await tester.pumpAndSettle();

      // Tap 9 Bahan Pokok tab
      await tester.tap(find.text('9 Bahan Pokok'));
      await tester.pumpAndSettle();

      // Verify header and radar live badge
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('9 Bahan Pokok (Sembako)'), findsOneWidget);

      // Verify traditional market savings
      expect(find.text('Pasar Tradisional'), findsOneWidget);
      expect(find.text('Supermarket'), findsOneWidget);

      // Verify commodities listed
      expect(find.text('Beras Premium'), findsOneWidget);
      expect(find.text('Minyak Goreng'), findsOneWidget);
      expect(find.text('Telur Ayam Ras'), findsOneWidget);
    });

    testWidgets('renders properly with English localization', (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(const SleraMarketRadarSheet(), locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      // Category chips in English
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Strategic Commodities'), findsOneWidget);

      // Switch to staples tab in English
      await tester.tap(find.text('9 Essential Staples'));
      await tester.pumpAndSettle();

      expect(find.text('Traditional Market'), findsOneWidget);
      expect(find.text('Supermarket'), findsOneWidget);
      expect(find.text('9 Essential Staples (Sembako)'), findsOneWidget);
    });
  });
}
