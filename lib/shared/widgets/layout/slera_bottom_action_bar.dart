import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_spacing.dart';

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
  });

  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final bool showTopBorder;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? ext.cardColor,
        border: showTopBorder
            ? Border(top: BorderSide(color: ext.borderHairline, width: 0.5))
            : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
