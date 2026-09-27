import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_shadows.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../domain/entities/pantry_line.dart';

class PantryPulseCard extends StatelessWidget {
  const PantryPulseCard({
    super.key,
    required this.item,
    required this.onStillHave,
    required this.onRunningLow,
    required this.onAllGone,
    required this.onDismiss,
    this.currentIndex,
    this.totalCount,
  });

  final PantryLine item;
  final VoidCallback onStillHave;
  final VoidCallback onRunningLow;
  final VoidCallback onAllGone;
  final VoidCallback onDismiss;
  final int? currentIndex;
  final int? totalCount;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final quantityPrefix = item.quantityValue > 0
        ? '${item.quantityValue == item.quantityValue.toInt() ? item.quantityValue.toInt() : item.quantityValue} ${item.quantityUnit} '
        : '';
    final promptItem = '$quantityPrefix${item.displayName}';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
          width: 1.2,
        ),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      CupertinoIcons.waveform_path_ecg,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    t.pantryPulseTitle,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  if (totalCount != null && totalCount! > 1) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs + 2,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        t.pulseProgressIndicator(currentIndex ?? 1, totalCount!),
                        style: AppTypography.caption2.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  CupertinoIcons.xmark,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                tooltip: t.pantryPulseLater,
                onPressed: onDismiss,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            t.pantryPulsePrompt(promptItem),
            style: AppTypography.headline.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.success.withValues(alpha: 0.08),
                    foregroundColor: AppColors.success,
                    side: BorderSide(
                      color: AppColors.success.withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  onPressed: onStillHave,
                  child: Text(
                    t.pantryPulseStillHave,
                    style: AppTypography.caption1Emphasized,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.warning.withValues(alpha: 0.08),
                    foregroundColor: AppColors.warning,
                    side: BorderSide(
                      color: AppColors.warning.withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  onPressed: onRunningLow,
                  child: Text(
                    t.pantryPulseLow,
                    style: AppTypography.caption1Emphasized,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: theme.colorScheme.error.withValues(alpha: 0.08),
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(
                      color: theme.colorScheme.error.withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  onPressed: onAllGone,
                  child: Text(
                    t.pantryPulseDepleted,
                    style: AppTypography.caption1Emphasized,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
