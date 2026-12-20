import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import 'slera_breakpoints.dart';

/// Sticky bottom bar anchored safely above system navigation chrome.
class SleraBottomActionBar extends StatelessWidget {
  const SleraBottomActionBar({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenPadding,
      vertical: AppSpacing.base,
    ),
    this.showTopBorder = true,
    this.maxWidth,
  });

  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final bool showTopBorder;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isMediumUp = SleraBreakpoints.isMediumUp(width);
    final isDesktop = SleraBreakpoints.isDesktop(width);
    final resolvedMaxWidth = maxWidth ??
        (isDesktop ? SleraBreakpoints.feedColumnMaxWidth : double.infinity);

    Widget inner = Padding(padding: padding, child: child);
    if ((isMediumUp || maxWidth != null) && resolvedMaxWidth.isFinite) {
      inner = Align(
        alignment: Alignment.center,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: resolvedMaxWidth),
          child: inner,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? ext.cardColor,
        border: showTopBorder
            ? Border(top: BorderSide(color: ext.borderHairline, width: 0.5))
            : null,
      ),
      child: SafeArea(
        top: false,
        child: inner,
      ),
    );
  }
}
