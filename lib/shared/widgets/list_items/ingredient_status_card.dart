import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../utils/string_utils.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';

class IngredientStatusCard extends StatelessWidget {
  const IngredientStatusCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.statusLabel,
    required this.statusColor,
    this.priceLabel,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.titleDecoration,
    this.badge,
  });

  final String title;
  final String subtitle;
  final String? priceLabel;
  final IconData icon;
  final String statusLabel;
  final Color statusColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final TextDecoration? titleDecoration;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;
    final statusContainer = Color.alphaBlend(
      statusColor.withValues(alpha: 0.14),
      theme.colorScheme.surface,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm, bottom: 4),
              child: badge!,
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: appTheme.cardColor,
              borderRadius: AppRadius.cardRadius,
              border: Border.all(color: statusColor.withValues(alpha: 0.22)),
            ),
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              borderRadius: AppRadius.cardRadius,
              child: Padding(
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
                      child: Icon(icon, color: statusColor, size: 20),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title.capitalizeAll(),
                                  maxLines: 2,
                                  style: AppTypography.headline.copyWith(
                                    decoration: titleDecoration,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: statusContainer,
                                  borderRadius: AppRadius.chipRadius,
                                ),
                                child: Text(
                                  statusLabel,
                                  style: AppTypography.caption2Emphasized
                                      .copyWith(color: statusColor),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  subtitle,
                                  style: AppTypography.footnote.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (priceLabel != null) ...[
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  priceLabel!,
                                  style: AppTypography.footnoteEmphasized
                                      .copyWith(
                                        color: theme.colorScheme.primary,
                                      ),
                                ),
                              ],
                            ],
                          ),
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
            ),
          ),
        ],
      ),
    );
  }
}
