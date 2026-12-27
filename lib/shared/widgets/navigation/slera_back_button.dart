import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_names.dart';
import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../buttons/slera_icon_button.dart';

void _handleDefaultBack(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null && router.canPop()) {
    router.pop();
    return;
  }
  final navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.maybePop();
    return;
  }
  router?.go(RouteNames.home);
}

class SleraBackButton extends StatelessWidget {
  const SleraBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.backgroundColor,
    this.tooltip,
    this.appIcon = AppIcons.back,
    this.size = SleraIconButtonSize.medium,
  });

  final VoidCallback? onPressed;
  final Color? color;
  final Color? backgroundColor;
  final String? tooltip;
  final AppIconPair appIcon;
  final SleraIconButtonSize size;

  /// Canonical width for `AppBar.leadingWidth` / `SliverAppBar.leadingWidth`
  /// so the 44px leading button sits at `AppSpacing.screenPadding` (16px) from
  /// the screen edge (`16 + 44 = 60`).
  static const double appBarLeadingWidth = AppSpacing.screenPadding + 44.0;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDarkForeground = color == AppColors.textOnDark;
    final resolvedBg =
        backgroundColor ??
        (isDarkForeground ? AppColors.overlayMid : ext.surfaceAltColor);
    final button = SleraIconButton.tonal(
      appIcon: appIcon,
      size: size,
      color: resolvedBg,
      iconColor: color ?? ext.textPrimary,
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => _handleDefaultBack(context),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // When placed inside an AppBar / SliverAppBar leading slot (bounded width <= 72),
        // align the button to the right edge of the slot so its left margin equals
        // (slotWidth - buttonDimension), i.e. 16px when leadingWidth is 60px, or
        // 12px in default 56px slots (twice the previous 6px margin).
        if (constraints.hasBoundedWidth &&
            constraints.maxWidth >= size.dimension &&
            constraints.maxWidth <= 72.0) {
          return Align(
            alignment: AlignmentDirectional.centerEnd,
            child: button,
          );
        }
        return button;
      },
    );
  }
}
