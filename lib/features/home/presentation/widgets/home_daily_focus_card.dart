import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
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
    final pantryLines = ref.watch(pantryLinesProvider).asData?.value ?? [];
    final readyMatches = ref.watch(pantryMatchedRecipesProvider);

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
          final missingCount = const RecipePantryMatcher().countMissing(
            planned.recipe,
            pantryLines,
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
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final imageUrl = recipe.mainImageUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null);

    return Container(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.calendar_today,
                      size: 13,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      t.homeTodayPlanTitle,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (missingCount == 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        size: 12,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        t.inStock,
                        style: AppTypography.caption2.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  t.missingItemsCount(missingCount),
                  style: AppTypography.caption2.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Row(
              children: [
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: RecipeImage(
                      url: imageUrl,
                      width: 64,
                      height: 64,
                    ),
                  )
                else
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      CupertinoIcons.doc_text,
                      color: theme.colorScheme.primary,
                      size: 28,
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
                        style: AppTypography.bodyEmphasized.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${recipe.servings} ${t.servings} · ${recipe.steps.length} ${t.steps}',
                        style: AppTypography.caption1.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                ref.read(cookingProvider.notifier).startCooking(recipe);
                context.push(RouteNames.cooking, extra: recipe);
              },
              icon: const Icon(CupertinoIcons.flame_fill, size: 18),
              label: Text(
                t.homeStartCooking,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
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
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final imageUrl = recipe.mainImageUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null);

    return Container(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      CupertinoIcons.sparkles,
                      size: 13,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      t.homeReadyToCookHeroTitle,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                t.allIngredientsInStock,
                style: AppTypography.caption2.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            t.homeReadyToCookHeroSubtitle,
            style: AppTypography.caption1.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Row(
              children: [
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: RecipeImage(
                      url: imageUrl,
                      width: 60,
                      height: 60,
                    ),
                  )
                else
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      CupertinoIcons.flame,
                      color: AppColors.success,
                      size: 26,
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
                        style: AppTypography.bodyEmphasized.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${recipe.ingredients.length} ${t.ingredients} · ${recipe.servings} ${t.servings}',
                        style: AppTypography.caption1.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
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
                child: OutlinedButton(
                  onPressed: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: Text(t.seeMore),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () {
                    ref.read(cookingProvider.notifier).startCooking(recipe);
                    context.push(RouteNames.cooking, extra: recipe);
                  },
                  icon: const Icon(CupertinoIcons.flame_fill, size: 16),
                  label: Text(
                    t.cookNow,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
