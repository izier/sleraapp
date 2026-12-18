import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_typography.dart';
import 'slera_brand_mark.dart';

enum SleraStatusTone { info, error, success }

/// Centered empty-state surface over the subtle Slera brand lattice.
class SleraEmptyState extends StatelessWidget {
  const SleraEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final Widget icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Container(
      decoration: BoxDecoration(
        color: ext.surfaceElevatedColor,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: ext.borderHairline),
      ),
      child: SleraBrandLatticeBackdrop(
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: ext.tonalBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: IconTheme(
                    data: IconThemeData(size: 26, color: ext.primaryText),
                    child: icon,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.title2Emphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: AppTypography.subheadline.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: 16),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline status banner for contextual feedback and actions.
class SleraStatusBanner extends StatelessWidget {
  const SleraStatusBanner({
    super.key,
    required this.message,
    this.tone = SleraStatusTone.info,
    this.action,
  });

  final String message;
  final SleraStatusTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final (bg, fg, border) = switch (tone) {
      SleraStatusTone.info => (ext.tonalBg, ext.primaryText, ext.tonalBorder),
      SleraStatusTone.error => (
          ext.errorBg,
          ext.errorText,
          ext.errorText.withValues(alpha: 0.24),
        ),
      SleraStatusTone.success => (
          ext.successBg,
          ext.successText,
          ext.successText.withValues(alpha: 0.24),
        ),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                style: AppTypography.footnoteEmphasized.copyWith(color: fg),
              ),
            ),
            if (action != null) ...[
              const SizedBox(width: 12),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
