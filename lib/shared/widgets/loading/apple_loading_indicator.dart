import 'package:bumbu/app/theme/tokens/app_typography.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_spacing.dart';

/// Unified adaptive loading indicator.
/// Uses native-feeling progress affordances on each platform.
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
        child: CircularProgressIndicator.adaptive(
          strokeWidth: strokeWidth,
          valueColor: AlwaysStoppedAnimation<Color>(color),
          backgroundColor: color.withValues(alpha: 0.1),
        ),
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
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: LinearProgressIndicator(
          minHeight: height,
          valueColor: AlwaysStoppedAnimation<Color>(color),
          backgroundColor: Colors.transparent,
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
    final theme = Theme.of(context);

    return Container(
      color: backgroundColor,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppleLoadingIndicator(size: 32.0),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: theme.colorScheme.onSurface,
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
  const AppleSmallLoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 16,
      height: 16,
      child: AppleLoadingIndicator(size: 16.0, strokeWidth: 2.0),
    );
  }
}
