import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../providers/zero_waste_expiry_provider.dart';

class ZeroWasteExpiryBanner extends ConsumerWidget {
  const ZeroWasteExpiryBanner({
    super.key,
    required this.onGenerateZeroWasteRecipe,
  });

  final VoidCallback onGenerateZeroWasteRecipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context);
    final expiringItemsAsync = ref.watch(expiringPantryItemsProvider);

    return expiringItemsAsync.when(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();

        final count = items.length;
        final service = ref.read(zeroWasteExpiryServiceProvider);
        final potentialPoints = service.calculateRescuePoints(count);
        final isMini = SleraBreakpoints.of(context).isMini;

        final iconBadge = Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: ext.cardColor,
            borderRadius: AppRadius.smRadius,
          ),
          child: AppIcon(
            AppIcons.tasteRescue,
            color: ext.warningText,
            size: AppIconSize.nav,
          ),
        );

        final textContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t?.zeroWasteAlert(count) ??
                  'Zero-Waste Alert: $count Expiring Items',
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              t?.zeroWastePointsBonus(potentialPoints) ??
                  'Prevent waste & earn +$potentialPoints Slera Points!',
              style: AppTypography.footnote.copyWith(
                color: ext.textSecondary,
              ),
            ),
          ],
        );

        final actionButton = SleraButton.filled(
          size: SleraButtonSize.small,
          width: isMini ? double.infinity : null,
          label: t?.cookNowAction ?? 'Cook Now',
          onPressed: onGenerateZeroWasteRecipe,
        );

        return SleraCard.outlined(
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          borderRadius: AppRadius.lg,
          color: ext.warningBg,
          borderColor: ext.warningText.withValues(alpha: 0.35),
          child: isMini
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        iconBadge,
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: textContent),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    actionButton,
                  ],
                )
              : Row(
                  children: [
                    iconBadge,
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: textContent),
                    const SizedBox(width: AppSpacing.xs),
                    actionButton,
                  ],
                ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
