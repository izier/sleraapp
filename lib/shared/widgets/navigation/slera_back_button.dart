import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_icons.dart';

class SleraBackButton extends StatelessWidget {
  const SleraBackButton({super.key, this.onPressed, this.color, this.tooltip});

  final VoidCallback? onPressed;
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: AppIcon(
        AppIcons.back,
        color: color ?? Theme.of(context).colorScheme.onSurface,
        size: 20,
      ),
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
