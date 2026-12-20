import 'package:material_ui/material_ui.dart';

import '../ds/slera_page_header.dart';
import '../navigation/slera_back_button.dart';

/// Unified adaptive AppBar delegating directly to Slera's frosted pill chrome
/// across mobile, tablet, desktop, and web.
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
    final effectiveLeading =
        leading ??
        (Navigator.of(context).canPop() ? const SleraBackButton() : null);

    return SleraDesktopAppBar(
      title: title,
      leading: effectiveLeading,
      automaticallyImplyLeading: false,
      actions: actions,
      glassColor: backgroundColor,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(74.0);
}
