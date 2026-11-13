import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/zero_waste_expiry_provider.dart';

class ZeroWasteExpiryBanner extends ConsumerWidget {
  const ZeroWasteExpiryBanner({
    super.key,
    required this.onGenerateZeroWasteRecipe,
  });

  final VoidCallback onGenerateZeroWasteRecipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context);
    final expiringItemsAsync = ref.watch(expiringPantryItemsProvider);

    return expiringItemsAsync.when(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();

        final count = items.length;
        final service = ref.read(zeroWasteExpiryServiceProvider);
        final potentialPoints = service.calculateRescuePoints(count);

        return Container(
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.secondaryDark.withValues(alpha: 0.95),
                AppColors.secondary.withValues(alpha: 0.9),
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withValues(alpha: 0.15),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                CupertinoIcons.leaf_arrow_circlepath,
                color: AppColors.textOnDark,
                size: 28,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t?.zeroWasteAlert(count) ??
                          'Zero-Waste Alert: $count Expiring Items',
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t?.zeroWastePointsBonus(potentialPoints) ??
                          'Prevent waste & earn +$potentialPoints Slera Points!',
                      style: AppTypography.footnote.copyWith(
                        color: AppColors.textOnDark.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onGenerateZeroWasteRecipe,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    t?.cookNowAction ?? 'Cook Now',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),

    );
  }
}
