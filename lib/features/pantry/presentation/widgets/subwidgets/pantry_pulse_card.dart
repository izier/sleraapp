import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);

    final quantityPrefix = item.quantityValue > 0
        ? '${item.quantityValue == item.quantityValue.toInt() ? item.quantityValue.toInt() : item.quantityValue} ${item.quantityUnit} '
        : '';
    final promptItem = '$quantityPrefix${item.displayName}';

    return SleraCard.tonal(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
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
                    child: const AppIcon(
                      AppIcons.waveform,
                      size: AppIconSize.inline,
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
                    SleraBadge(
                      label: t.pulseProgressIndicator(currentIndex ?? 1, totalCount!),
                      tone: SleraBadgeTone.primary,
                      compact: true,
                    ),
                  ],
                ],
              ),
              SleraIconButton.ghost(
                appIcon: AppIcons.close,
                size: SleraIconButtonSize.small,
                iconColor: ext.textSecondary,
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
                child: SleraButton.tonal(
                  label: t.pantryPulseStillHave,
                  size: SleraButtonSize.small,
                  onPressed: onStillHave,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: SleraButton.tonal(
                  label: t.pantryPulseLow,
                  size: SleraButtonSize.small,
                  onPressed: onRunningLow,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: SleraButton(
                  label: t.pantryPulseDepleted,
                  variant: SleraButtonVariant.destructive,
                  size: SleraButtonSize.small,
                  onPressed: onAllGone,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
