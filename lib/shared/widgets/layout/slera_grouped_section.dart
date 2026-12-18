import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_shadows.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Inset grouped card container with optional header, footer, and hairline dividers.
class SleraGroupedSection extends StatelessWidget {
  const SleraGroupedSection({
    super.key,
    required this.children,
    this.header,
    this.headerTrailing,
    this.footer,
    this.padding = EdgeInsets.zero,
    this.showDividers = true,
    this.dividerIndent = AppSpacing.xxl + AppSpacing.md,
    this.elevated = false,
  });

  final List<Widget> children;
  final String? header;
  final Widget? headerTrailing;
  final String? footer;
  final EdgeInsetsGeometry padding;
  final bool showDividers;
  final double dividerIndent;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null) ...[
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.xs,
                bottom: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      header!,
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ),
                  ?headerTrailing,
                ],
              ),
            ),
          ],
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: ShapeDecoration(
              color: elevated ? ext.surfaceElevatedColor : ext.cardColor,
              shape: SleraShapes.card(
                side: BorderSide(color: ext.borderHairline, width: 0.5),
              ),
              shadows: elevated && !isDark
                  ? AppShadows.subtle
                  : AppShadows.none,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _buildChildrenWithDividers(ext),
            ),
          ),
          if (footer != null) ...[
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.xs,
                right: AppSpacing.xs,
                top: AppSpacing.sm,
              ),
              child: Text(
                footer!,
                style: AppTypography.footnote.copyWith(color: ext.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildChildrenWithDividers(AppThemeExtension ext) {
    if (!showDividers || children.length <= 1) return children;
    final result = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      result.add(children[i]);
      if (i < children.length - 1) {
        result.add(
          Divider(
            height: 0.5,
            thickness: 0.5,
            indent: dividerIndent,
            color: ext.dividerColor,
          ),
        );
      }
    }
    return result;
  }
}

/// Canonical row inside [SleraGroupedSection] or standalone lists.
class SleraListTile extends StatelessWidget {
  const SleraListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.leadingIcon,
    this.leadingIconData,
    this.leadingTone,
    this.trailing,
    this.trailingText,
    this.showChevron = false,
    this.destructive = false,
    this.enabled = true,
    this.onTap,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.base,
    ),
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final AppIconPair? leadingIcon;
  final IconData? leadingIconData;
  final Color? leadingTone;
  final Widget? trailing;
  final String? trailingText;
  final bool showChevron;
  final bool destructive;
  final bool enabled;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = destructive
        ? ext.errorText
        : (enabled ? ext.textPrimary : ext.textTertiary);

    final effectiveLeading = leading ?? _buildLeadingIcon(ext, isDark);

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.hitTarget),
          child: Padding(
            padding: contentPadding,
            child: Row(
              children: [
                if (effectiveLeading != null) ...[
                  effectiveLeading,
                  const SizedBox(width: AppSpacing.base),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: titleColor,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle!,
                          style: AppTypography.footnote.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingText != null && trailingText!.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    trailingText!,
                    style: AppTypography.footnote.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ],
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trailing!,
                ],
                if (showChevron) ...[
                  const SizedBox(width: AppSpacing.xs),
                  AppIcon(
                    AppIcons.forward,
                    size: AppIconSize.inline,
                    color: ext.textTertiary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildLeadingIcon(AppThemeExtension ext, bool isDark) {
    if (leadingIcon == null && leadingIconData == null) return null;
    final tone = destructive ? ext.errorText : (leadingTone ?? ext.textPrimary);
    final bg = destructive
        ? ext.errorBg
        : (leadingTone != null
              ? leadingTone!.withValues(alpha: isDark ? 0.20 : 0.12)
              : ext.surfaceAltColor);

    return Container(
      width: 36,
      height: 36,
      decoration: ShapeDecoration(
        color: bg,
        shape: SleraShapes.badge(radius: AppRadius.sm),
      ),
      child: Center(
        child: leadingIcon != null
            ? AppIcon(leadingIcon!, size: AppIconSize.control, color: tone)
            : Icon(leadingIconData, size: AppIconSize.control, color: tone),
      ),
    );
  }
}
