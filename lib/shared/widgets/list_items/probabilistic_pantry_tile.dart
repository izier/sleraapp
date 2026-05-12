import 'package:flutter/material.dart';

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
  });

  final String name;
  final String amount;
  final double confidence;
  final VoidCallback? onTap;
  final VoidCallback? onConfirm;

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
          ? t.pantryPredictionSubtitle(amount)
          : amount,
      icon: isProbabilistic
          ? Icons.auto_awesome_outlined
          : Icons.inventory_2_outlined,
      statusLabel: isProbabilistic
          ? t.pantryStatusPrediction
          : t.pantryStatusReady,
      statusColor: statusColor,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isProbabilistic)
            IconButton(
              icon: const Icon(
                Icons.check_circle_outline,
                color: AppColors.success,
              ),
              onPressed: onConfirm,
              tooltip: t.pantryConfirmAvailability,
            ),
          if (onTap != null)
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    );
  }
}
