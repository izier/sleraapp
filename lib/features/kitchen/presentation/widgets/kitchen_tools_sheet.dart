import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../pantry/presentation/widgets/pantry_chef_sheet.dart';
import '../../../pantry/presentation/widgets/subwidgets/receipt_forwarder_pairing_sheet.dart';
import '../../../shopping/presentation/widgets/subwidgets/slera_market_radar_sheet.dart';

class KitchenToolsSheet extends StatelessWidget {
  const KitchenToolsSheet({super.key});

  static Future<void> show(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: t.kitchenToolsTitle,
      child: const KitchenToolsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.kitchenToolsSubtitle,
          style: AppTypography.subheadline.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ToolTile(
          icon: CupertinoIcons.sparkles,
          iconColor: theme.colorScheme.primary,
          iconBg: isDark
              ? theme.colorScheme.primary.withValues(alpha: 0.18)
              : AppColors.primarySurface,
          title: t.pantryChefBannerTitle,
          subtitle: t.pantryChefBannerSubtitle,
          onTap: () {
            Navigator.pop(context);
            PantryChefSheet.show(context);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ToolTile(
          icon: CupertinoIcons.chart_bar_alt_fill,
          iconColor: AppColors.success,
          iconBg: isDark
              ? AppColors.successSurfaceDark
              : AppColors.successSurface,
          title: t.marketRadarBannerTitle,
          subtitle: t.marketRadarBannerSubtitle,
          onTap: () {
            Navigator.pop(context);
            SleraMarketRadarSheet.show(context);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ToolTile(
          icon: CupertinoIcons.chat_bubble_2_fill,
          iconColor: theme.colorScheme.tertiary,
          iconBg: isDark
              ? theme.colorScheme.tertiary.withValues(alpha: 0.18)
              : theme.colorScheme.tertiaryContainer,
          title: t.receiptForwarderTitle,
          subtitle: t.receiptForwarderSubtitle,
          onTap: () {
            Navigator.pop(context);
            ReceiptForwarderPairingSheet.show(context);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ToolTile(
          icon: CupertinoIcons.person_2_fill,
          iconColor: theme.colorScheme.secondary,
          iconBg: isDark
              ? theme.colorScheme.secondary.withValues(alpha: 0.18)
              : theme.colorScheme.secondaryContainer,
          title: t.householdSettings,
          subtitle: t.settingsHouseholdBoundary,
          onTap: () {
            Navigator.pop(context);
            context.push(RouteNames.householdSettings);
          },
        ),
      ],
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    return Material(
      color: appTheme.surfaceAltColor,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.headline.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_forward,
                color: theme.colorScheme.outlineVariant,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
