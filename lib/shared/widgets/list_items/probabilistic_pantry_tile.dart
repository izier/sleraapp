import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../utils/string_utils.dart';
import 'ingredient_status_card.dart';
import 'slera_swipe_card.dart';

class ProbabilisticPantryTile extends StatelessWidget {
  const ProbabilisticPantryTile({
    super.key,
    this.id,
    required this.name,
    required this.amount,
    this.confidence = 1.0,
    this.attributionLabel,
    this.attributionIcon,
    this.attributionAppIcon,
    this.attributionIconSelected = false,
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
  final AppIconPair? attributionAppIcon;
  final bool attributionIconSelected;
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
      attributionAppIcon: attributionAppIcon,
      attributionIconSelected: attributionIconSelected,
      margin: EdgeInsets.zero,
      onTap: selectionMode
          ? () => onSelectionChanged?.call(!isSelected)
          : onTap,
      onLongPress: onLongPress,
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

    final swipeCard = SleraSwipeCard(
      dismissKey: ValueKey('dismiss_${id ?? name}_$amount'),
      enabled:
          !selectionMode &&
          (onQuickConsume != null || onQuickAddToShopping != null),
      startToEndAction: onQuickConsume != null
          ? SleraSwipeAction(
              backgroundColor: AppColors.success.withValues(alpha: 0.90),
              icon: AppIcons.checkCircle,
              selected: true,
              foregroundColor: AppColors.textOnPrimary,
              label: t.consumeAction,
            )
          : null,
      endToStartAction: onQuickAddToShopping != null
          ? SleraSwipeAction(
              backgroundColor: AppColors.primary.withValues(alpha: 0.90),
              icon: AppIcons.addToCart,
              foregroundColor: AppColors.textOnPrimary,
              label: t.addToCartAction,
            )
          : null,
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (direction == DismissDirection.startToEnd) {
          onQuickConsume?.call();
        } else if (direction == DismissDirection.endToStart) {
          onQuickAddToShopping?.call();
        }
        return false;
      },
      child: card,
    );

    if (badge == null) {
      return swipeCard;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.sm,
            bottom: AppSpacing.xs,
          ),
          child: badge!,
        ),
        swipeCard,
      ],
    );
  }
}
