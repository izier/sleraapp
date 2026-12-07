import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../navigation/slera_back_button.dart';
import 'slera_breakpoints.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';

class AdaptiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdaptiveAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.centerTitle = true,
    this.elevation = 0,
    this.backgroundColor,
  });
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final double elevation;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final isIOS = !kIsWeb && Platform.isIOS;
    final theme = Theme.of(context);
    final isMini = SleraBreakpoints.of(context).isMini;
    final effectiveLeading =
        leading ??
        (Navigator.of(context).canPop() ? const SleraBackButton() : null);

    if (isIOS) {
      return CupertinoNavigationBar(
        middle: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.headline.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        trailing: actions != null && actions!.isNotEmpty
            ? Row(mainAxisSize: MainAxisSize.min, children: actions!)
            : null,
        leading: effectiveLeading,
        backgroundColor:
            backgroundColor ?? theme.colorScheme.surface.withValues(alpha: 0.8),
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: 0.0, // One physical pixel.
          ),
        ),
      );
    }

    return AppBar(
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.headline.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
      actions: actions,
      actionsPadding: isMini
          ? const EdgeInsetsDirectional.only(end: AppSpacing.base)
          : null,
      titleSpacing: isMini && effectiveLeading != null ? AppSpacing.sm : null,
      leading: effectiveLeading,
      leadingWidth: effectiveLeading != null
          ? SleraBackButton.appBarLeadingWidth
          : null,
      centerTitle: centerTitle,
      elevation: elevation,
      backgroundColor: backgroundColor,
      surfaceTintColor: AppColors.transparent,
      scrolledUnderElevation: 0,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
