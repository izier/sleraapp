import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';

/// Kitchen Pulse Strip provides a concise, progressive-disclosure glance
/// of the kitchen state (pantry stock, to-buy list, and expiring perishables)
/// with 1-tap navigation to the respective Kitchen workspace tabs.
class HomeKitchenPulseStrip extends ConsumerWidget {
  const HomeKitchenPulseStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final pantryLines = ref.watch(pantryLinesProvider).asData?.value ?? [];
    final shoppingItems = ref.watch(shoppingListProvider).asData?.value ?? [];

    final pantryCount = pantryLines.length;
    final toBuyCount = shoppingItems.where((i) => !i.isChecked).length;

    final now = DateTime.now();
    final expiringCount = pantryLines.where((item) {
      if (item.expirationExpected == null) return false;
      final days = item.expirationExpected!.difference(now).inDays;
      return days <= 2;
    }).length;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  _PulseChip(
                    icon: CupertinoIcons.archivebox_fill,
                    iconColor: theme.colorScheme.primary,
                    label: t.homeKitchenPulseInStock(pantryCount),
                    onTap: () => context.go('${RouteNames.kitchen}?tab=pantry'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _PulseChip(
                    icon: CupertinoIcons.cart_fill,
                    iconColor: AppColors.secondary,
                    label: t.homeKitchenPulseToBuy(toBuyCount),
                    onTap: () => context.go('${RouteNames.kitchen}?tab=shopping'),
                  ),
                  if (expiringCount > 0) ...[
                    const SizedBox(width: AppSpacing.sm),
                    _PulseChip(
                      icon: CupertinoIcons.exclamationmark_triangle_fill,
                      iconColor: AppColors.warning,
                      label: t.homeKitchenPulseExpiring(expiringCount),
                      isWarning: true,
                      onTap: () => context.go('${RouteNames.kitchen}?tab=pantry'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            onPressed: () => context.go(RouteNames.kitchen),
            icon: Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            tooltip: t.kitchen,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }
}

class _PulseChip extends StatelessWidget {
  const _PulseChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.isWarning = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    final bg = isWarning
        ? AppColors.warning.withValues(alpha: 0.12)
        : appTheme.surfaceAltColor;

    final border = isWarning
        ? AppColors.warning.withValues(alpha: 0.35)
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.2);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.chipRadius,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.chipRadius,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: iconColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: isWarning
                      ? AppColors.warning
                      : theme.colorScheme.onSurface,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
