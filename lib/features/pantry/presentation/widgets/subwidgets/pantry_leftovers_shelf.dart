import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../../shared/widgets/layout/slera_card.dart';
import '../../../../../shared/widgets/modals/app_bottom_sheet.dart';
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
    final ext = AppThemeExtension.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.aiSparkles,
                      size: AppIconSize.control,
                      color: ext.warningText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        t.pantryLeftoversShelfTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              SleraBadge(
                label: '${leftovers.length}',
                tone: SleraBadgeTone.warning,
                compact: true,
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

  static final RegExp _leftoversSuffixRegex = RegExp(
    r'\s+leftovers',
    caseSensitive: false,
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    // Clean dish name from "leftovers" suffix
    final cleanTitle = item.displayName
        .replaceAll(_leftoversSuffixRegex, '')
        .trim();

    final now = DateTime.now();
    final expiry = item.expirationExpected ??
        item.lastUpdatedAt.add(Duration(days: item.shelfLifeDays));
    final hoursRemaining = expiry.difference(now).inHours;

    final Color statusColor;
    final String countdownText;

    if (hoursRemaining > 24) {
      statusColor = ext.successText;
      countdownText = t.pantryLeftoversExpiresIn(hoursRemaining);
    } else if (hoursRemaining > 0) {
      statusColor = ext.warningText;
      countdownText = t.pantryLeftoversExpiresIn(hoursRemaining);
    } else {
      statusColor = ext.errorText;
      countdownText = t.pantryLeftoversExpiresSoon;
    }

    final servingsText =
        '${item.quantityValue == item.quantityValue.toInt() ? item.quantityValue.toInt() : item.quantityValue.toStringAsFixed(1)} ${item.quantityUnit}';

    return SleraCard.elevated(
      width: 250,
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderColor: statusColor.withValues(alpha: 0.35),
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
                  color: ext.warningBg,
                  borderRadius: AppRadius.smRadius,
                ),
                child: AppIcon(
                  AppIcons.cook,
                  selected: true,
                  size: AppIconSize.control,
                  color: ext.warningText,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cleanTitle.isNotEmpty
                          ? cleanTitle
                          : t.pantryLeftoversShelfTitle,
                      style: AppTypography.headline.copyWith(
                        color: ext.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        Text(
                          servingsText,
                          style: AppTypography.caption1Emphasized.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '•',
                          style: AppTypography.caption2.copyWith(
                            color: ext.textTertiary,
                          ),
                        ),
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
              SleraIconButton.ghost(
                appIcon: AppIcons.more,
                size: SleraIconButtonSize.small,
                iconColor: ext.textSecondary,
                tooltip: t.menu,
                onPressed: () => AppBottomSheet.showActionMenu(
                  context: context,
                  items: [
                    SleraActionSheetItem(
                      title: t.pantryLeftoversEatAll,
                      appIcon: AppIcons.checkCircle,
                      onTap: onFinishAll,
                    ),
                    SleraActionSheetItem(
                      title: t.pantryLeftoversDiscard,
                      appIcon: AppIcons.delete,
                      destructive: true,
                      onTap: onDiscard,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SleraButton.filled(
            width: double.infinity,
            size: SleraButtonSize.small,
            onPressed: onEatOneServing,
            icon: const AppIcon(
              AppIcons.checkCircle,
              size: AppIconSize.inline,
            ),
            label: item.quantityValue > 1
                ? t.pantryLeftoversEatOne
                : t.pantryLeftoversEatAll,
          ),
        ],
      ),
    );
  }
}
