import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Visual tone for [SleraBadge].
enum SleraBadgeTone { neutral, primary, success, warning, error, info, ai }

/// Standardized semantic pill / tag badge backed by design tokens.
class SleraBadge extends StatelessWidget {
  const SleraBadge({
    super.key,
    required this.label,
    this.tone = SleraBadgeTone.neutral,
    this.icon,
    this.iconData,
    this.compact = false,
    this.solid = false,
    this.showBorder = false,
    this.customColor,
  });

  final String label;
  final SleraBadgeTone tone;
  final AppIconPair? icon;
  final IconData? iconData;
  final bool compact;
  final bool solid;
  final bool showBorder;
  final Color? customColor;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _resolvePalette(ext, isDark);
    final bg = solid ? palette.solidBg : palette.softBg;
    final fg = solid ? palette.solidFg : palette.fg;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.base,
        vertical: compact ? AppSpacing.xxs : AppSpacing.xs,
      ),
      decoration: ShapeDecoration(
        color: bg,
        shape: showBorder
            ? SleraShapes.pill(
                side: BorderSide(
                  color: fg.withValues(alpha: 0.25),
                  width: 0.75,
                ),
              )
            : SleraShapes.pill(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(
              icon!,
              size: compact ? AppIconSize.micro : AppIconSize.inline,
              color: fg,
            ),
            SizedBox(width: compact ? AppSpacing.xs : AppSpacing.xs6),
          ] else if (iconData != null) ...[
            Icon(
              iconData,
              size: compact ? AppIconSize.micro : AppIconSize.inline,
              color: fg,
            ),
            SizedBox(width: compact ? AppSpacing.xs : AppSpacing.xs6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (compact
                          ? AppTypography.caption2Emphasized
                          : AppTypography.caption1Emphasized)
                      .copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }

  _BadgePalette _resolvePalette(AppThemeExtension ext, bool isDark) {
    if (customColor != null) {
      final isLightFill =
          ThemeData.estimateBrightnessForColor(customColor!) ==
          Brightness.light;
      return _BadgePalette(
        softBg: customColor!.withValues(alpha: isDark ? 0.22 : 0.12),
        solidBg: customColor!,
        fg: customColor!,
        solidFg: isLightFill ? AppColors.textPrimary : AppColors.textOnPrimary,
      );
    }
    return switch (tone) {
      SleraBadgeTone.neutral => _BadgePalette(
        softBg: ext.tagBg,
        solidBg: ext.textPrimary,
        fg: ext.tagText,
        solidFg: ext.bgColor,
      ),
      SleraBadgeTone.primary => _BadgePalette(
        softBg: ext.tonalBg,
        solidBg: AppColors.primary,
        fg: ext.primaryText,
        solidFg: AppColors.textOnPrimary,
      ),
      SleraBadgeTone.success => _BadgePalette(
        softBg: ext.successBg,
        solidBg: AppColors.success,
        fg: ext.successText,
        solidFg: AppColors.textOnPrimary,
      ),
      SleraBadgeTone.warning => _BadgePalette(
        softBg: ext.warningBg,
        solidBg: AppColors.warning,
        fg: ext.warningText,
        solidFg: AppColors.textPrimary,
      ),
      SleraBadgeTone.error => _BadgePalette(
        softBg: ext.errorBg,
        solidBg: AppColors.error,
        fg: ext.errorText,
        solidFg: AppColors.textOnPrimary,
      ),
      SleraBadgeTone.info => _BadgePalette(
        softBg: ext.infoBg,
        solidBg: AppColors.info,
        fg: ext.infoText,
        solidFg: AppColors.textOnPrimary,
      ),
      SleraBadgeTone.ai => _BadgePalette(
        softBg: ext.aiBg,
        solidBg: AppColors.aiMagic,
        fg: ext.aiText,
        solidFg: AppColors.textOnPrimary,
      ),
    };
  }
}

class _BadgePalette {
  const _BadgePalette({
    required this.softBg,
    required this.solidBg,
    required this.fg,
    required this.solidFg,
  });

  final Color softBg;
  final Color solidBg;
  final Color fg;
  final Color solidFg;
}
