import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_shadows.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../l10n/app_localizations.dart';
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
    final formatter = personalization.currencyFormat;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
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
                      color: AppColors.info.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      CupertinoIcons.money_dollar_circle_fill,
                      size: 16,
                      color: AppColors.info,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    t.pantryEconomyTitle,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.6,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  t.pantryAssetItemsCount(economy.totalItemCount),
                  style: AppTypography.caption2.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
                          Icon(
                            CupertinoIcons.archivebox_fill,
                            size: 13,
                            color: theme.colorScheme.onSurfaceVariant,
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
                    color: AppColors.successSurface.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            CupertinoIcons.leaf_arrow_circlepath,
                            size: 13,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              t.foodWasteRescuedValue,
                              style: AppTypography.caption2.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatter.format(economy.rescuedValue),
                        style: AppTypography.headline.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (economy.rescuedServingsCount > 0)
                        Text(
                          t.rescuedMealsCount(economy.rescuedServingsCount),
                          style: AppTypography.caption2.copyWith(
                            color: AppColors.success.withValues(alpha: 0.9),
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
                  const Icon(
                    CupertinoIcons.bolt_horizontal_circle_fill,
                    size: 14,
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
              Text(emoji, style: const TextStyle(fontSize: 12)),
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        t.stapleAddedToast(status.suggestedName),
                        style: AppTypography.subheadline.copyWith(
                          color: AppColors.textOnDark,
                        ),
                      ),
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                    ),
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
