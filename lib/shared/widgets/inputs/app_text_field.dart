import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_typography.dart';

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
    this.prefixWidget,
    this.prefixText,
    this.suffixIcon,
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
  final Widget? prefixWidget;
  final String? prefixText;
  final IconData? suffixIcon;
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget? leadingIconWidget;
    if (widget.prefixWidget != null) {
      leadingIconWidget = widget.prefixWidget;
    } else if (widget.prefixIcon != null) {
      leadingIconWidget = Icon(
        widget.prefixIcon,
        size: 18,
        color: widget.errorText != null
            ? AppColors.error
            : (isDark
                ? AppColors.textTertiaryDark
                : AppColors.textTertiary),
      );
    }

    Widget? trailingIconWidget;
    if (widget.isPassword) {
      trailingIconWidget = IconButton(
        icon: Icon(
          _obscureText
              ? CupertinoIcons.eye_slash
              : CupertinoIcons.eye,
          size: 18,
          color: isDark
              ? AppColors.textTertiaryDark
              : AppColors.textTertiary,
        ),
        onPressed: () => setState(() => _obscureText = !_obscureText),
      );
    } else if (widget.suffixWidget != null) {
      trailingIconWidget = widget.suffixWidget;
    } else if (widget.suffixIcon != null) {
      trailingIconWidget = Icon(
        widget.suffixIcon,
        size: 18,
        color: widget.errorText != null
            ? AppColors.error
            : (isDark
                ? AppColors.textTertiaryDark
                : AppColors.textTertiary),
      );
    }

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
      style: AppTypography.subheadline.copyWith(
        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        helperText: widget.helperText,
        errorText: widget.errorText,
        prefixIcon: leadingIconWidget,
        prefixText: widget.prefixText,
        suffixIcon: trailingIconWidget,
        suffixText: widget.suffixText,
        fillColor: widget.fillColor,
        contentPadding: widget.contentPadding ??
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    this.prefixWidget,
    this.prefixText,
    this.suffixIcon,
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
  final Widget? prefixWidget;
  final String? prefixText;
  final IconData? suffixIcon;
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget? leadingIconWidget;
    if (widget.prefixWidget != null) {
      leadingIconWidget = widget.prefixWidget;
    } else if (widget.prefixIcon != null) {
      leadingIconWidget = Icon(
        widget.prefixIcon,
        size: 18,
        color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiary,
      );
    }

    Widget? trailingIconWidget;
    if (widget.isPassword) {
      trailingIconWidget = IconButton(
        icon: Icon(
          _obscureText
              ? CupertinoIcons.eye_slash
              : CupertinoIcons.eye,
          size: 18,
          color: isDark
              ? AppColors.textTertiaryDark
              : AppColors.textTertiary,
        ),
        onPressed: () => setState(() => _obscureText = !_obscureText),
      );
    } else if (widget.suffixWidget != null) {
      trailingIconWidget = widget.suffixWidget;
    } else if (widget.suffixIcon != null) {
      trailingIconWidget = Icon(
        widget.suffixIcon,
        size: 18,
        color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiary,
      );
    }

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
      style: AppTypography.subheadline.copyWith(
        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        helperText: widget.helperText,
        prefixIcon: leadingIconWidget,
        prefixText: widget.prefixText,
        suffixIcon: trailingIconWidget,
        suffixText: widget.suffixText,
        fillColor: widget.fillColor,
        contentPadding: widget.contentPadding ??
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
