import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/shopping/presentation/providers/market_trends_provider.dart';
import 'package:slera/features/shopping/presentation/widgets/subwidgets/slera_market_radar_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';

Widget _buildTestableWidget(Widget child) {
  return ProviderScope(
    overrides: [
      regionalMarketBasketProvider('sembako').overrideWith(
        (ref) => createDefaultSembakoTrend(
          region: 'indonesia',
          currency: 'IDR',
        ),
      ),
    ],
    child: MaterialApp(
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
    test('default sembako trend contains 9 staple commodities and market spread', () {
      final trend = createDefaultSembakoTrend(
        region: 'indonesia',
        currency: 'IDR',
      );

      expect(trend.basketId, 'sembako');
      expect(trend.commodities.length, 9);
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
    testWidgets('renders commodities, spread comparison and live radar indicator', (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(const SleraMarketRadarSheet()),
      );
      await tester.pumpAndSettle();

      // Verify header and radar live badge
      expect(find.text('Radar Live'), findsOneWidget);
      expect(find.text('9 Bahan Pokok (Sembako)'), findsOneWidget);

      // Verify traditional market savings
      expect(find.text('Pasar Tradisional'), findsOneWidget);
      expect(find.text('Supermarket'), findsOneWidget);
      expect(find.textContaining('cheaper than supermarkets'), findsOneWidget);

      // Verify commodities listed
      expect(find.text('Beras Premium'), findsOneWidget);
      expect(find.text('Minyak Goreng'), findsOneWidget);
      expect(find.text('Telur Ayam Ras'), findsOneWidget);
      expect(find.text('Cabai Merah Keriting'), findsOneWidget);
    });
  });
}
