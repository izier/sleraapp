import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);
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
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        subsAsync.when(
          data: (substitutions) {
            if (substitutions.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: AppEmptyState.empty(
                  iconPair: AppIcons.refresh,
                  title: t.noSubstitutionsFound,
                  compact: true,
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
                final hasBadges =
                    sub.isAvailableInPantry ||
                    (sub.estimatedSavingsPercent != null &&
                        sub.estimatedSavingsPercent! > 0) ||
                    sub.communityUpvotes > 0;
                final cardBody = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.substitutedName,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    if (hasBadges) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (sub.isAvailableInPantry)
                            SleraBadge(
                              label: t.inYourPantry,
                              tone: SleraBadgeTone.success,
                              icon: AppIcons.verifiedSeal,
                              showBorder: true,
                              compact: true,
                            ),
                          if (sub.estimatedSavingsPercent != null &&
                              sub.estimatedSavingsPercent! > 0)
                            SleraBadge(
                              label: t.estimatedSavings(
                                sub.estimatedSavingsPercent!.round(),
                              ),
                              tone: SleraBadgeTone.success,
                              icon: AppIcons.arrowDown,
                              showBorder: true,
                              compact: true,
                            ),
                          if (sub.communityUpvotes > 0)
                            SleraBadge(
                              label: t.communityVerified(sub.communityUpvotes),
                              tone: SleraBadgeTone.primary,
                              icon: AppIcons.thumbsUp,
                              showBorder: true,
                              compact: true,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      t.substitutionRatio(sub.ratio),
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      sub.culinaryNote,
                      style: AppTypography.footnote.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                    if (onApplySubstitution != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: SleraButton.ghost(
                          size: SleraButtonSize.small,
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
                          label: t.useSubstitution(sub.substitutedName),
                        ),
                      ),
                    ],
                  ],
                );

                return sub.isAvailableInPantry
                    ? SleraCard.tonal(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        borderRadius: AppRadius.lg,
                        child: cardBody,
                      )
                    : SleraCard.outlined(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        borderRadius: AppRadius.lg,
                        child: cardBody,
                      );
              },
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: AppleLoadingIndicator()),
          ),
          error: (err, _) => AppEmptyState.error(
            title: t.failedToLoadSubstitutions,
            message: err.toString(),
          ),
        ),
      ],
    );
  }
}
