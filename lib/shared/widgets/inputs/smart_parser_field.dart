import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../buttons/slera_icon_button.dart';
import '../loading/loading_widgets.dart';

class SmartParserField extends StatefulWidget {
  const SmartParserField({
    super.key,
    required this.hintText,
    required this.onParsed,
    this.isProcessing = false,
    this.keyboardType,
    this.minLines,
    this.maxLines,
    this.textInputAction,
    this.controller,
    this.focusNode,
  });

  final String hintText;
  final Function(String) onParsed;
  final bool isProcessing;
  final TextInputType? keyboardType;
  final int? minLines;
  final int? maxLines;
  final TextInputAction? textInputAction;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  @override
  State<SmartParserField> createState() => _SmartParserFieldState();
}

class _SmartParserFieldState extends State<SmartParserField> {
  TextEditingController? _ownedController;

  TextEditingController get _effectiveController =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _effectiveController.text.trim();
    if (text.isEmpty) return;
    widget.onParsed(text);
    _effectiveController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillColor = widget.isProcessing
        ? AppColors.aiMagic.withValues(alpha: isDark ? 0.14 : 0.06)
        : ext.surfaceAltColor;

    return AnimatedContainer(
      duration: AppAnimations.fast,
      curve: AppAnimations.standard,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: AppRadius.inputRadius,
        border: Border.all(
          color: widget.isProcessing ? AppColors.aiMagic : ext.borderHairline,
          width: widget.isProcessing ? 1.25 : 0.8,
        ),
      ),
      child: TextField(
        controller: _effectiveController,
        focusNode: widget.focusNode,
        keyboardType: widget.keyboardType,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        textInputAction: widget.textInputAction,
        textAlignVertical: TextAlignVertical.center,
        onSubmitted: (_) => _submit(),
        style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
        decoration: InputDecoration(
          hintText: widget.hintText,
          fillColor: AppColors.transparent,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: AppSpacing.hitTarget,
            minHeight: AppSpacing.hitTarget,
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: AppSpacing.hitTarget,
            minHeight: AppSpacing.hitTarget,
          ),
          prefixIcon: Center(
            widthFactor: 1.0,
            heightFactor: 1.0,
            child: AppIcon(
              AppIcons.aiSparkles,
              selected: widget.isProcessing,
              size: AppIconSize.control,
              color: widget.isProcessing ? AppColors.aiMagic : ext.textTertiary,
            ),
          ),
          suffixIcon: widget.isProcessing
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.base),
                  child: SizedBox(
                    width: AppIconSize.control,
                    height: AppIconSize.control,
                    child: AppleLoadingIndicator(
                      size: AppIconSize.control,
                      color: AppColors.aiMagic,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : Center(
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs6),
                    child: SleraIconButton.filled(
                      appIcon: AppIcons.arrowUp,
                      size: SleraIconButtonSize.small,
                      onPressed: _submit,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
