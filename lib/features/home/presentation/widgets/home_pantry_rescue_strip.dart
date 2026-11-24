import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';

/// Dismissible Home rescue card surfacing expiring pantry ingredients or the
/// top high-match recipe with 1-tap Cook Now / Add Missing actions.
class HomePantryRescueStrip extends ConsumerStatefulWidget {
  const HomePantryRescueStrip({super.key});

  @override
  ConsumerState<HomePantryRescueStrip> createState() =>
      _HomePantryRescueStripState();
}

class _HomePantryRescueStripState extends ConsumerState<HomePantryRescueStrip> {
  var _dismissed = false;
  var _isAddingMissing = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    final user = ref.watch(authStateProvider).asData?.value;
    if (user == null) return const SizedBox.shrink();

    final pantryLines =
        ref.watch(pantryLinesProvider).asData?.value ?? const <PantryLine>[];
    final matches = ref.watch(pantryMatchedRecipesProvider);
    if (matches.isEmpty) return const SizedBox.shrink();

    final now = DateTime.now();
    final expiringLines = pantryLines.where((line) {
      final exp = line.expirationExpected;
      if (exp == null) return false;
      return exp.difference(now).inDays <= 3;
    }).toList();

    final selectedMatch = matches.firstWhere(
      (m) => m.isRescuingPerishables,
      orElse: () => matches.first,
    );
    final hasExpiring =
        selectedMatch.isRescuingPerishables || expiringLines.isNotEmpty;
    final expiringItem = selectedMatch.rescuedIngredients.isNotEmpty
        ? selectedMatch.rescuedIngredients.first
        : (expiringLines.isNotEmpty ? expiringLines.first : null);

    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final recipe = selectedMatch.recipe;
    final imageUrl = recipe.mainImageUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null);
    final missingCount = selectedMatch.missingCount;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: SleraCard.outlined(
        borderColor: (hasExpiring ? ext.warningText : ext.successText)
            .withValues(alpha: 0.35),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SleraBadge(
                  label: hasExpiring
                      ? t.homePantryRescueTitle
                      : t.homePantryRescueReadyTitle,
                  tone: hasExpiring
                      ? SleraBadgeTone.warning
                      : SleraBadgeTone.success,
                  icon: hasExpiring ? AppIcons.warning : AppIcons.checkCircle,
                  compact: true,
                ),
                if (expiringItem != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      t.homePantryRescueExpiringHint(expiringItem.displayName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption2.copyWith(
                        color: ext.warningText,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                SleraIconButton.ghost(
                  appIcon: AppIcons.close,
                  size: SleraIconButtonSize.small,
                  iconColor: ext.textTertiary,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => setState(() => _dismissed = true),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () =>
                        context.push(RouteNames.recipeDetailPath(recipe.id)),
                    borderRadius: AppRadius.mediaRadius,
                    child: Row(
                      children: [
                        if (imageUrl != null)
                          ClipRRect(
                            borderRadius: AppRadius.smRadius,
                            child: RecipeImage(
                              url: imageUrl,
                              width: AppSpacing.xxl,
                              height: AppSpacing.xxl,
                            ),
                          )
                        else
                          Container(
                            width: AppSpacing.xxl,
                            height: AppSpacing.xxl,
                            decoration: BoxDecoration(
                              color: ext.surfaceAltColor,
                              borderRadius: AppRadius.smRadius,
                            ),
                            child: AppIcon(
                              AppIcons.cook,
                              color: ext.primaryText,
                              size: AppIconSize.control,
                            ),
                          ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                recipe.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadlineEmphasized
                                    .copyWith(color: ext.textPrimary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${selectedMatch.matchPercentage.round()}% ${t.pantry}',
                                style: AppTypography.caption2.copyWith(
                                  color: ext.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SleraButton.tonal(
                  size: SleraButtonSize.small,
                  isLoading: _isAddingMissing,
                  label: missingCount == 0
                      ? t.homePantryRescueCookNow
                      : t.homePantryRescueAddMissing(missingCount),
                  onPressed: _isAddingMissing
                      ? null
                      : () async {
                          if (missingCount == 0) {
                            ref
                                .read(cookingProvider.notifier)
                                .startCooking(recipe);
                            context.push(RouteNames.cooking, extra: recipe);
                            return;
                          }
                          setState(() => _isAddingMissing = true);
                          try {
                            final added = await ref
                                .read(shoppingListControllerProvider)
                                .addMissingRecipeIngredients(
                                  recipe: recipe,
                                  pantryLines: pantryLines,
                                );
                            if (!context.mounted) return;
                            SleraToast.success(
                              context,
                              t.shoppingRecipeIngredientsAdded(added),
                            );
                          } finally {
                            if (mounted) {
                              setState(() => _isAddingMissing = false);
                            }
                          }
                        },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
