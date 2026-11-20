import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../app/theme/tokens/app_icons.dart';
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

  Widget? _buildLeadingContent(ThemeData theme) {
    final iconColor = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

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
    final theme = Theme.of(context);
    final leadingContent = _buildLeadingContent(theme);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
                : theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.2,
                  ),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: isSelected ? 2 : 1,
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
                        ? theme.colorScheme.primary.withValues(alpha: 0.12)
                        : theme.colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.45,
                          ),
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
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (type == SelectionType.checkbox)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                      width: 1.6,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: theme.colorScheme.onPrimary,
                        )
                      : null,
                )
              else
                AppIcon(
                  isSelected ? AppIcons.radioButton : AppIcons.circle,
                  selected: isSelected,
                  size: AppIconSize.control,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
