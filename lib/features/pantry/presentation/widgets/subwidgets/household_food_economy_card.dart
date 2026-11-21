import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/router/route_names.dart';
import '../../../../../app/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../../shared/widgets/layout/slera_card.dart';
import '../../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../providers/pantry_economy_provider.dart';

class HouseholdFoodEconomyCard extends ConsumerWidget {
  const HouseholdFoodEconomyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final economy = ref.watch(pantryEconomyProvider);
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final formatter = personalization.currencyFormat;

    return SleraCard.outlined(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: ext.borderHairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: ext.infoBg,
                      borderRadius: AppRadius.smRadius,
                    ),
                    child: AppIcon(
                      AppIcons.tag,
                      selected: true,
                      size: AppIconSize.inline,
                      color: ext.infoText,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    t.pantryEconomyTitle,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ],
              ),
              SleraBadge(
                label: t.pantryAssetItemsCount(economy.totalItemCount),
                tone: SleraBadgeTone.neutral,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Two-column Financial Metric Cards
          Row(
            children: [
              // 1. Estimated Stock Value
              Expanded(
                child: SleraCard.elevated(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  borderRadius: AppRadius.md,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppIcon(
                            AppIcons.kitchen,
                            selected: true,
                            size: AppIconSize.xs,
                            color: ext.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              t.pantryAssetValuation,
                              style: AppTypography.caption2.copyWith(
                                color: ext.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        formatter.format(economy.totalEstimatedValue),
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),

              // 2. Food Waste Rescued Value
              Expanded(
                child: SleraCard.outlined(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  borderRadius: AppRadius.md,
                  color: ext.successBg,
                  borderColor: ext.successText.withValues(alpha: 0.3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppIcon(
                            AppIcons.tasteRescue,
                            size: AppIconSize.xs,
                            color: ext.successText,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              t.foodWasteRescuedValue,
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: ext.successText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        formatter.format(economy.rescuedValue),
                        style: AppTypography.headline.copyWith(
                          color: ext.successText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (economy.rescuedServingsCount > 0)
                        Text(
                          t.rescuedMealsCount(economy.rescuedServingsCount),
                          style: AppTypography.caption2.copyWith(
                            color: ext.successText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: ext.dividerColor),
          const SizedBox(height: AppSpacing.xs),

          // Core Staples Health Pulse Row
          Row(
            children: [
              AppIcon(
                AppIcons.cook,
                selected: true,
                size: AppIconSize.xs,
                color: ext.warningText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                t.staplesHealthTitle,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // 3 Staple Chips
          Row(
            children: [
              Expanded(
                child: _StapleStatusChip(
                  label: t.stapleRice,
                  emoji: '🍚',
                  status: economy.riceStaple,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _StapleStatusChip(
                  label: t.stapleEggs,
                  emoji: '🥚',
                  status: economy.eggStaple,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _StapleStatusChip(
                  label: t.stapleCookingBase,
                  emoji: '🧄',
                  status: economy.oilStaple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StapleStatusChip extends ConsumerWidget {
  const _StapleStatusChip({
    required this.label,
    required this.emoji,
    required this.status,
  });

  final String label;
  final String emoji;
  final StapleStockStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    final SleraBadgeTone badgeTone;
    final String statusText;

    switch (status.health) {
      case StapleHealth.secure:
        badgeTone = SleraBadgeTone.success;
        statusText = t.stapleStatusSecure;
        break;
      case StapleHealth.low:
        badgeTone = SleraBadgeTone.warning;
        statusText = t.stapleStatusLow;
        break;
      case StapleHealth.empty:
        badgeTone = SleraBadgeTone.error;
        statusText = t.stapleStatusEmpty;
        break;
    }

    return SleraCard.elevated(
      padding: const EdgeInsets.all(AppSpacing.xs),
      borderRadius: AppRadius.sm,
      borderColor: status.health == StapleHealth.empty
          ? ext.errorText.withValues(alpha: 0.4)
          : ext.borderHairline,
      onTap: status.health == StapleHealth.empty
          ? () async {
              await ref
                  .read(shoppingListControllerProvider)
                  .addItem(name: status.suggestedName);
              if (context.mounted) {
                SleraToast.success(
                  context,
                  t.stapleAddedToast(status.suggestedName),
                  actionLabel: t.tapToView,
                  openRoute: '${RouteNames.kitchen}?tab=shopping',
                );
              }
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: AppTypography.caption1),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SleraBadge(
            label: status.health == StapleHealth.empty
                ? t.stapleAddToShopping
                : statusText,
            tone: badgeTone,
            solid: status.health == StapleHealth.empty,
            compact: true,
          ),
        ],
      ),
    );
  }
}
