import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import 'slera_button.dart';

/// Backwards-compatible adaptive button delegating to [SleraButton] tokens & physics.
class AdaptiveButton extends StatelessWidget {
  const AdaptiveButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color,
    this.textColor,
    this.borderRadius = AppRadius.md,
    this.padding,
    this.isSecondary = false,
    this.width,
    this.height,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? textColor;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool isSecondary;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final resolvedAccent = color ?? AppColors.primary;
    final resolvedFg = isSecondary
        ? (textColor ?? color ?? ext.primaryText)
        : (textColor ?? AppColors.textOnPrimary);

    return SizedBox(
      width: width,
      height: height,
      child: SleraButton(
        variant: isSecondary
            ? SleraButtonVariant.outlined
            : SleraButtonVariant.filled,
        backgroundColor: isSecondary ? AppColors.transparent : resolvedAccent,
        foregroundColor: resolvedFg,
        padding:
            padding ??
            const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.base,
            ),
        width: width,
        onPressed: onPressed,
        child: child,
      ),
    );
  }
}
