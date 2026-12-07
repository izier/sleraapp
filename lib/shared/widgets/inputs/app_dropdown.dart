import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.labelText,
    this.hintText,
    this.validator,
    this.prefixIcon,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? labelText;
  final String? hintText;
  final String? Function(T?)? validator;
  final Widget? prefixIcon;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final theme = Theme.of(context);
    final inputTheme = theme.inputDecorationTheme;
    final errorColor = theme.colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: AppTypography.footnoteEmphasized.copyWith(
              color: ext.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          isExpanded: true,
          style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
          dropdownColor: ext.surfaceElevatedColor,
          borderRadius: AppRadius.lgRadius,
          icon: AppIcon(
            AppIcons.chevronDown,
            size: AppIconSize.inline,
            color: ext.textSecondary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTypography.subheadline.copyWith(
              color: ext.textTertiary,
            ),
            prefixIcon: prefixIcon,
            filled: inputTheme.filled,
            fillColor: inputTheme.fillColor ?? ext.surfaceAltColor,
            contentPadding:
                inputTheme.contentPadding ??
                const EdgeInsets.symmetric(
                  horizontal: AppSpacing.base,
                  vertical: AppSpacing.base,
                ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: ext.borderHairline),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: errorColor),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: errorColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
