import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Shared decoration builder for [AppTextField] and [AppTextFormField].
InputDecoration _buildFieldDecoration({
  required BuildContext context,
  required bool isPassword,
  required bool obscureText,
  required VoidCallback onTogglePassword,
  String? labelText,
  String? hintText,
  String? helperText,
  String? errorText,
  IconData? prefixIcon,
  AppIconPair? prefixAppIcon,
  Widget? prefixWidget,
  String? prefixText,
  IconData? suffixIcon,
  AppIconPair? suffixAppIcon,
  Widget? suffixWidget,
  String? suffixText,
  EdgeInsetsGeometry? contentPadding,
  Color? fillColor,
}) {
  final ext = AppThemeExtension.of(context);
  final hasError = errorText != null;
  final mutedIconColor = hasError ? AppColors.error : ext.textTertiary;

  final Widget? leadingIconWidget = prefixWidget != null
      ? Center(widthFactor: 1, heightFactor: 1, child: prefixWidget)
      : (prefixAppIcon != null
            ? AppIcon(
                prefixAppIcon,
                size: AppIconSize.control,
                color: mutedIconColor,
              )
            : (prefixIcon != null
                  ? Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Icon(
                        prefixIcon,
                        size: AppIconSize.control,
                        color: mutedIconColor,
                      ),
                    )
                  : null));

  final Widget? trailingIconWidget;
  if (isPassword) {
    trailingIconWidget = IconButton(
      icon: AppIcon(
        obscureText ? AppIcons.eyeSlash : AppIcons.eye,
        size: AppIconSize.control,
        color: ext.textTertiary,
      ),
      onPressed: onTogglePassword,
    );
  } else if (suffixWidget != null) {
    trailingIconWidget = Center(
      widthFactor: 1,
      heightFactor: 1,
      child: suffixWidget,
    );
  } else if (suffixAppIcon != null) {
    trailingIconWidget = AppIcon(
      suffixAppIcon,
      size: AppIconSize.control,
      color: mutedIconColor,
    );
  } else if (suffixIcon != null) {
    trailingIconWidget = Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Icon(suffixIcon, size: AppIconSize.control, color: mutedIconColor),
    );
  } else {
    trailingIconWidget = null;
  }

  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    helperText: helperText,
    errorText: errorText,
    prefixIcon: leadingIconWidget,
    prefixText: prefixText,
    suffixIcon: trailingIconWidget,
    suffixText: suffixText,
    fillColor: fillColor,
    contentPadding:
        contentPadding ??
        const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.base,
        ),
  );
}

/// Standardized text field component for all pages, dialogs, and bottom sheets.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.prefixAppIcon,
    this.prefixWidget,
    this.prefixText,
    this.suffixIcon,
    this.suffixAppIcon,
    this.suffixWidget,
    this.suffixText,
    this.isPassword = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.contentPadding,
    this.fillColor,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final String? labelText;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final AppIconPair? prefixAppIcon;
  final Widget? prefixWidget;
  final String? prefixText;
  final IconData? suffixIcon;
  final AppIconPair? suffixAppIcon;
  final Widget? suffixWidget;
  final String? suffixText;
  final bool isPassword;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final bool autocorrect;
  final bool enableSuggestions;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword || widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPassword != widget.isPassword ||
        oldWidget.obscureText != widget.obscureText) {
      _obscureText = widget.isPassword || widget.obscureText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      obscureText: _obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
      decoration: _buildFieldDecoration(
        context: context,
        isPassword: widget.isPassword,
        obscureText: _obscureText,
        onTogglePassword: () => setState(() => _obscureText = !_obscureText),
        labelText: widget.labelText,
        hintText: widget.hintText,
        helperText: widget.helperText,
        errorText: widget.errorText,
        prefixIcon: widget.prefixIcon,
        prefixAppIcon: widget.prefixAppIcon,
        prefixWidget: widget.prefixWidget,
        prefixText: widget.prefixText,
        suffixIcon: widget.suffixIcon,
        suffixAppIcon: widget.suffixAppIcon,
        suffixWidget: widget.suffixWidget,
        suffixText: widget.suffixText,
        contentPadding: widget.contentPadding,
        fillColor: widget.fillColor,
      ),
    );
  }
}

/// Standardized TextFormField for form-validated flows across pages and bottom sheets.
class AppTextFormField extends StatefulWidget {
  const AppTextFormField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.helperText,
    this.prefixIcon,
    this.prefixAppIcon,
    this.prefixWidget,
    this.prefixText,
    this.suffixIcon,
    this.suffixAppIcon,
    this.suffixWidget,
    this.suffixText,
    this.isPassword = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onSaved,
    this.onFieldSubmitted,
    this.onTap,
    this.contentPadding,
    this.fillColor,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final String? labelText;
  final String? hintText;
  final String? helperText;
  final IconData? prefixIcon;
  final AppIconPair? prefixAppIcon;
  final Widget? prefixWidget;
  final String? prefixText;
  final IconData? suffixIcon;
  final AppIconPair? suffixAppIcon;
  final Widget? suffixWidget;
  final String? suffixText;
  final bool isPassword;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final bool autocorrect;
  final bool enableSuggestions;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final FormFieldSetter<String>? onSaved;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;

  @override
  State<AppTextFormField> createState() => _AppTextFormFieldState();
}

class _AppTextFormFieldState extends State<AppTextFormField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword || widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant AppTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPassword != widget.isPassword ||
        oldWidget.obscureText != widget.obscureText) {
      _obscureText = widget.isPassword || widget.obscureText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return TextFormField(
      controller: widget.controller,
      initialValue: widget.initialValue,
      focusNode: widget.focusNode,
      obscureText: _obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      inputFormatters: widget.inputFormatters,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onSaved: widget.onSaved,
      onFieldSubmitted: widget.onFieldSubmitted,
      onTap: widget.onTap,
      style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
      decoration: _buildFieldDecoration(
        context: context,
        isPassword: widget.isPassword,
        obscureText: _obscureText,
        onTogglePassword: () => setState(() => _obscureText = !_obscureText),
        labelText: widget.labelText,
        hintText: widget.hintText,
        helperText: widget.helperText,
        prefixIcon: widget.prefixIcon,
        prefixAppIcon: widget.prefixAppIcon,
        prefixWidget: widget.prefixWidget,
        prefixText: widget.prefixText,
        suffixIcon: widget.suffixIcon,
        suffixAppIcon: widget.suffixAppIcon,
        suffixWidget: widget.suffixWidget,
        suffixText: widget.suffixText,
        contentPadding: widget.contentPadding,
        fillColor: widget.fillColor,
      ),
    );
  }
}
