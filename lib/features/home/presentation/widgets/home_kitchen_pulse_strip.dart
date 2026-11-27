import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);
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

    return SleraCard.outlined(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: AppSpacing.xs6,
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  _PulseChip(
                    icon: AppIcons.pantry,
                    iconColor: ext.primaryText,
                    label: t.homeKitchenPulseInStock(pantryCount),
                    onTap: () => context.go('${RouteNames.kitchen}?tab=pantry'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _PulseChip(
                    icon: AppIcons.shopping,
                    iconColor: AppColors.secondary,
                    label: t.homeKitchenPulseToBuy(toBuyCount),
                    onTap: () => context.go('${RouteNames.kitchen}?tab=shopping'),
                  ),
                  if (expiringCount > 0) ...[
                    const SizedBox(width: AppSpacing.sm),
                    _PulseChip(
                      icon: AppIcons.warning,
                      iconColor: ext.warningText,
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
          SleraIconButton.ghost(
            onPressed: () => context.go(RouteNames.kitchen),
            appIcon: AppIcons.forward,
            iconColor: ext.textSecondary,
            size: SleraIconButtonSize.small,
            tooltip: t.kitchen,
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

  final AppIconPair icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final appTheme = AppThemeExtension.of(context);

    final bg = isWarning ? appTheme.warningBg : appTheme.surfaceAltColor;

    final border = isWarning
        ? appTheme.warningText.withValues(alpha: 0.3)
        : appTheme.borderHairline;

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.chipRadius,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.chipRadius,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                icon,
                selected: true,
                size: AppIconSize.inline - 2,
                color: iconColor,
              ),
              const SizedBox(width: AppSpacing.inlineGap),
              Text(
                label,
                style: AppTypography.footnoteEmphasized.copyWith(
                  color: isWarning ? appTheme.warningText : appTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
