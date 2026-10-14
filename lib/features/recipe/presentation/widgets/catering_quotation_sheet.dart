import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import 'recipe_cost_tier_breakdown_sheet.dart';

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
    return NumberFormat.currency(
      symbol: symbol,
      decimalDigits: amount % 1 == 0 ? 0 : 2,
      locale: resolved == 'IDR' ? 'id_ID' : 'en_US',
    ).format(amount);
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
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;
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
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
            ),
          ),
          child: Padding(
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
                        style: AppTypography.subheadline.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Text(
                        t.foodIntelligenceCommercialServings(servings),
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.cateringSellingPriceLabel,
                          style: AppTypography.caption2.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatCurrency(sellingPricePerServing),
                          style: AppTypography.subheadlineEmphasized,
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          t.cateringTotalQuotationLabel,
                          style: AppTypography.caption2.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatCurrency(totalQuotation),
                          style: AppTypography.title3Emphasized.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Profitability Summary Box
        DecoratedBox(
          decoration: BoxDecoration(
            color: appTheme.cardColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.chart_pie_fill,
                      size: 14,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      t.cateringInternalFinancialSummary,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      t.cateringFoodCostPctLabel,
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${foodCostPct.toStringAsFixed(1)}% (${t.recipeCostPerServing(_formatCurrency(cogsPerServing))})',
                      style: AppTypography.caption1Emphasized,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      t.cateringTotalCogsLabel,
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      _formatCurrency(grandTotalCogs),
                      style: AppTypography.caption1Emphasized,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      t.cateringGrossProfitLabel,
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${_formatCurrency(batchGrossProfit)} (${grossMarginPct.toStringAsFixed(1)}%)',
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: batchGrossProfit > 0
                            ? AppColors.success
                            : AppColors.error,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Action Buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: quotationText));
                  HapticFeedback.lightImpact();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(t.quotationCopiedToast),
                        duration: const Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 16),
                label: Text(t.copyQuotationText),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton.icon(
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
                icon: const Icon(CupertinoIcons.share, size: 16),
                label: Text(t.exportQuotationButton),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
