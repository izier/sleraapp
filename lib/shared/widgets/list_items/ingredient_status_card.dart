import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../utils/string_utils.dart';
import '../badges/slera_badge.dart';
import '../layout/slera_card.dart';

class IngredientStatusCard extends StatelessWidget {
  const IngredientStatusCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.appIcon,
    required this.statusLabel,
    required this.statusColor,
    this.priceLabel,
    this.attributionLabel,
    this.attributionIcon,
    this.attributionAppIcon,
    this.attributionIconSelected = false,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.titleDecoration,
    this.badge,
    this.margin = const EdgeInsets.only(bottom: AppSpacing.sm),
  }) : assert(icon != null || appIcon != null);

  final String title;
  final String subtitle;
  final String? priceLabel;
  final String? attributionLabel;
  final IconData? attributionIcon;
  final AppIconPair? attributionAppIcon;
  final bool attributionIconSelected;
  final IconData? icon;
  final AppIconPair? appIcon;
  final String statusLabel;
  final Color statusColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final TextDecoration? titleDecoration;
  final Widget? badge;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final statusContainer = Color.alphaBlend(
      statusColor.withValues(alpha: 0.14),
      ext.cardColor,
    );

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge != null)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.sm,
                bottom: AppSpacing.xs,
              ),
              child: badge!,
            ),
          SleraCard.elevated(
            onTap: onTap,
            onLongPress: onLongPress,
            borderColor: statusColor.withValues(alpha: 0.25),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: AppSpacing.xxl,
                  height: AppSpacing.xxl,
                  decoration: BoxDecoration(
                    color: statusContainer,
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  child: appIcon != null
                      ? AppIcon(
                          appIcon!,
                          color: statusColor,
                          size: AppIconSize.control,
                        )
                      : Icon(
                          icon,
                          color: statusColor,
                          size: AppIconSize.control,
                        ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xxs,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              title.capitalizeAll(),
                              maxLines: 2,
                              style: AppTypography.headline.copyWith(
                                color: ext.textPrimary,
                                decoration: titleDecoration,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            SleraBadge(
                              label: statusLabel,
                              customColor: statusColor,
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              subtitle,
                              style: AppTypography.footnote.copyWith(
                                color: ext.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (priceLabel != null) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              priceLabel!,
                              style: AppTypography.footnoteEmphasized.copyWith(
                                color: ext.primaryText,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (attributionLabel != null &&
                          attributionLabel!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (attributionAppIcon != null)
                              AppIcon(
                                attributionAppIcon!,
                                selected: attributionIconSelected,
                                size: 12,
                                color: ext.textTertiary,
                              )
                            else if (attributionIcon != null)
                              Icon(
                                attributionIcon,
                                size: 12,
                                color: ext.textTertiary,
                              )
                            else
                              AppIcon(
                                AppIcons.profile,
                                selected: true,
                                size: 12,
                                color: ext.textTertiary,
                              ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                attributionLabel!,
                                style: AppTypography.caption2Emphasized
                                    .copyWith(color: ext.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trailing!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
