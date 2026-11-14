import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../app/theme/tokens/app_icons.dart';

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
    this.emoji,
    this.type = SelectionType.checkbox,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;
  final AppIconPair? iconPair;
  final String? svgAsset;
  final String? emoji;
  final SelectionType type;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              if (emoji != null) ...[
                Text(emoji!, style: AppTypography.title3),
                const SizedBox(width: AppSpacing.md),
              ] else if (iconPair != null) ...[
                AppIcon(
                  iconPair!,
                  selected: isSelected,
                  size: AppIconSize.control,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.md),
              ] else if (svgAsset != null) ...[
                AppIcon.svg(
                  svgAsset!,
                  size: AppIconSize.control,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.md),
              ] else if (icon != null) ...[
                Icon(
                  icon,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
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
                isSelected
                    ? AppIcon(
                        AppIcons.checkCircle,
                        selected: true,
                        size: AppIconSize.control,
                        color: theme.colorScheme.primary,
                      )
                    : Container(
                        width: AppIconSize.control,
                        height: AppIconSize.control,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.colorScheme.outline,
                            width: 1.5,
                          ),
                        ),
                      )
              else
                Container(
                  width: AppIconSize.control,
                  height: AppIconSize.control,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                      width: isSelected ? 6 : 1.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
