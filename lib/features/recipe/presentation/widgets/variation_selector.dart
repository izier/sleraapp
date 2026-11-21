import 'package:slera/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/layout/slera_card.dart';

class VariationSelector extends StatelessWidget {
  const VariationSelector({
    super.key,
    required this.activeTitle,
    required this.onTap,
  });

  final String activeTitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final isOriginal = activeTitle.toLowerCase().contains('original');

    final content = Row(
      children: [
        AppIcon(
          AppIcons.aiSparkles,
          color: isOriginal ? ext.textSecondary : ext.primaryText,
          size: AppIconSize.control,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isOriginal ? t.original : t.aiVariationActive,
                style: AppTypography.caption2Emphasized.copyWith(
                  color: isOriginal ? ext.textSecondary : ext.primaryText,
                ),
              ),
              Text(
                activeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ],
          ),
        ),
        AppIcon(
          AppIcons.forward,
          size: AppIconSize.inline,
          color: ext.textTertiary,
        ),
      ],
    );

    return isOriginal
        ? SleraCard.outlined(
            onTap: onTap,
            borderRadius: AppRadius.md,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: content,
          )
        : SleraCard.tonal(
            onTap: onTap,
            borderRadius: AppRadius.md,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: content,
          );
  }
}
