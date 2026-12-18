import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Unified large-title desktop & standalone page header matching Kalre's `PageHeader`.
class SleraPageHeader extends StatelessWidget {
  const SleraPageHeader({
    super.key,
    required this.title,
    this.leading,
    this.eyebrow,
    this.subtitle,
    this.actions,
  });

  final String title;
  final Widget? leading;
  final String? eyebrow;
  final String? subtitle;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[
          leading!,
          const SizedBox(width: AppSpacing.base),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: ext.primaryText,
                    letterSpacing: 0.66,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title1Emphasized.copyWith(
                  fontSize: 28,
                  letterSpacing: -0.9,
                  height: 1.15,
                  color: ext.textPrimary,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subheadline.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actions != null && actions!.isNotEmpty) ...[
          const SizedBox(width: AppSpacing.base),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions!,
          ),
        ],
      ],
    );
  }
}

List<Widget>? _spaceAppBarActions(List<Widget>? actions, double actionGap) {
  if (actions == null || actions.isEmpty) return null;
  final spaced = <Widget>[];
  for (var i = 0; i < actions.length; i++) {
    if (i > 0) spaced.add(SizedBox(width: actionGap));
    spaced.add(actions[i]);
  }
  return spaced;
}

/// Unified desktop `AppBar` matching Kalre's `PageHeader` & `SleraPageHeader`
/// visual tokens (flat bg surface, 28px semibold title, unified side padding,
/// and uniform 8px action button spacing).
class SleraDesktopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SleraDesktopAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.leadingWidth,
    this.automaticallyImplyLeading = true,
    this.actions,
    this.sidePadding = AppSpacing.screenPadding,
    this.actionGap = AppSpacing.sm,
    this.toolbarHeight = 68.0,
  }) : assert(title != null || titleWidget != null);

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final double? leadingWidth;
  final bool automaticallyImplyLeading;
  final List<Widget>? actions;
  final double sidePadding;
  final double actionGap;
  final double toolbarHeight;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return AppBar(
      toolbarHeight: toolbarHeight,
      automaticallyImplyLeading: automaticallyImplyLeading,
      leadingWidth: leadingWidth,
      leading: leading,
      titleSpacing: leading == null ? sidePadding : AppSpacing.sm,
      actionsPadding: EdgeInsetsDirectional.only(end: sidePadding),
      backgroundColor: ext.bgColor,
      surfaceTintColor: AppColors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: AppTypography.title1Emphasized.copyWith(
        fontSize: 28,
        letterSpacing: -0.9,
        height: 1.15,
        color: ext.textPrimary,
      ),
      title: titleWidget ??
          Text(
            title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      actions: _spaceAppBarActions(actions, actionGap),
    );
  }
}

/// Unified mobile/tablet collapsible `SliverAppBar.large` enforcing identical
/// horizontal margins, flat background, and uniform `actionGap` spacing
/// between right-aligned action buttons across all Slera pages.
class SleraSliverAppBar extends StatelessWidget {
  const SleraSliverAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.leadingWidth,
    this.automaticallyImplyLeading = true,
    this.actions,
    this.sidePadding = AppSpacing.screenPadding,
    this.actionGap = AppSpacing.sm,
    this.pinned = true,
  }) : assert(title != null || titleWidget != null);

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final double? leadingWidth;
  final bool automaticallyImplyLeading;
  final List<Widget>? actions;
  final double sidePadding;
  final double actionGap;
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return SliverAppBar.large(
      pinned: pinned,
      automaticallyImplyLeading: automaticallyImplyLeading,
      leadingWidth: leadingWidth,
      leading: leading,
      titleSpacing: leading == null ? sidePadding : AppSpacing.sm,
      actionsPadding: EdgeInsetsDirectional.only(end: sidePadding),
      backgroundColor: ext.bgColor,
      surfaceTintColor: AppColors.transparent,
      scrolledUnderElevation: 0,
      title: titleWidget ??
          Text(
            title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      actions: _spaceAppBarActions(actions, actionGap),
    );
  }
}
