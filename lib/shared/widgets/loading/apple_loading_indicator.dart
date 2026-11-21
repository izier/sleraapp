import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Unified adaptive loading indicator.
/// Uses a Cupertino-style activity affordance across SLERA.
class AppleLoadingIndicator extends StatelessWidget {
  const AppleLoadingIndicator({
    super.key,
    this.size = 24.0,
    this.color = AppColors.primary,
    this.strokeWidth = 2.0,
  });

  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CupertinoActivityIndicator(radius: size / 2, color: color),
      ),
    );
  }
}

/// Adaptive linear progress indicator
/// Used for horizontal loading bars
class AppleLinearProgressIndicator extends StatelessWidget {
  const AppleLinearProgressIndicator({
    super.key,
    this.height = 4.0,
    this.color = AppColors.primary,
    this.backgroundColor,
  });

  final double height;
  final Color color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: backgroundColor ?? color.withValues(alpha: 0.1),
          borderRadius: AppRadius.pillRadius,
        ),
        child: LinearProgressIndicator(
          minHeight: height,
          valueColor: AlwaysStoppedAnimation<Color>(color),
          backgroundColor: AppColors.transparent,
        ),
      ),
    );
  }
}

/// Full-screen loading overlay with adaptive spinner
class AppleLoadingOverlay extends StatelessWidget {
  const AppleLoadingOverlay({super.key, this.message, this.backgroundColor});

  final String? message;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return Container(
      color: backgroundColor,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppleLoadingIndicator(size: AppSpacing.xl),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small inline loading indicator for buttons
class AppleSmallLoadingIndicator extends StatelessWidget {
  const AppleSmallLoadingIndicator({super.key, this.color = AppColors.primary});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppIconSize.inline,
      height: AppIconSize.inline,
      child: AppleLoadingIndicator(
        size: AppIconSize.inline,
        color: color,
        strokeWidth: 2.0,
      ),
    );
  }
}
