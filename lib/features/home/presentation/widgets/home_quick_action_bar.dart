import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../shopping/presentation/widgets/subwidgets/slera_market_radar_sheet.dart';
import '../providers/home_filter_provider.dart';

/// Quick Action Bar on the Home screen providing fast, 1-tap shortcuts
/// to high-frequency culinary workflows.
class HomeQuickActionBar extends ConsumerWidget {
  const HomeQuickActionBar({super.key, this.onReadyToCookTap});

  final VoidCallback? onReadyToCookTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currentFilter = ref.watch(homeFilterProvider);
    final isReadySelected = currentFilter == HomeFilter.zeroSpend;

    final actions = [
      _QuickActionItem(
        label: t.homeQuickActionReadyToCook,
        icon: CupertinoIcons.flame_fill,
        accentColor: AppColors.success,
        isSelected: isReadySelected,
        onTap: () {
          HapticFeedback.lightImpact();
          if (isReadySelected) {
            ref.read(homeFilterProvider.notifier).state = HomeFilter.all;
          } else {
            ref.read(homeFilterProvider.notifier).state = HomeFilter.zeroSpend;
            onReadyToCookTap?.call();
          }
        },
      ),
      _QuickActionItem(
        label: t.homeQuickActionAiRecipe,
        icon: CupertinoIcons.sparkles,
        accentColor: theme.colorScheme.primary,
        onTap: () {
          HapticFeedback.lightImpact();
          RecipeImportSheet.show(context);
        },
      ),
      _QuickActionItem(
        label: t.homeQuickActionMealPlan,
        icon: CupertinoIcons.calendar,
        accentColor: AppColors.secondary,
        onTap: () {
          HapticFeedback.lightImpact();
          context.go(RouteNames.activity);
        },
      ),
      _QuickActionItem(
        label: t.homeQuickActionFoodReels,
        icon: CupertinoIcons.play_circle_fill,
        accentColor: AppColors.primary,
        onTap: () {
          HapticFeedback.lightImpact();
          context.push(RouteNames.videoFeed, extra: {'initialIndex': 0});
        },
      ),
      _QuickActionItem(
        label: t.marketRadarTitle,
        icon: CupertinoIcons.chart_bar_alt_fill,
        accentColor: theme.colorScheme.tertiary,
        onTap: () {
          HapticFeedback.lightImpact();
          SleraMarketRadarSheet.show(context);
        },
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: actions.map((action) {
          final isLast = action == actions.last;
          return Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : AppSpacing.sm),
            child: _QuickActionCapsule(item: action),
          );
        }).toList(),
      ),
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.isSelected = false,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final bool isSelected;
}

class _QuickActionCapsule extends StatelessWidget {
  const _QuickActionCapsule({required this.item});

  final _QuickActionItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    final bg = item.isSelected
        ? item.accentColor.withValues(alpha: 0.18)
        : appTheme.surfaceAltColor;

    final borderColor = item.isSelected
        ? item.accentColor.withValues(alpha: 0.6)
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.35);

    final textColor = item.isSelected
        ? item.accentColor
        : theme.colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: AppRadius.chipRadius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.chipRadius,
            border: Border.all(
              color: borderColor,
              width: item.isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, size: 16, color: item.accentColor),
              const SizedBox(width: AppSpacing.xs),
              Text(
                item.label,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: textColor,
                  fontWeight: item.isSelected
                      ? FontWeight.bold
                      : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
