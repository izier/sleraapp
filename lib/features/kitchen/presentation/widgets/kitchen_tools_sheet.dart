import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/config/feature_flags.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../pantry/presentation/widgets/pantry_chef_sheet.dart';
import '../../../pantry/presentation/widgets/subwidgets/receipt_forwarder_pairing_sheet.dart';
import '../../../shopping/presentation/widgets/subwidgets/slera_market_radar_sheet.dart';

class KitchenToolsSheet extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final showMarketRadar = ref.watch(
      isFeatureGloballyEnabledProvider(AppFeature.marketRadarTrends),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.kitchenToolsSubtitle,
          style: AppTypography.subheadline.copyWith(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ToolTile(
          svgIcon: SleraIcons.sparklesFill,
          iconColor: AppColors.primary,
          iconBg: isDark
              ? AppColors.primary.withValues(alpha: 0.18)
              : AppColors.primarySurface,
          title: t.pantryChefBannerTitle,
          subtitle: t.pantryChefBannerSubtitle,
          onTap: () {
            Navigator.pop(context);
            PantryChefSheet.show(context);
          },
        ),
        if (showMarketRadar) ...[
          const SizedBox(height: AppSpacing.sm),
          _ToolTile(
            svgIcon: SleraIcons.chart_pieFill,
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
        ],
        if (FeatureFlags.enableMessagingReceiptForwarder) ...[
          const SizedBox(height: AppSpacing.sm),
          _ToolTile(
            svgIcon: SleraIcons.chat_bubble_2Fill,
            iconColor: AppColors.info,
            iconBg: isDark ? AppColors.infoSurfaceDark : AppColors.infoSurface,
            title: t.receiptForwarderTitle,
            subtitle: t.receiptForwarderSubtitle,
            onTap: () {
              Navigator.pop(context);
              ReceiptForwarderPairingSheet.show(context);
            },
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        _ToolTile(
          svgIcon: SleraIcons.person_2Fill,
          iconColor: isDark ? AppColors.secondaryLight : AppColors.secondaryDark,
          iconBg: isDark
              ? AppColors.warningSurfaceDark
              : AppColors.warningSurface,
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
    required this.svgIcon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String svgIcon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appTheme =
        Theme.of(context).extension<AppThemeExtension>() ?? AppThemeExtension.light;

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
                width: AppSpacing.xxl,
                height: AppSpacing.xxl,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Center(
                  child: AppIcon.svg(
                    svgIcon,
                    size: AppIconSize.control,
                    color: iconColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.headline.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs / 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption1.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              AppIcon.svg(
                SleraIcons.chevron_forward,
                color: isDark ? AppColors.borderDark : AppColors.textTertiary,
                size: AppIconSize.inline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
