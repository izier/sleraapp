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
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../social/presentation/providers/video_post_provider.dart';

import 'recipe_card.dart';

// ───────── KITCHEN GLANCE WIDGET (PANTRY & SHOPPING) ─────────

class KitchenGlanceWidget extends ConsumerStatefulWidget {
  const KitchenGlanceWidget({super.key, this.sidePadding = AppSpacing.md});

  final double sidePadding;

  @override
  ConsumerState<KitchenGlanceWidget> createState() =>
      _KitchenGlanceWidgetState();
}

class _KitchenGlanceWidgetState extends ConsumerState<KitchenGlanceWidget> {
  int _activeTab = 0; // 0 for In Stock (Pantry), 1 for To Buy (Shopping)

  void _addPantryItem(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    final data = await UnifiedItemSheet.show(
      context,
      title: t.pantryAddSheetTitle,
      type: UnifiedItemType.pantry,
      useNavbarPadding: true,
    );

    if (data == null) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: data.name.toLowerCase(),
              amount: data.quantity,
              unit: data.unit,
              confidence: ConfidenceLevel.high,
            ),
          );
      messenger.showSnackBar(SnackBar(content: Text(t.pantryItemAdded)));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  void _addShoppingItem(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    final data = await UnifiedItemSheet.show(
      context,
      title: t.shoppingAddSheetTitle,
      type: UnifiedItemType.shopping,
      useNavbarPadding: true,
    );

    if (data == null) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: data.name,
            quantity: '${data.quantity} ${data.unit}',
            category: data.category ?? 'Other',
            storageType: data.storageType ?? 'Pantry',
          );
      messenger.showSnackBar(SnackBar(content: Text(t.shoppingItemAdded)));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final pantryAsync = ref.watch(pantryLinesProvider);
    final shoppingAsync = ref.watch(shoppingListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.kitchenGlance,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.go(RouteNames.kitchen);
                },
                child: Text(t.seeMore),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding),
          child: CupertinoSegmentedControl<int>(
            groupValue: _activeTab,
            selectedColor: theme.colorScheme.primary,
            borderColor: theme.colorScheme.primary,
            unselectedColor: theme.scaffoldBackgroundColor,
            onValueChanged: (val) {
              setState(() {
                _activeTab = val;
              });
            },
            children: {
              0: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  t.inStock,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: _activeTab == 0
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
              1: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  t.toBuy,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: _activeTab == 1
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 110,
          child: _activeTab == 0
              ? pantryAsync.when(
                  data: (lines) {
                    final sorted = List<PantryLine>.from(lines)
                      ..sort((a, b) {
                        if (a.expirationExpected == null) return 1;
                        if (b.expirationExpected == null) return -1;
                        return a.expirationExpected!.compareTo(
                          b.expirationExpected!,
                        );
                      });
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.sidePadding,
                      ),
                      itemCount: sorted.length + 1,
                      itemBuilder: (context, index) {
                        if (index == sorted.length) {
                          return _buildAddCard(
                            context,
                            onTap: () => _addPantryItem(context, ref),
                          );
                        }
                        final item = sorted[index];
                        final isLowConfidence = item.effectiveConfidence < 0.5;
                        final daysLeft = item.expirationExpected
                            ?.difference(DateTime.now())
                            .inDays;

                        return Container(
                          width: 140,
                          margin: const EdgeInsets.only(right: AppSpacing.sm),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: appTheme.cardColor,
                            borderRadius: AppRadius.cardRadius,
                            border: Border.all(
                              color: isLowConfidence
                                  ? AppColors.warning.withValues(alpha: 0.3)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                item.displayName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyEmphasized,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.quantityValue} ${item.quantityUnit}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption1.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  if (daysLeft != null)
                                    Text(
                                      daysLeft <= 0
                                          ? 'Expired'
                                          : '${daysLeft}d left',
                                      style: AppTypography.caption1.copyWith(
                                        color: daysLeft <= 2
                                            ? AppColors.error
                                            : AppColors.success,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: AppleLoadingIndicator()),
                  error: (e, _) => Center(child: Text(e.toString())),
                )
              : shoppingAsync.when(
                  data: (items) {
                    final activeItems = items
                        .where((i) => !i.isChecked)
                        .toList();
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.sidePadding,
                      ),
                      itemCount: activeItems.length + 1,
                      itemBuilder: (context, index) {
                        if (index == activeItems.length) {
                          return _buildAddCard(
                            context,
                            onTap: () => _addShoppingItem(context, ref),
                          );
                        }
                        final item = activeItems[index];

                        return Container(
                          width: 140,
                          margin: const EdgeInsets.only(right: AppSpacing.sm),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: appTheme.cardColor,
                            borderRadius: AppRadius.cardRadius,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyEmphasized,
                              ),
                              Text(
                                item.quantity,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption1.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: AppleLoadingIndicator()),
                  error: (e, _) => Center(child: Text(e.toString())),
                ),
        ),
      ],
    );
  }

  Widget _buildAddCard(BuildContext context, {required VoidCallback onTap}) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardRadius,
      child: Container(
        width: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: appTheme.cardColor.withValues(alpha: 0.5),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.plus,
              color: theme.colorScheme.primary,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              'Add',
              style: AppTypography.caption1Emphasized.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────── YOUR COOKING PLAN WIDGET ─────────

class CookingPlanWidget extends ConsumerWidget {
  const CookingPlanWidget({super.key, this.sidePadding = AppSpacing.md});

  final double sidePadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final plansAsync = ref.watch(cookingPlansProvider);
    final pantryLines = ref.watch(pantryLinesProvider).asData?.value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.yourCookingPlan,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.go(RouteNames.activity);
                },
                child: Text(t.seeMore),
              ),
            ],
          ),
        ),
        plansAsync.when(
          data: (plans) {
            final now = DateTime.now();
            final todayPlans = plans.where((p) {
              if (p.plannedFor == null) return false;
              final pf = p.plannedFor!;
              return pf.year == now.year &&
                  pf.month == now.month &&
                  pf.day == now.day;
            }).toList();

            final unscheduledPlans =
                plans.where((p) => p.plannedFor == null).toList();

            if (todayPlans.isEmpty && unscheduledPlans.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: sidePadding,
                  vertical: AppSpacing.sm,
                ),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: appTheme.cardColor,
                    borderRadius: AppRadius.cardRadius,
                  ),
                  child: Center(
                    child: Text(
                      t.noMealsPlannedToday,
                      style: AppTypography.subheadline.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (todayPlans.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sidePadding,
                    ),
                    child: Text(
                      t.todaySchedule,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...todayPlans.map(
                    (p) => Padding(
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      child: _buildPlannedRecipeRow(context, ref, p, pantryLines),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (unscheduledPlans.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sidePadding,
                    ),
                    child: Text(
                      t.unscheduledShelf,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    height: 140,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: sidePadding,
                      ),
                      itemCount: unscheduledPlans.length,
                      itemBuilder: (context, index) {
                        final p = unscheduledPlans[index];
                        final missingCount = const RecipePantryMatcher()
                            .countMissing(p.recipe, pantryLines);

                        return Container(
                          width: 200,
                          margin: const EdgeInsets.only(right: AppSpacing.sm),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: appTheme.cardColor,
                            borderRadius: AppRadius.cardRadius,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.recipe.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodyEmphasized,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    missingCount == 0
                                        ? 'Ready to cook (0 missing)'
                                        : 'Needs $missingCount ingredients',
                                    style: AppTypography.caption1.copyWith(
                                      color: missingCount == 0
                                          ? AppColors.success
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      p.type.toUpperCase(),
                                      style: AppTypography.caption1Emphasized
                                          .copyWith(
                                            color: theme.colorScheme.primary,
                                            fontSize: 9,
                                          ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      CupertinoIcons.play_circle_fill,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: () {
                                      context.push(
                                        RouteNames.cooking,
                                        extra: p.recipe,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(child: AppleLoadingIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
      ],
    );
  }

  Widget _buildPlannedRecipeRow(
    BuildContext context,
    WidgetRef ref,
    PlannedRecipe p,
    List<PantryLine> pantryLines,
  ) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final missingCount =
        const RecipePantryMatcher().countMissing(p.recipe, pantryLines);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.sm),
              ),
              image: p.recipe.mainImageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(p.recipe.mainImageUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: p.recipe.mainImageUrl == null
                ? const Icon(CupertinoIcons.doc_text, color: Colors.grey)
                : null,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.recipe.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyEmphasized,
                ),
                const SizedBox(height: 2),
                Text(
                  missingCount == 0
                      ? 'Ready to cook'
                      : 'Missing $missingCount items',
                  style: AppTypography.caption1.copyWith(
                    color: missingCount == 0
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              CupertinoIcons.play_circle_fill,
              color: AppColors.error,
              size: 32,
            ),
            onPressed: () {
              context.push(RouteNames.cooking, extra: p.recipe);
            },
          ),
        ],
      ),
    );
  }
}

// ───────── FOOD REELS CAROUSEL WIDGET ─────────

class FoodReelsCarouselWidget extends ConsumerWidget {
  const FoodReelsCarouselWidget({super.key, this.sidePadding = AppSpacing.md});

  final double sidePadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final reelsAsync = ref.watch(videoPostsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.foodReels,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.push(
                    RouteNames.videoFeed,
                    extra: {'initialIndex': 0},
                  );
                },
                child: Text(t.seeMore),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 180,
          child: reelsAsync.when(
            data: (reels) {
              if (reels.isEmpty) {
                return Center(
                  child: Text(
                    'No reels found',
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                );
              }
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.symmetric(horizontal: sidePadding),
                itemCount: reels.length,
                itemBuilder: (context, index) {
                  final reel = reels[index];
                  return GestureDetector(
                    onTap: () {
                      context.push(
                        RouteNames.videoFeed,
                        extra: {'initialIndex': index},
                      );
                    },
                    child: Container(
                      width: 110,
                      margin: const EdgeInsets.only(right: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: appTheme.cardColor,
                        borderRadius: AppRadius.cardRadius,
                        image: DecorationImage(
                          image: NetworkImage(reel.thumbnail),
                          fit: BoxFit.cover,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.cardRadius,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.8),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                          const Center(
                            child: Icon(
                              CupertinoIcons.play_fill,
                              color: Colors.white70,
                              size: 32,
                            ),
                          ),
                          Positioned(
                            left: AppSpacing.sm,
                            bottom: AppSpacing.sm,
                            right: AppSpacing.sm,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '@${reel.creatorName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption1Emphasized
                                      .copyWith(
                                        color: Colors.white,
                                        fontSize: 9,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  reel.caption,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption1.copyWith(
                                    color: Colors.white70,
                                    fontSize: 8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: AppleLoadingIndicator(size: 24)),
            error: (error, _) => Center(
              child: Text(
                'Error loading reels',
                style: AppTypography.caption2.copyWith(color: AppColors.error),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────── SHORT RECOMMENDED RECIPE LIST WIDGET ─────────

class ShortRecipeRecommendationWidget extends ConsumerWidget {
  const ShortRecipeRecommendationWidget({
    super.key,
    required this.recipes,
    required this.authorProfiles,
  });

  final List<Recipe> recipes;
  final Map<String, dynamic> authorProfiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final tier = user?.subscriptionTier ?? SubscriptionTier.free;

    final List<Widget> cards = [];
    for (int i = 0; i < recipes.length; i++) {
      cards.add(
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: RecipeCard(
            recipe: recipes[i],
            onTap: () {
              context.push(RouteNames.recipeDetailPath(recipes[i].id));
            },
          ),
        ),
      );

      // Intersperse sponsored recipe at index 1 for free tier users
      if (tier == SubscriptionTier.free && i == 0 && recipes.length > 1) {
        final sponsoredRecipe = Recipe(
          id: 'sponsored_recipe_home_1',
          title: 'Kecap Bango Chicken Wings',
          description:
              'Cita rasa manis gurih meresap dengan kedelai hitam pilihan.',
          authorId: 'bango_official',
          servings: 4,
          ingredients: const [],
          steps: const [],
          mainImageUrl:
              'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=400',
          sourceType: 'sponsored',
          originalLanguage: 'en',
          createdAt: DateTime.now(),
        );

        const sponsoredAuthor = UserProfile(
          id: 'bango_official',
          username: 'bango_official',
          displayName: 'Kecap Bango',
          avatarUrl:
              'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=100',
          subscriptionTier: SubscriptionTier.pro,
        );

        cards.add(
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: RecipeCard(
              recipe: sponsoredRecipe,
              authorProfile: sponsoredAuthor,
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Sponsored Recipe'),
                    content: const Text(
                      'This recipe is sponsored by our culinary partner, Kecap Bango.\n\nWant to cook ad-free and unlock premium features? Upgrade to Slera Plus or Pro today!',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () {
                          Navigator.pop(context);
                          context.push(RouteNames.billingPlansSettings);
                        },
                        child: const Text('Upgrade Now'),
                      ),
                    ],
                  ),
                );
              },
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.25,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: theme.colorScheme.primary,
                    width: 0.5,
                  ),
                ),
                child: Text(
                  'SPONSORED',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 8,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.recommendedRecipes,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.push(RouteNames.search);
                },
                child: Text(t.seeMore),
              ),
            ],
          ),
        ),
        ...cards,
      ],
    );
  }
}
