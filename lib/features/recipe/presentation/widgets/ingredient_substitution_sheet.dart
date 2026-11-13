import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../providers/ingredient_substitution_provider.dart';

class IngredientSubstitutionSheet extends ConsumerWidget {
  const IngredientSubstitutionSheet({
    super.key,
    required this.ingredientName,
    this.onApplySubstitution,
  });

  final String ingredientName;
  final ValueChanged<String>? onApplySubstitution;

  static Future<void> show(
    BuildContext context, {
    required String ingredientName,
    ValueChanged<String>? onApplySubstitution,
  }) {
    return AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.swapIngredientTitle(ingredientName),
      child: IngredientSubstitutionSheet(
        ingredientName: ingredientName,
        onApplySubstitution: onApplySubstitution,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final subsAsync = ref.watch(
      ingredientSubstitutionsProvider(ingredientName),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.substitutionsForIngredient(ingredientName),
          style: AppTypography.subheadline.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        subsAsync.when(
          data: (substitutions) {
            if (substitutions.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  t.noSubstitutionsFound,
                  style: AppTypography.subheadline,
                  textAlign: TextAlign.center,
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: substitutions.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final sub = substitutions[index];
                return Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: sub.isAvailableInPantry
                        ? theme.colorScheme.primaryContainer.withValues(
                            alpha: 0.5,
                          )
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(
                      color: sub.isAvailableInPantry
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sub.substitutedName,
                              style: AppTypography.subheadlineEmphasized,
                            ),
                          ),
                          if (sub.isAvailableInPantry)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.success),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.checkmark_seal_fill,
                                    color: AppColors.success,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    t.inYourPantry,
                                    style: AppTypography.caption2Emphasized.copyWith(
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (sub.estimatedSavingsPercent != null &&
                              sub.estimatedSavingsPercent! > 0) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.success.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.arrow_down_right_circle_fill,
                                    color: AppColors.success,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    t.estimatedSavings(sub.estimatedSavingsPercent!.round()),
                                    style: AppTypography.caption2Emphasized.copyWith(
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (sub.communityUpvotes > 0) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: theme.colorScheme.tertiary.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.hand_thumbsup_fill,
                                    color: theme.colorScheme.onTertiaryContainer,
                                    size: 11,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    t.communityVerified(sub.communityUpvotes),
                                    style: AppTypography.caption2Emphasized.copyWith(
                                      color: theme.colorScheme.onTertiaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        t.substitutionRatio(sub.ratio),
                        style: AppTypography.footnote.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        sub.culinaryNote,
                        style: AppTypography.footnote.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),

                      if (onApplySubstitution != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Align(
                          alignment: Alignment.centerRight,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              ref
                                  .read(ingredientSubstitutionServiceProvider)
                                  .recordSubstitutionAccepted(
                                    targetIngredient: ingredientName,
                                    substitutedName: sub.substitutedName,
                                  );
                              onApplySubstitution?.call(sub.substitutedName);
                              Navigator.pop(context);
                            },
                            child: Text(
                              t.useSubstitution(sub.substitutedName),
                              style: AppTypography.caption1Emphasized,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: AppleLoadingIndicator()),
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(
              t.failedToLoadSubstitutions,
              style: AppTypography.footnote.copyWith(color: theme.colorScheme.error),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
