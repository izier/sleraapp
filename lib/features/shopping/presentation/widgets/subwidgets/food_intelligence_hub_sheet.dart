import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../recipe/presentation/widgets/price_contribution_sheet.dart';
import '../../../domain/entities/market_basket_trend.dart';
import '../../../domain/services/food_security_early_warning_service.dart';
import '../../providers/market_trends_provider.dart';

/// Full-scale Food Intelligence Hub connecting Households, Commercial F&B,
/// Retail/FMCG brands, and Municipal/National Governments.
class FoodIntelligenceHubSheet extends ConsumerStatefulWidget {
  const FoodIntelligenceHubSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppBottomSheet.show(
      context: context,
      title: 'Food Intelligence Hub',
      useNavbarPadding: true,
      child: const FoodIntelligenceHubSheet(),
    );
  }

  @override
  ConsumerState<FoodIntelligenceHubSheet> createState() =>
      _FoodIntelligenceHubSheetState();
}

class _FoodIntelligenceHubSheetState
    extends ConsumerState<FoodIntelligenceHubSheet> {
  int _selectedPersonaIndex =
      0; // 0 = Individu, 1 = FnB, 2 = Ritel/FMCG, 3 = Pemerintah

  // Commercial simulation state
  final int _simulatedServings = 50;
  final double _simulatedCogsPerServing = 18500;
  double _simulatedYield = 90.0;
  final double _simulatedMargin = 40.0;

  String _formatCurrency(double amount, String currency) {
    final symbol = currency == 'IDR'
        ? 'Rp'
        : (currency == 'USD' ? '\$' : '$currency ');
    return NumberFormat.currency(
      symbol: symbol,
      decimalDigits: amount % 1 == 0 ? 0 : 2,
      locale: currency == 'IDR' ? 'id_ID' : 'en_US',
    ).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final currency = personalization.currency.isEmpty
        ? 'IDR'
        : personalization.currency;
    final basketAsync = ref.watch(regionalMarketBasketProvider('sembako'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Persona Segmented Switcher
        Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.5,
            ),
            borderRadius: AppRadius.pillRadius,
          ),
          child: Row(
            children: [
              _buildPersonaTab(
                0,
                'Rumah Tangga',
                CupertinoIcons.house_fill,
                theme,
              ),
              _buildPersonaTab(
                1,
                'Bisnis & FnB',
                CupertinoIcons.briefcase_fill,
                theme,
              ),
              _buildPersonaTab(
                2,
                'Ritel & FMCG',
                CupertinoIcons.cart_fill,
                theme,
              ),
              _buildPersonaTab(
                3,
                'Pemerintah',
                CupertinoIcons.shield_fill,
                theme,
              ),
            ],
          ),
        ),

        // Persona Dynamic View
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: switch (_selectedPersonaIndex) {
            0 => _buildHouseholdEconomyView(theme, currency),
            1 => _buildCommercialFnbView(theme, currency),
            2 => _buildRetailFmcgView(theme, currency, basketAsync),
            3 => _buildGovernmentFoodSecurityView(theme, currency, basketAsync),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }

  Widget _buildPersonaTab(
    int index,
    String label,
    IconData icon,
    ThemeData theme,
  ) {
    final isSelected = _selectedPersonaIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPersonaIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.surface
                : AppColors.transparent,
            borderRadius: AppRadius.pillRadius,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: theme.shadowColor.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: isSelected
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 1. Rumah Tangga (Individual Cook)
  Widget _buildHouseholdEconomyView(ThemeData theme, String currency) {
    return Column(
      key: const ValueKey('household_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Indeks Belanja Rumah Tangga',
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: Text(
                      'HEMAT ~18%',
                      style: AppTypography.caption2.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Estimasi Penghematan Dapur: ${_formatCurrency(145000, currency)}/bulan',
                style: AppTypography.title3Emphasized,
              ),
              const SizedBox(height: 4),
              Text(
                'Berdasarkan konsumsi bahan sebelum kadaluarsa dan belanja komoditas di pasar lokal.',
                style: AppTypography.caption1.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildMetricTile(
          theme: theme,
          title: 'Laju Inflasi Belanja Pribadi',
          value: '+2.8%',
          subtitle:
              'Lebih rendah dari rata-rata kota (+4.1%) berkat substitusi bahan cerdas.',
          icon: CupertinoIcons.chart_bar_alt_fill,
          color: AppColors.success,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildMetricTile(
          theme: theme,
          title: 'Peluang Substitusi Hemat',
          value: 'Daging Sapi ➔ Ayam Fillet',
          subtitle:
              'Potensi hemat hingga 45% per menu tanpa mengurangi target protein keluarga.',
          icon: CupertinoIcons.arrow_2_squarepath,
          color: theme.colorScheme.primary,
        ),
      ],
    );
  }

  // 2. Bisnis & FnB (Restoran, Katering, Warung Makan)
  Widget _buildCommercialFnbView(ThemeData theme, String currency) {
    final yieldAdjustedCogs = _simulatedYield > 0
        ? _simulatedCogsPerServing / (_simulatedYield / 100.0)
        : _simulatedCogsPerServing;
    const packaging = 2500.0;
    final overhead = yieldAdjustedCogs * 0.10;
    final totalCogsPerPortion = yieldAdjustedCogs + packaging + overhead;
    final marginDecimal = (_simulatedMargin / 100.0).clamp(0.1, 0.9);
    final sellingPrice = totalCogsPerPortion / (1.0 - marginDecimal);
    final roundedSellingPrice = (sellingPrice / 500).ceil() * 500.0;
    final totalBatchRevenue = roundedSellingPrice * _simulatedServings;
    final totalBatchCost = totalCogsPerPortion * _simulatedServings;
    final totalBatchProfit = totalBatchRevenue - totalBatchCost;

    return Column(
      key: const ValueKey('commercial_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.secondaryContainer.withValues(alpha: 0.35),
                theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.secondary.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kalkulator HPP & Rendemen Dapur',
                    style: AppTypography.subheadlineEmphasized,
                  ),
                  Text(
                    '$_simulatedServings Porsi',
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rekomendasi Harga Jual',
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${_formatCurrency(roundedSellingPrice, currency)} / porsi',
                        style: AppTypography.title3Emphasized.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Gross Profit Pesanan',
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        _formatCurrency(totalBatchProfit, currency),
                        style: AppTypography.title3Emphasized.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Rendemen Selector
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Faktor Rendemen / Yield Dapur',
              style: AppTypography.caption1Emphasized,
            ),
            Text(
              '${_simulatedYield.toInt()}%',
              style: AppTypography.caption1Emphasized,
            ),
          ],
        ),
        Slider(
          value: _simulatedYield,
          min: 70.0,
          max: 100.0,
          divisions: 6,
          label: '${_simulatedYield.toInt()}%',
          onChanged: (val) => setState(() => _simulatedYield = val),
        ),

        // Action: Submit Wholesale Price
        OutlinedButton.icon(
          onPressed: () {
            PriceContributionSheet.show(context, 'Daging Sapi / Beras', 'kg');
          },
          icon: const Icon(CupertinoIcons.doc_text, size: 16),
          label: const Text('Input Nota Grosir / Supplier Supplier'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          ),
        ),
      ],
    );
  }

  // 3. Ritel & FMCG (Modern Trade & Brands)
  Widget _buildRetailFmcgView(
    ThemeData theme,
    String currency,
    AsyncValue<MarketBasketTrend> basketAsync,
  ) {
    return Column(
      key: const ValueKey('retail_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        basketAsync.when(
          data: (trend) {
            final trad = trend.storeComparison['traditional_market'];
            final supermarket = trend.storeComparison['supermarket'];
            final wholesale = trend.storeComparison['wholesale'];

            return Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.3,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Diferensiasi Harga Saluran Ritel (Sembako)',
                    style: AppTypography.subheadlineEmphasized,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildChannelRow(
                    'Pasar Tradisional',
                    trad?.basketCost ?? 0,
                    currency,
                    theme,
                    isCheapest: true,
                  ),
                  const Divider(height: 12),
                  _buildChannelRow(
                    'Supermarket / Modern Trade',
                    supermarket?.basketCost ?? 0,
                    currency,
                    theme,
                  ),
                  const Divider(height: 12),
                  _buildChannelRow(
                    'Grosir / Distributor',
                    wholesale?.basketCost ?? 0,
                    currency,
                    theme,
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: AppleSmallLoadingIndicator()),
          error: (e, _) => Text('Gagal memuat radar ritel: $e'),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildMetricTile(
          theme: theme,
          title: 'Penetrasi Merek Minyak Goreng (FMCG)',
          value: 'Bimoli 38% · SunCo 26% · Minyakita 22%',
          subtitle:
              'Pergeseran konsumen ke Minyakita naik 7% saat harga CPO melambung.',
          icon: CupertinoIcons.tag_fill,
          color: theme.colorScheme.primary,
        ),
      ],
    );
  }

  // 4. Pemerintah & Ketahanan Pangan (Badan Pangan Nasional / TPID)
  Widget _buildGovernmentFoodSecurityView(
    ThemeData theme,
    String currency,
    AsyncValue<MarketBasketTrend> basketAsync,
  ) {
    return Column(
      key: const ValueKey('gov_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        basketAsync.when(
          data: (trend) {
            final report =
                FoodSecurityEarlyWarningService.generateRegionalReport(
                  region: trend.region,
                  city: trend.city,
                  items: trend.commodities,
                );

            final alertColor = switch (report.alertLevel) {
              FoodSecurityAlertLevel.aman => AppColors.success,
              FoodSecurityAlertLevel.waspada => AppColors.warning,
              FoodSecurityAlertLevel.siaga => AppColors.error,
            };

            final alertBadge = switch (report.alertLevel) {
              FoodSecurityAlertLevel.aman => 'STATUS: AMAN',
              FoodSecurityAlertLevel.waspada => 'STATUS: WASPADA',
              FoodSecurityAlertLevel.siaga => 'STATUS: SIAGA KRITIS',
            };

            return Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: alertColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: alertColor.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Indeks Kerentanan Pangan (IKP)',
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: alertColor,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: alertColor,
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: Text(
                          alertBadge,
                          style: AppTypography.caption2.copyWith(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Skor Stabilitas Pangan: ${report.overallScore.toStringAsFixed(0)} / 100',
                    style: AppTypography.title3Emphasized,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${report.criticalSpikeCount} komoditas melonjak ekstrem (>15%), ${report.warningCount} dalam pemantauan waspada.',
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        report.kAnonymityMet
                            ? CupertinoIcons.checkmark_shield_fill
                            : CupertinoIcons.exclamationmark_shield_fill,
                        size: 13,
                        color: report.kAnonymityMet
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        report.kAnonymityMet
                            ? 'Standar K-Anonymity (k >= 50) terpenuhi'
                            : 'Sampel regional sedang dihimpun',
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: AppleSmallLoadingIndicator()),
          error: (e, _) => Text('Gagal memuat status ketahanan pangan: $e'),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          '11 Komoditas Strategis Nasional (Badan Pangan)',
          style: AppTypography.caption1Emphasized.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.3,
            ),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            children: [
              _buildGovCommodityRow(
                'Beras Medium',
                'Rp 14.500/kg',
                '+1.2%',
                false,
              ),
              const Divider(height: 8),
              _buildGovCommodityRow(
                'Cabai Rawit Merah',
                'Rp 65.000/kg',
                '+18.4%',
                true,
              ),
              const Divider(height: 8),
              _buildGovCommodityRow(
                'Telur Ayam Ras',
                'Rp 28.500/kg',
                '+3.5%',
                false,
              ),
              const Divider(height: 8),
              _buildGovCommodityRow(
                'Minyak Goreng',
                'Rp 16.500/L',
                '-0.8%',
                false,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChannelRow(
    String channel,
    double cost,
    String currency,
    ThemeData theme, {
    bool isCheapest = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(channel, style: AppTypography.caption1),
            if (isCheapest) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  'TERHEMAT',
                  style: AppTypography.caption2.copyWith(
                    color: AppColors.success,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          cost > 0 ? _formatCurrency(cost, currency) : '-',
          style: AppTypography.caption1Emphasized,
        ),
      ],
    );
  }

  Widget _buildGovCommodityRow(
    String name,
    String price,
    String delta,
    bool isSpike,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(name, style: AppTypography.caption1),
        Row(
          children: [
            Text(price, style: AppTypography.caption1Emphasized),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: isSpike
                    ? AppColors.error.withValues(alpha: 0.15)
                    : AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                delta,
                style: AppTypography.caption2.copyWith(
                  color: isSpike ? AppColors.error : AppColors.success,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required ThemeData theme,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.35,
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: AppTypography.subheadlineEmphasized),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.caption2.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
