import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../utils/string_utils.dart';
import 'ingredient_status_card.dart';

class ProbabilisticPantryTile extends StatelessWidget {
  const ProbabilisticPantryTile({
    super.key,
    this.id,
    required this.name,
    required this.amount,
    this.confidence = 1.0,
    this.attributionLabel,
    this.attributionIcon,
    this.onTap,
    this.onLongPress,
    this.onConfirm,
    this.onQuickConsume,
    this.onQuickAddToShopping,
    this.badge,
    this.isSelected = false,
    this.selectionMode = false,
    this.onSelectionChanged,
    this.isStaple = false,
  });

  final String? id;
  final String name;
  final String amount;
  final double confidence;
  final String? attributionLabel;
  final IconData? attributionIcon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onConfirm;
  final VoidCallback? onQuickConsume;
  final VoidCallback? onQuickAddToShopping;
  final Widget? badge;
  final bool isSelected;
  final bool selectionMode;
  final ValueChanged<bool?>? onSelectionChanged;
  final bool isStaple;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    final Color statusColor;
    final String statusLabel;
    final String subtitle;
    final AppIconPair icon;

    if (confidence < 0.1) {
      statusColor = ext.errorText;
      statusLabel = t.pantryStatusOut;
      subtitle = '0 $amount';
      icon = AppIcons.error;
    } else if (confidence < 0.9) {
      statusColor = ext.warningText;
      statusLabel = t.pantryStatusUnsure;
      subtitle = t.pantryUnsureSubtitle(amount);
      icon = AppIcons.help;
    } else {
      statusColor = ext.successText;
      statusLabel = t.pantryStatusReady;
      subtitle = amount;
      icon = AppIcons.pantry;
    }

    final card = IngredientStatusCard(
      title: name.capitalizeAll(),
      subtitle: subtitle,
      appIcon: icon,
      statusLabel: isStaple ? t.pantryPersonalizedStaple : statusLabel,
      statusColor: statusColor,
      attributionLabel: attributionLabel,
      attributionIcon: attributionIcon,
      onTap: selectionMode
          ? () => onSelectionChanged?.call(!isSelected)
          : onTap,
      onLongPress: onLongPress,
      badge: badge,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selectionMode)
            Checkbox(value: isSelected, onChanged: onSelectionChanged)
          else if (onTap != null)
            AppIcon(
              AppIcons.forward,
              size: AppIconSize.control,
              color: ext.textTertiary,
            ),
        ],
      ),
    );

    if (selectionMode ||
        (onQuickConsume == null && onQuickAddToShopping == null)) {
      return card;
    }

    return Dismissible(
      key: ValueKey('dismiss_${id ?? name}_$amount'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (direction == DismissDirection.startToEnd) {
          onQuickConsume?.call();
        } else if (direction == DismissDirection.endToStart) {
          onQuickAddToShopping?.call();
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.90),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Row(
          children: [
            const AppIcon(
              AppIcons.checkCircle,
              selected: true,
              color: AppColors.textOnPrimary,
              size: AppIconSize.nav,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              t.consumeAction,
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.90),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              t.addToCartAction,
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const AppIcon(
              AppIcons.addToCart,
              color: AppColors.textOnPrimary,
              size: AppIconSize.nav,
            ),
          ],
        ),
      ),
      child: card,
    );
  }
}
