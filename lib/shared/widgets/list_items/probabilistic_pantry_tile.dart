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
    this.onTap,
    this.onLongPress,
    this.onConfirm,
    this.badge,
    this.isSelected = false,
    this.selectionMode = false,
    this.onSelectionChanged,
  });

  final String name;
  final String amount;
  final double confidence;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onConfirm;
  final Widget? badge;
  final bool isSelected;
  final bool selectionMode;
  final ValueChanged<bool?>? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final isProbabilistic = confidence < 0.9;
    final t = AppLocalizations.of(context)!;
    final statusColor = isProbabilistic ? AppColors.warning : AppColors.success;

    return IngredientStatusCard(
      title: name.capitalizeAll(),
      subtitle: isProbabilistic
          ? t.pantryUnsureSubtitle(amount)
          : amount,
      icon: isProbabilistic
          ? CupertinoIcons.question_circle
          : CupertinoIcons.archivebox,
      statusLabel: isProbabilistic
          ? t.pantryStatusUnsure
          : t.pantryStatusReady,
      statusColor: statusColor,
      onTap: selectionMode ? () => onSelectionChanged?.call(!isSelected) : onTap,
      onLongPress: onLongPress,
      badge: badge,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selectionMode)
            Checkbox(
              value: isSelected,
              onChanged: onSelectionChanged,
            )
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
