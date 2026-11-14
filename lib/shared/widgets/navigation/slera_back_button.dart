import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';

class SleraBackButton extends StatelessWidget {
  const SleraBackButton({super.key, this.onPressed, this.color, this.tooltip});

  final VoidCallback? onPressed;
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return IconButton(
      icon: AppIcon(
        AppIcons.back,
        color: color ?? ext.textPrimary,
        size: AppIconSize.control,
      ),
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
