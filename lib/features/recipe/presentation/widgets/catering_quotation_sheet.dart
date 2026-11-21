import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import 'recipe_cost_tier_breakdown_sheet.dart';

final Map<String, NumberFormat> _cateringCurrencyFormatCache = {};

class CateringQuotationSheet extends StatelessWidget {
  const CateringQuotationSheet({
    super.key,
    required this.recipeTitle,
    required this.servings,
    required this.sellingPricePerServing,
    required this.cogsPerServing,
    required this.grandTotalCogs,
    required this.currency,
    required this.personalization,
    required this.topCostDrivers,
    required this.scale,
  });

  final String recipeTitle;
  final int servings;
  final double sellingPricePerServing;
  final double cogsPerServing;
  final double grandTotalCogs;
  final String currency;
  final UserPersonalization personalization;
  final List<IngredientTierBreakdown> topCostDrivers;
  final double scale;

  static Future<void> show(
    BuildContext context, {
    required String recipeTitle,
    required int servings,
    required double sellingPricePerServing,
    required double cogsPerServing,
    required double grandTotalCogs,
    required String currency,
    required UserPersonalization personalization,
    required List<IngredientTierBreakdown> topCostDrivers,
    required double scale,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: t.exportQuotationTitle,
      child: CateringQuotationSheet(
        recipeTitle: recipeTitle,
        servings: servings,
        sellingPricePerServing: sellingPricePerServing,
        cogsPerServing: cogsPerServing,
        grandTotalCogs: grandTotalCogs,
        currency: currency,
        personalization: personalization,
        topCostDrivers: topCostDrivers,
        scale: scale,
      ),
    );
  }

  String _formatCurrency(double amount) {
    final resolved = currency.isEmpty ? personalization.currency : currency;
    final symbol = resolved == 'IDR'
        ? 'Rp'
        : (resolved == 'USD' ? '\$' : '$resolved ');
    if (amount <= 0) {
      return symbol == 'Rp' ? 'Rp 0' : '$symbol 0';
    }
    final decimalDigits = amount % 1 == 0 ? 0 : 2;
    final locale = resolved == 'IDR' ? 'id_ID' : 'en_US';
    final cacheKey = '$locale|$symbol|$decimalDigits';
    return _cateringCurrencyFormatCache
        .putIfAbsent(
          cacheKey,
          () => NumberFormat.currency(
            symbol: symbol,
            decimalDigits: decimalDigits,
            locale: locale,
          ),
        )
        .format(amount);
  }

  String _buildFormattedQuotationText(AppLocalizations t) {
    final totalQuotation = sellingPricePerServing * servings;
    final foodCostPct = sellingPricePerServing > 0
        ? (cogsPerServing / sellingPricePerServing) * 100
        : 0.0;
    final grossProfitPerServing = sellingPricePerServing - cogsPerServing;
    final batchGrossProfit = grossProfitPerServing * servings;
    final grossMarginPct = sellingPricePerServing > 0
        ? (grossProfitPerServing / sellingPricePerServing) * 100
        : 0.0;

    final buffer = StringBuffer();
    buffer.writeln(t.quotationSummaryTitle);
    buffer.writeln('----------------------------------------');
    buffer.writeln(t.quotationMenuLabel(recipeTitle));
    buffer.writeln(t.quotationVolumeLabel(servings));
    buffer.writeln(
      t.quotationSellingPriceLabel(_formatCurrency(sellingPricePerServing)),
    );
    buffer.writeln(t.quotationTotalValueLabel(_formatCurrency(totalQuotation)));
    buffer.writeln('----------------------------------------');
    buffer.writeln(t.quotationFinancialAnalysisTitle);
    buffer.writeln(
      t.quotationEstimatedCogsLabel(
        _formatCurrency(cogsPerServing),
        foodCostPct.toStringAsFixed(1),
      ),
    );
    buffer.writeln(t.quotationTotalCogsLabel(_formatCurrency(grandTotalCogs)));
    buffer.writeln(
      t.quotationProjectedProfitLabel(
        _formatCurrency(batchGrossProfit),
        grossMarginPct.toStringAsFixed(1),
      ),
    );

    if (topCostDrivers.isNotEmpty) {
      buffer.writeln('----------------------------------------');
      buffer.writeln(t.quotationTopDriversTitle);
      for (var i = 0; i < topCostDrivers.length && i < 5; i++) {
        final b = topCostDrivers[i];
        final itemCost = (b.activePrice ?? 0.0) * scale;
        final pct = grandTotalCogs > 0
            ? (itemCost / grandTotalCogs) * 100
            : 0.0;
        buffer.writeln(
          '• ${b.ingredientName}: ${_formatCurrency(itemCost)} (${pct.toStringAsFixed(1)}%)',
        );
      }
    }
    buffer.writeln('----------------------------------------');
    buffer.writeln(t.quotationCreatedWithSlera);
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    final totalQuotation = sellingPricePerServing * servings;
    final foodCostPct = sellingPricePerServing > 0
        ? (cogsPerServing / sellingPricePerServing) * 100
        : 0.0;
    final grossProfitPerServing = sellingPricePerServing - cogsPerServing;
    final batchGrossProfit = grossProfitPerServing * servings;
    final grossMarginPct = sellingPricePerServing > 0
        ? (grossProfitPerServing / sellingPricePerServing) * 100
        : 0.0;

    final quotationText = _buildFormattedQuotationText(t);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Commercial Header Box
        SleraCard.tonal(
          borderRadius: AppRadius.md,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      recipeTitle,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SleraBadge(
                    label: t.foodIntelligenceCommercialServings(servings),
                    tone: SleraBadgeTone.primary,
                    solid: true,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.cateringSellingPriceLabel,
                          style: AppTypography.caption2.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          _formatCurrency(sellingPricePerServing),
                          style: AppTypography.subheadlineEmphasized
                              .tabularFigures()
                              .copyWith(color: ext.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          t.cateringTotalQuotationLabel,
                          style: AppTypography.caption2.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          _formatCurrency(totalQuotation),
                          style: AppTypography.title3Emphasized
                              .tabularFigures()
                              .copyWith(color: ext.primaryText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Profitability Summary Box
        SleraCard.outlined(
          borderRadius: AppRadius.md,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIcon(
                    AppIcons.chartPie,
                    selected: true,
                    size: AppIconSize.xs,
                    color: ext.successText,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      t.cateringInternalFinancialSummary,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      t.cateringFoodCostPctLabel,
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      '${foodCostPct.toStringAsFixed(1)}% (${t.recipeCostPerServing(_formatCurrency(cogsPerServing))})',
                      textAlign: TextAlign.end,
                      style: AppTypography.caption1Emphasized
                          .tabularFigures()
                          .copyWith(color: ext.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      t.cateringTotalCogsLabel,
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      _formatCurrency(grandTotalCogs),
                      textAlign: TextAlign.end,
                      style: AppTypography.caption1Emphasized
                          .tabularFigures()
                          .copyWith(color: ext.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      t.cateringGrossProfitLabel,
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      '${_formatCurrency(batchGrossProfit)} (${grossMarginPct.toStringAsFixed(1)}%)',
                      textAlign: TextAlign.end,
                      style: AppTypography.caption1Emphasized
                          .tabularFigures()
                          .copyWith(
                            color: batchGrossProfit > 0
                                ? ext.successText
                                : ext.errorText,
                          ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Action Buttons
        Row(
          children: [
            Expanded(
              child: SleraButton.outlined(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: quotationText));
                  HapticFeedback.lightImpact();
                  if (context.mounted) {
                    SleraToast.success(context, t.quotationCopiedToast);
                    Navigator.pop(context);
                  }
                },
                icon: const AppIcon(AppIcons.copy, size: AppIconSize.inline),
                label: t.copyQuotationText,
                width: double.infinity,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SleraButton.filled(
                onPressed: () async {
                  final box = context.findRenderObject() as RenderBox?;
                  final origin = box != null
                      ? box.localToGlobal(Offset.zero) & box.size
                      : null;
                  await SharePlus.instance.share(
                    ShareParams(
                      text: quotationText,
                      subject: t.cateringShareQuotationSubject(recipeTitle),
                      sharePositionOrigin: origin,
                    ),
                  );
                },
                icon: const AppIcon(AppIcons.share, size: AppIconSize.inline),
                label: t.exportQuotationButton,
                width: double.infinity,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
