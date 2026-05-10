import 'package:flutter/material.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../app/theme/app_decorations.dart';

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
  final double confidence; // 0.0 to 1.0
  final VoidCallback? onTap;
  final VoidCallback? onConfirm;

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final isProbabilistic = confidence < 0.9;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: isProbabilistic 
          ? AppDecorations.probabilistic(context) 
          : AppDecorations.foodCard(context),
      child: ListTile(
        onTap: onTap,
        onLongPress: onConfirm == null ? null : () {
          // Add a context menu for delete/edit? 
          // For now, let's just make sure the confirm is there.
        },
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isProbabilistic 
                ? AppColors.aiProcessing.withValues(alpha: 0.1) 
                : AppColors.primarySurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isProbabilistic ? Icons.auto_awesome_outlined : Icons.inventory_2_outlined,
            color: isProbabilistic ? AppColors.aiMagic : AppColors.primary,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                _capitalize(name), 
                style: AppTypography.h4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isProbabilistic) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.aiMagic.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'AI Prediction',
                  style: AppTypography.tag.copyWith(color: AppColors.aiMagic),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          isProbabilistic 
              ? 'Might be in stock ($amount)' 
              : amount,
          style: AppTypography.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isProbabilistic)
              IconButton(
                icon: const Icon(Icons.check_circle_outline, color: AppColors.success),
                onPressed: onConfirm,
                tooltip: 'Confirm availability',
              ),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
