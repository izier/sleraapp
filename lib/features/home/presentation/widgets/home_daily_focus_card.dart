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
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';

class HomeDailyFocusCard extends ConsumerWidget {
  const HomeDailyFocusCard({
    super.key,
    required this.onExploreRecipes,
  });

  final VoidCallback onExploreRecipes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final plansAsync = ref.watch(cookingPlansProvider);
    final pantryIndex = ref.watch(pantryMatchIndexProvider);
    final readyMatches = ref
        .watch(pantryMatchedRecipesProvider)
        .where((m) => m.missingCount == 0)
        .toList(growable: false);

    return plansAsync.maybeWhen(
      data: (plans) {
        final now = DateTime.now();
        final todayPlans = plans.where((p) {
          if (p.plannedFor == null) return false;
          final pf = p.plannedFor!;
          return pf.year == now.year &&
              pf.month == now.month &&
              pf.day == now.day;
        }).toList();

        if (todayPlans.isNotEmpty) {
          final planned = todayPlans.first;
          final missingCount =
              const RecipePantryMatcher().countMissingWithIndex(
                planned.recipe,
                pantryIndex,
              );
          return _buildPlannedHero(
            context: context,
            ref: ref,
            recipe: planned.recipe,
            missingCount: missingCount,
            theme: theme,
            t: t,
          );
        }

        if (readyMatches.isNotEmpty) {
          final readyRecipe = readyMatches.first.recipe;
          return _buildReadyHero(
            context: context,
            ref: ref,
            recipe: readyRecipe,
            theme: theme,
            t: t,
          );
        }

        return const SizedBox.shrink();
      },
      orElse: () {
        if (readyMatches.isNotEmpty) {
          final readyRecipe = readyMatches.first.recipe;
          return _buildReadyHero(
            context: context,
            ref: ref,
            recipe: readyRecipe,
            theme: theme,
            t: t,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildPlannedHero({
    required BuildContext context,
    required WidgetRef ref,
    required Recipe recipe,
    required int missingCount,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    final ext = AppThemeExtension.of(context);
    final imageUrl = recipe.mainImageUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null);

    return SleraCard.tonal(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SleraBadge(
                label: t.homeTodayPlanTitle,
                tone: SleraBadgeTone.primary,
                icon: AppIcons.calendar,
              ),
              const Spacer(),
              if (missingCount == 0)
                SleraBadge(
                  label: t.inStock,
                  tone: SleraBadgeTone.success,
                  icon: AppIcons.checkCircle,
                )
              else
                Text(
                  t.missingItemsCount(missingCount),
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: ext.warningText,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
            borderRadius: AppRadius.mediaRadius,
            child: Row(
              children: [
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: AppRadius.mediaRadius,
                    child: RecipeImage(
                      url: imageUrl,
                      width: AppSpacing.xxxl,
                      height: AppSpacing.xxxl,
                    ),
                  )
                else
                  Container(
                    width: AppSpacing.xxxl,
                    height: AppSpacing.xxxl,
                    decoration: BoxDecoration(
                      color: ext.tonalBg,
                      borderRadius: AppRadius.mediaRadius,
                    ),
                    child: AppIcon(
                      AppIcons.docText,
                      color: ext.primaryText,
                      size: AppIconSize.feature,
                    ),
                  ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${recipe.servings} ${t.servings} · ${recipe.steps.length} ${t.steps}',
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SleraButton.filled(
            label: t.homeStartCooking,
            icon: const AppIcon(
              AppIcons.cook,
              selected: true,
              size: AppIconSize.inline,
            ),
            width: double.infinity,
            onPressed: () {
              ref.read(cookingProvider.notifier).startCooking(recipe);
              context.push(RouteNames.cooking, extra: recipe);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReadyHero({
    required BuildContext context,
    required WidgetRef ref,
    required Recipe recipe,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    final ext = AppThemeExtension.of(context);
    final imageUrl = recipe.mainImageUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null);

    return SleraCard.elevated(
      borderColor: ext.successText.withValues(alpha: 0.28),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SleraBadge(
                label: t.homeReadyToCookHeroTitle,
                tone: SleraBadgeTone.success,
                icon: AppIcons.aiSparkles,
              ),
              const Spacer(),
              Text(
                t.allIngredientsInStock,
                style: AppTypography.caption2Emphasized.copyWith(
                  color: ext.successText,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            t.homeReadyToCookHeroSubtitle,
            style: AppTypography.caption1.copyWith(
              color: ext.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
            borderRadius: AppRadius.mediaRadius,
            child: Row(
              children: [
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: AppRadius.mediaRadius,
                    child: RecipeImage(
                      url: imageUrl,
                      width: AppSpacing.xxxl,
                      height: AppSpacing.xxxl,
                    ),
                  )
                else
                  Container(
                    width: AppSpacing.xxxl,
                    height: AppSpacing.xxxl,
                    decoration: BoxDecoration(
                      color: ext.successBg,
                      borderRadius: AppRadius.mediaRadius,
                    ),
                    child: AppIcon(
                      AppIcons.cook,
                      color: ext.successText,
                      size: AppIconSize.feature,
                    ),
                  ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${recipe.ingredients.length == 1 ? t.ingredientCountOne : t.ingredientCountOther(recipe.ingredients.length)} · ${recipe.servings == 1 ? t.servingCountOne : t.servingCountOther(recipe.servings)}',
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SleraButton.outlined(
                  label: t.seeMore,
                  onPressed: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 3,
                child: SleraButton.filled(
                  label: t.cookNow,
                  icon: const AppIcon(
                    AppIcons.cook,
                    selected: true,
                    size: AppIconSize.inline,
                  ),
                  onPressed: () {
                    ref.read(cookingProvider.notifier).startCooking(recipe);
                    context.push(RouteNames.cooking, extra: recipe);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
