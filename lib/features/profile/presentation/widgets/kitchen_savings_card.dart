import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../pantry/presentation/providers/pantry_economy_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/presentation/providers/recipe_cost_provider.dart';
import '../../../shopping/presentation/widgets/subwidgets/shopping_summary_card.dart';
import '../../domain/services/kitchen_savings_calculator.dart';

/// Monthly Kitchen Savings Counter displayed on the user's Profile.
///
/// Always labels takeout comparisons transparently as an estimate and degrades
/// honestly when no price data exists (never showing "$0 saved").
class KitchenSavingsCard extends ConsumerWidget {
  const KitchenSavingsCard({super.key, this.referenceMonth});

  final DateTime? referenceMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    final cookingHistory =
        ref.watch(cookingHistoryProvider).asData?.value ??
        const <Map<String, dynamic>>[];
    final pantryEconomy = ref.watch(pantryEconomyProvider);
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();

    final costScope = resolveRecipeCostScope(
      region: personalization.region,
      currency: personalization.currency,
    );

    final summary = KitchenSavingsCalculator.calculateMonthly(
      cookingHistory: cookingHistory,
      rescuedItemsCount: pantryEconomy.rescuedServingsCount,
      currency: costScope.currency,
      referenceMonth: referenceMonth,
    );

    final formattedSavings = summary.hasEstimatedSavings
        ? formatShoppingCurrency(
            summary.estimatedSavings,
            summary.currency,
            personalization,
          )
        : null;

    return SleraCard.tonal(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: summary.hasEstimatedSavings
                      ? ext.successBg
                      : ext.cardColor,
                  borderRadius: AppRadius.buttonRadius,
                  border: Border.all(
                    color: summary.hasEstimatedSavings
                        ? ext.successText.withValues(alpha: 0.25)
                        : ext.borderHairline,
                  ),
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.tasteRescue,
                    selected: true,
                    size: AppIconSize.inline,
                    color: summary.hasEstimatedSavings
                        ? ext.successText
                        : ext.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  t.kitchenSavingsTitle,
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
              ),
              if (summary.hasEstimatedSavings)
                SleraBadge(
                  label: t.kitchenSavingsEstimateBadge,
                  tone: SleraBadgeTone.success,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            formattedSavings != null
                ? t.kitchenSavingsWithEstimate(
                    summary.mealsCooked,
                    summary.itemsRescued,
                    formattedSavings,
                  )
                : t.kitchenSavingsNoPriceSummary(
                    summary.mealsCooked,
                    summary.itemsRescued,
                  ),
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: summary.hasEstimatedSavings
                  ? ext.successText
                  : ext.textPrimary,
            ),
          ),
          if (!summary.hasPriceData) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              t.kitchenSavingsTapPricesHint,
              style: AppTypography.caption1.copyWith(
                color: ext.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
