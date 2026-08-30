import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import '../../utils/string_utils.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import 'ingredient_status_card.dart';

class ProbabilisticPantryTile extends StatelessWidget {
  const ProbabilisticPantryTile({
    super.key,
    required this.name,
    required this.amount,
    this.confidence = 1.0,
    this.attributionLabel,
    this.attributionIcon,
    this.onTap,
    this.onLongPress,
    this.onConfirm,
    this.badge,
    this.isSelected = false,
    this.selectionMode = false,
    this.onSelectionChanged,
    this.isStaple = false,
  });

  final String name;
  final String amount;
  final double confidence;
  final String? attributionLabel;
  final IconData? attributionIcon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onConfirm;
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
      subtitle = '0 $amount'; // Needs better quantity handling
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

    return IngredientStatusCard(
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
  }
}
