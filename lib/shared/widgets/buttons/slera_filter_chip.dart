import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Canonical tactile filter/grouping pill for Slera.
class SleraFilterChip extends StatelessWidget {
  const SleraFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.appIcon,
    this.leading,
    this.badge,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final IconData? icon;
  final AppIconPair? appIcon;
  final Widget? leading;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    final backgroundColor = selected ? AppColors.primary : ext.surfaceAltColor;
    final borderColor = selected ? AppColors.primary : ext.borderHairline;
    final foregroundColor = selected
        ? AppColors.textOnPrimary
        : ext.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelected();
          },
          borderRadius: AppRadius.chipRadius,
          child: AnimatedContainer(
            duration: AppAnimations.fast,
            curve: AppAnimations.springCurve,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.chipHorizontal,
              vertical: AppSpacing.chipVertical,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: AppRadius.chipRadius,
              border: Border.all(color: borderColor, width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpacing.xs6),
                ] else if (appIcon != null) ...[
                  AppIcon(
                    appIcon!,
                    selected: selected,
                    size: AppIconSize.inline,
                    color: foregroundColor,
                  ),
                  const SizedBox(width: AppSpacing.xs6),
                ] else if (icon != null) ...[
                  Icon(icon, size: AppIconSize.inline, color: foregroundColor),
                  const SizedBox(width: AppSpacing.xs6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (selected
                                ? AppTypography.subheadlineEmphasized
                                : AppTypography.subheadline)
                            .copyWith(color: foregroundColor),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  badge!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
