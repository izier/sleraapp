import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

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
    this.onConfirm,
    this.badge,
  });

  final String name;
  final String amount;
  final double confidence;
  final VoidCallback? onTap;
  final VoidCallback? onConfirm;
  final Widget? badge;

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final isProbabilistic = confidence < 0.9;
    final t = AppLocalizations.of(context)!;
    final statusColor = isProbabilistic ? AppColors.warning : AppColors.success;

    return IngredientStatusCard(
      title: _capitalize(name),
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
      onTap: onTap,
      badge: badge,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onTap != null)
            Icon(
              CupertinoIcons.chevron_right,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    );
  }
}
