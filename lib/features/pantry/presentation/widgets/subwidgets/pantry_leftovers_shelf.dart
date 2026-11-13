import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_shadows.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../domain/entities/pantry_line.dart';

class PantryLeftoversShelf extends StatelessWidget {
  const PantryLeftoversShelf({
    super.key,
    required this.leftovers,
    required this.onEatOneServing,
    required this.onFinishAll,
    required this.onDiscard,
  });

  final List<PantryLine> leftovers;
  final ValueChanged<PantryLine> onEatOneServing;
  final ValueChanged<PantryLine> onFinishAll;
  final ValueChanged<PantryLine> onDiscard;

  @override
  Widget build(BuildContext context) {
    if (leftovers.isEmpty) return const SizedBox.shrink();

    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    CupertinoIcons.sparkles,
                    size: 18,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    t.pantryLeftoversShelfTitle,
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
                  color: AppColors.secondary.withValues(alpha: 0.15),
                  borderRadius: AppRadius.pillRadius,
                ),
                child: Text(
                  '${leftovers.length}',
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: leftovers.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = leftovers[index];
              return _LeftoverCard(
                item: item,
                onEatOneServing: () => onEatOneServing(item),
                onFinishAll: () => onFinishAll(item),
                onDiscard: () => onDiscard(item),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _LeftoverCard extends StatelessWidget {
  const _LeftoverCard({
    required this.item,
    required this.onEatOneServing,
    required this.onFinishAll,
    required this.onDiscard,
  });

  final PantryLine item;
  final VoidCallback onEatOneServing;
  final VoidCallback onFinishAll;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    // Clean dish name from "leftovers" suffix
    final cleanTitle = item.displayName
        .replaceAll(RegExp(r'\s+leftovers', caseSensitive: false), '')
        .trim();

    final now = DateTime.now();
    final expiry = item.expirationExpected ??
        item.lastUpdatedAt.add(Duration(days: item.shelfLifeDays));
    final hoursRemaining = expiry.difference(now).inHours;

    final Color statusColor;
    final String countdownText;

    if (hoursRemaining > 24) {
      statusColor = AppColors.success;
      countdownText = t.pantryLeftoversExpiresIn(hoursRemaining);
    } else if (hoursRemaining > 0) {
      statusColor = AppColors.warning;
      countdownText = t.pantryLeftoversExpiresIn(hoursRemaining);
    } else {
      statusColor = AppColors.error;
      countdownText = t.pantryLeftoversExpiresSoon;
    }

    final servingsText =
        '${item.quantityValue == item.quantityValue.toInt() ? item.quantityValue.toInt() : item.quantityValue.toStringAsFixed(1)} ${item.quantityUnit}';

    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  CupertinoIcons.flame_fill,
                  size: 18,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cleanTitle.isNotEmpty ? cleanTitle : t.pantryLeftoversShelfTitle,
                      style: AppTypography.headline.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          servingsText,
                          style: AppTypography.caption1Emphasized.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        const Text('•', style: AppTypography.caption2),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            countdownText,
                            style: AppTypography.caption1Emphasized.copyWith(
                              color: statusColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(
                  CupertinoIcons.ellipsis,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                onSelected: (action) {
                  if (action == 'finish') {
                    onFinishAll();
                  } else if (action == 'discard') {
                    onDiscard();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'finish',
                    child: Text(t.pantryLeftoversEatAll),
                  ),
                  PopupMenuItem(
                    value: 'discard',
                    child: Text(
                      t.pantryLeftoversDiscard,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnPrimary,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
              onPressed: onEatOneServing,
              icon: const Icon(CupertinoIcons.check_mark_circled, size: 16),
              label: Text(
                item.quantityValue > 1 ? t.pantryLeftoversEatOne : t.pantryLeftoversEatAll,
                style: AppTypography.caption1Emphasized,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
