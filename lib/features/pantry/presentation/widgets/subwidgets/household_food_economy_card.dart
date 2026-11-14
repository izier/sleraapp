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
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
    final formatter = personalization.currencyFormat;

    return SleraCard.outlined(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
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
                      borderRadius: BorderRadius.circular(AppRadius.sm),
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
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.4,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppIcon(
                            AppIcons.kitchen,
                            selected: true,
                            size: AppIconSize.inline - 3,
                            color: ext.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              t.pantryAssetValuation,
                              style: AppTypography.caption2.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatter.format(economy.totalEstimatedValue),
                        style: AppTypography.headline.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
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
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: ext.successBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: ext.successText.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppIcon(
                            AppIcons.tasteRescue,
                            size: AppIconSize.inline - 3,
                            color: ext.successText,
                          ),
                          const SizedBox(width: AppSpacing.xxs * 2),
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
                      const SizedBox(height: AppSpacing.xxs * 2),
                      Text(
                        formatter.format(economy.rescuedValue),
                        style: AppTypography.headline.copyWith(
                          color: ext.successText,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (economy.rescuedServingsCount > 0)
                        Text(
                          t.rescuedMealsCount(economy.rescuedServingsCount),
                          style: AppTypography.caption2.copyWith(
                            color: ext.successText.withValues(alpha: 0.9),
                            fontSize: 10,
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
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.xs),

          // Core Staples Health Pulse Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const AppIcon(
                    AppIcons.cook,
                    selected: true,
                    size: AppIconSize.inline - 2,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    t.staplesHealthTitle,
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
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
    final theme = Theme.of(context);

    Color badgeColor;
    Color badgeSurfaceColor;
    String statusText;

    switch (status.health) {
      case StapleHealth.secure:
        badgeColor = AppColors.success;
        badgeSurfaceColor = AppColors.successSurface;
        statusText = t.stapleStatusSecure;
        break;
      case StapleHealth.low:
        badgeColor = AppColors.secondary;
        badgeSurfaceColor = AppColors.warningSurface;
        statusText = t.stapleStatusLow;
        break;
      case StapleHealth.empty:
        badgeColor = AppColors.error;
        badgeSurfaceColor = AppColors.errorSurface;
        statusText = t.stapleStatusEmpty;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: status.health == StapleHealth.empty
              ? AppColors.error.withValues(alpha: 0.35)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: AppTypography.caption1),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.caption2.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          if (status.health == StapleHealth.empty)
            GestureDetector(
              onTap: () async {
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
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  t.stapleAddToShopping,
                  style: AppTypography.caption2.copyWith(
                    fontSize: 9,
                    color: AppColors.textOnPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: badgeSurfaceColor,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                statusText,
                style: AppTypography.caption2.copyWith(
                  fontSize: 9,
                  color: badgeColor,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
