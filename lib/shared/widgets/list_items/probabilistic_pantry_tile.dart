import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../../utils/string_utils.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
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

    Color statusColor;
    String statusLabel;
    String subtitle;
    IconData icon;

    if (confidence < 0.1) {
      statusColor = AppColors.error;
      statusLabel = t.pantryStatusOut;
      subtitle = '0 $amount';
      icon = CupertinoIcons.xmark_circle;
    } else if (confidence < 0.9) {
      statusColor = AppColors.warning;
      statusLabel = t.pantryStatusUnsure;
      subtitle = t.pantryUnsureSubtitle(amount);
      icon = CupertinoIcons.question_circle;
    } else {
      statusColor = AppColors.success;
      statusLabel = t.pantryStatusReady;
      subtitle = amount;
      icon = CupertinoIcons.archivebox;
    }

    final card = IngredientStatusCard(
      title: name.capitalizeAll(),
      subtitle: subtitle,
      icon: icon,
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
            Icon(
              CupertinoIcons.chevron_right,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    );

    if (selectionMode || (onQuickConsume == null && onQuickAddToShopping == null)) {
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
          color: AppColors.success.withValues(alpha: 0.85),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.check_mark_circled_solid, color: AppColors.textOnPrimary, size: 24),
            const SizedBox(width: AppSpacing.sm),
            Text(
              t.consumeAction,
              style: const TextStyle(color: AppColors.textOnPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.85),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              t.addToCartAction,
              style: const TextStyle(color: AppColors.textOnPrimary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(CupertinoIcons.cart_badge_plus, color: AppColors.textOnPrimary, size: 24),
          ],
        ),
      ),
      child: card,
    );
  }
}
