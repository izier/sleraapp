import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../layout/slera_card.dart';

/// Canonical spinner sizes used across Slera.
enum AppleLoadingSize {
  small(16.0),
  medium(24.0),
  large(32.0);

  const AppleLoadingSize(this.dimension);

  final double dimension;
}

/// Unified adaptive loading indicator.
/// Uses a Cupertino-style activity affordance across Slera.
class AppleLoadingIndicator extends StatelessWidget {
  const AppleLoadingIndicator({
    super.key,
    this.size = 24.0,
    this.color = AppColors.primary,
    this.strokeWidth = 2.0,
  });

  const AppleLoadingIndicator.small({
    super.key,
    this.color = AppColors.primary,
    this.strokeWidth = 2.0,
  }) : size = 16.0;

  const AppleLoadingIndicator.medium({
    super.key,
    this.color = AppColors.primary,
    this.strokeWidth = 2.0,
  }) : size = 24.0;

  const AppleLoadingIndicator.large({
    super.key,
    this.color = AppColors.primary,
    this.strokeWidth = 2.0,
  }) : size = 32.0;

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

/// Canonical centered loading layout for pages, tabs, and modal sheets.
class AppleLoadingView extends StatelessWidget {
  const AppleLoadingView({
    super.key,
    this.message,
    this.size = AppleLoadingSize.medium,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.useSliver = false,
  });

  final String? message;
  final AppleLoadingSize size;
  final EdgeInsetsGeometry padding;
  final bool useSliver;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final trimmedMessage = message?.trim();

    final body = Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AppleLoadingIndicator(size: size.dimension),
            if (trimmedMessage != null && trimmedMessage.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                trimmedMessage,
                style: AppTypography.footnote.copyWith(color: ext.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );

    if (useSliver) {
      return SliverFillRemaining(hasScrollBody: false, child: body);
    }
    return body;
  }
}

/// Adaptive linear progress indicator
/// Used for horizontal determinate and indeterminate loading bars.
class AppleLinearProgressIndicator extends StatelessWidget {
  const AppleLinearProgressIndicator({
    super.key,
    this.value,
    this.height = 4.0,
    this.color = AppColors.primary,
    this.backgroundColor,
  });

  final double? value;
  final double height;
  final Color color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: AppRadius.pillRadius,
        child: LinearProgressIndicator(
          value: value,
          minHeight: height,
          valueColor: AlwaysStoppedAnimation<Color>(color),
          backgroundColor: backgroundColor ?? color.withValues(alpha: 0.14),
        ),
      ),
    );
  }
}

/// Blocking loading overlay with an elevated card and adaptive spinner.
class AppleLoadingOverlay extends StatelessWidget {
  const AppleLoadingOverlay({super.key, this.message, this.backgroundColor});

  final String? message;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final trimmedMessage = message?.trim();

    return ColoredBox(
      color: backgroundColor ?? AppColors.overlayLight,
      child: Center(
        child: SleraCard.elevated(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppleLoadingIndicator.large(),
              if (trimmedMessage != null && trimmedMessage.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.base),
                Text(
                  trimmedMessage,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small inline loading indicator for buttons and compact controls.
class AppleSmallLoadingIndicator extends StatelessWidget {
  const AppleSmallLoadingIndicator({super.key, this.color = AppColors.primary});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppleLoadingIndicator.small(color: color);
  }
}
