import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/utils/language_utils.dart';

enum SelectionType { checkbox, radio }

class PersonalizationOptionTile extends StatelessWidget {
  const PersonalizationOptionTile({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.iconPair,
    this.svgAsset,
    this.flagCode,
    this.emoji,
    this.type = SelectionType.checkbox,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;
  final AppIconPair? iconPair;
  final String? svgAsset;
  final FlagsCode? flagCode;
  final String? emoji;
  final SelectionType type;

  Widget? _buildLeadingContent(AppThemeExtension ext) {
    final iconColor = isSelected ? ext.primaryText : ext.textSecondary;

    if (flagCode != null) {
      return SleraFlagIcon(
        code: flagCode!,
        width: 22,
        height: 15,
        borderRadius: 3,
      );
    }
    if (emoji != null) {
      return Text(emoji!, style: AppTypography.title3);
    }
    if (iconPair != null) {
      return AppIcon(
        iconPair!,
        selected: isSelected,
        size: AppIconSize.control,
        color: iconColor,
      );
    }
    if (svgAsset != null) {
      return AppIcon.svg(
        svgAsset!,
        selected: isSelected,
        size: AppIconSize.control,
        color: iconColor,
      );
    }
    if (icon != null) {
      return Icon(icon, size: AppIconSize.control, color: iconColor);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final leadingContent = _buildLeadingContent(ext);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdRadius,
        child: AnimatedContainer(
          duration: AppAnimations.base,
          curve: AppAnimations.standard,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isSelected ? ext.tonalBg : ext.cardColor,
            borderRadius: AppRadius.mdRadius,
            border: Border.all(
              color: isSelected ? AppColors.primary : ext.borderHairline,
              width: isSelected ? 1.5 : 0.8,
            ),
          ),
          child: Row(
            children: [
              if (leadingContent != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  decoration: ShapeDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : ext.surfaceAltColor,
                    shape: SleraShapes.badge(radius: AppRadius.sm),
                  ),
                  child: Center(child: leadingContent),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.headline.copyWith(
                    color: isSelected ? ext.primaryText : ext.textPrimary,
                  ),
                ),
              ),
              if (type == SelectionType.checkbox)
                AnimatedContainer(
                  duration: AppAnimations.fast,
                  curve: AppAnimations.standard,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.transparent,
                    borderRadius: AppRadius.xsRadius,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : ext.textTertiary,
                      width: 1.6,
                    ),
                  ),
                  child: isSelected
                      ? const Center(
                          child: AppIcon(
                            AppIcons.check,
                            size: AppIconSize.xs,
                            color: AppColors.textOnPrimary,
                          ),
                        )
                      : null,
                )
              else
                AppIcon(
                  isSelected ? AppIcons.radioButton : AppIcons.circle,
                  selected: isSelected,
                  size: AppIconSize.control,
                  color: isSelected ? AppColors.primary : ext.textTertiary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
