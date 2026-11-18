import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Standardized Slera popup menu item with aligned icon and text.
class SleraPopupMenuItem<T> extends PopupMenuItem<T> {
  SleraPopupMenuItem({
    super.key,
    required super.value,
    super.enabled = true,
    super.onTap,
    required String text,
    AppIconPair? appIcon,
    bool selected = false,
    String? svgAsset,
    IconData? icon,
    Color? color,
    bool isDestructive = false,
  }) : super(
         child: SleraMenuRow(
           text: text,
           appIcon: appIcon,
           selected: selected,
           svgAsset: svgAsset,
           icon: icon,
           color: isDestructive ? AppColors.error : color,
         ),
       );
}

/// Row layout used inside unified popup menus and action sheets.
class SleraMenuRow extends StatelessWidget {
  const SleraMenuRow({
    super.key,
    required this.text,
    this.appIcon,
    this.selected = false,
    this.svgAsset,
    this.icon,
    this.color,
  });

  final String text;
  final AppIconPair? appIcon;
  final bool selected;
  final String? svgAsset;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.onSurface;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (appIcon != null)
          AppIcon(
            appIcon!,
            selected: selected,
            size: 18,
            color: effectiveColor,
          )
        else if (svgAsset != null)
          AppIcon.svg(
            svgAsset!,
            selected: selected,
            size: 18,
            color: effectiveColor,
          )
        else if (icon != null)
          Icon(icon, size: 18, color: effectiveColor),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            text,
            style: AppTypography.subheadline.copyWith(
              color: effectiveColor,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
