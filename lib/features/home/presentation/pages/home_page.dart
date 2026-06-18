import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/bumbu_breakpoints.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/public_recipe_discovery_helpers.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe_parser/presentation/providers/recipe_parser_provider.dart';
import '../../../recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../widgets/recipe_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../activity/presentation/providers/notification_provider.dart';
import '../../../meal_planning/domain/services/pantry_recipe_recommender.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../providers/home_filter_provider.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _scrollController = ScrollController();
  final List<Recipe> _recipes = [];
  final Map<String, UserProfile> _authorProfiles = {};

  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;
  var _isLoading = false;
  var _hasMore = true;
  var _usingRecipeFallback = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreNearBottom);
    _loadMore();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadMoreNearBottom() {
    if (_scrollController.position.extentAfter > 360) return;
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      var query = FirebaseFirestore.instance
          .collection('recipes')
          .where('visibility', isEqualTo: 'public')
          .orderBy('createdAt', descending: true)
          .limit(10);

      final lastDocument = _lastDocument;
      if (lastDocument != null && !_usingRecipeFallback) {
        query = query.startAfterDocument(lastDocument);
      }

      QuerySnapshot<Map<String, dynamic>> snapshot;
      var usedFallback = false;
      try {
        snapshot = await query.get();
      } on FirebaseException catch (error) {
        if (!_shouldFallbackRecipeQuery(error) || lastDocument != null) {
          rethrow;
        }
        snapshot = await FirebaseFirestore.instance
            .collection('recipes')
            .where('visibility', isEqualTo: 'public')
            .limit(30)
            .get();
        usedFallback = true;
      }
      final user = ref.read(authStateProvider).value;
      final parsedRecipes = snapshot.docs
          .map(
            (doc) => RecipeModel.fromMap(
              doc.id,
              doc.data(),
              currentUserId: user?.id,
            ),
          )
          .where((r) {
            final blockedUsers = ref.read(blockedUsersProvider).value ?? {};
            return !blockedUsers.contains(r.authorId);
          })
          .toList();
      parsedRecipes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final recipes = await RecipeSocialStateHydrator.hydrateAll(
        recipes: parsedRecipes,
        userId: user?.id,
      );
      final authorProfiles = await _fetchMissingAuthorProfilesSafely(recipes);

      if (!mounted) return;
      setState(() {
        _authorProfiles.addAll(authorProfiles);
        final mergedRecipes = appendUniqueRecipesById(
          current: _recipes,
          incoming: recipes,
        );
        _recipes
          ..clear()
          ..addAll(mergedRecipes);
        _lastDocument = snapshot.docs.isEmpty
            ? _lastDocument
            : snapshot.docs.last;
        _usingRecipeFallback = usedFallback;
        _hasMore = !usedFallback && snapshot.docs.length == 10;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshRecipes() async {
    if (_isLoading) return;

    setState(() {
      _recipes.clear();
      _authorProfiles.clear();
      _lastDocument = null;
      _hasMore = true;
      _usingRecipeFallback = false;
      _error = null;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final parserState = ref.watch(recipeParserControllerProvider);
    final filter = ref.watch(homeFilterProvider);
    final pantry = ref.watch(pantryLinesProvider).asData?.value ?? [];
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    const matcher = RecipePantryMatcher();
    const pantryRecommender = PantryRecipeRecommender();

    final filteredRecipes = _recipes.where((r) {
      // Hardware Filter: Hide recipes requiring missing major appliances
      final missingAppliances = r.steps.any((s) {
        final lower = s.instruction.toLowerCase();
        // Very basic heuristic for missing hardware
        if (!personalization.appliances.contains('Oven') &&
            lower.contains('oven')) {
          return true;
        }
        if (!personalization.appliances.contains('Air Fryer') &&
            lower.contains('air fryer')) {
          return true;
        }
        return false;
      });
      if (missingAppliances) return false;

      if (filter == HomeFilter.pantryOnly) {
        return matcher.countMissing(r, pantry) <= 2;
      }
      if (filter == HomeFilter.zeroSpend) {
        return matcher.isReadyToCook(r, pantry);
      }
      return true;
    }).toList();
    final pantryRecommendationResult = pantryRecommender.recommend(
      recipes: filteredRecipes,
      pantryLines: pantry,
      profile: PantryRecommendationProfile(
        allergies: personalization.allergies,
        foodProhibitions: personalization.foodProhibitions,
        dietaryPreferences: personalization.dietaryPreferences,
        currency: personalization.currency.isEmpty
            ? 'IDR'
            : personalization.currency,
      ),
      copy: PantryRecommendationCopy(
        pantryMatch: t.pantryRecommendationMatch,
        readyFromPantry: t.pantryRecommendationReady,
        confirmPantryMatches: t.pantryRecommendationConfirmMatches,
        hiddenForVegan: t.pantryRecommendationHiddenVegan,
        hiddenForVegetarian: t.pantryRecommendationHiddenVegetarian,
        andWord: t.listAnd,
        moreWord: t.listMore,
        confidenceWarning: t.pantryRecommendationConfidenceWarning,
        budgetWarning: t.pantryRecommendationBudgetWarning,
        usesSoon: t.pantryRecommendationUsesSoon,
        needsIngredients: t.pantryRecommendationNeedsIngredients,
        missingCost: t.pantryRecommendationMissingCost,
        matchesIngredients: t.pantryRecommendationMatchesIngredients,
        containsAllergy: t.pantryRecommendationContainsAllergy,
        conflictsWithFoodRule: t.pantryRecommendationConflictsFoodRule,
      ),
      limit: 3,
    );
    final pantryRecommendations = pantryRecommendationResult.suggestions;
    final sidePadding = BumbuBreakpoints.contentSidePaddingForWidth(
      MediaQuery.sizeOf(context).width,
      compactPadding: AppSpacing.screenPadding,
    );

    return Scaffold(
      body: RefreshIndicator.adaptive(
        onRefresh: _refreshRecipes,
        edgeOffset: MediaQuery.of(context).padding.top + 56,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverAppBar.large(
              backgroundColor: theme.scaffoldBackgroundColor,
              surfaceTintColor: theme.colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.home),
              actions: [
                parserState.when(
                  data: (job) => job != null && job.isBusy
                      ? IconButton(
                          tooltip: t.parsingInBackground,
                          onPressed: () => RecipeImportSheet.show(context),
                          icon: const AppleLoadingIndicator(
                            size: 20,
                            strokeWidth: 2,
                          ),
                        )
                      : IconButton(
                          tooltip: t.magicAiParser,
                          onPressed: () => RecipeImportSheet.show(context),
                          icon: const Icon(CupertinoIcons.sparkles),
                        ),
                  loading: () => const IconButton(
                    onPressed: null,
                    icon: AppleLoadingIndicator(size: 20, strokeWidth: 2),
                  ),
                  error: (_, _) => IconButton(
                    tooltip: t.magicAiParser,
                    onPressed: () => RecipeImportSheet.show(context),
                    icon: const Icon(CupertinoIcons.sparkles),
                  ),
                ),
                IconButton(
                  tooltip: t.notifications,
                  onPressed: () => context.pushNamed('notifications'),
                  icon: Consumer(
                    builder: (context, ref, _) {
                      final unreadCount = ref.watch(
                        unreadNotificationsCountProvider,
                      );
                      return Badge(
                        isLabelVisible: unreadCount > 0,
                        label: Text('$unreadCount'),
                        child: const Icon(CupertinoIcons.bell),
                      );
                    },
                  ),
                ),
                IconButton(
                  tooltip: t.searchTitle,
                  onPressed: () => context.push(RouteNames.search),
                  icon: const Icon(CupertinoIcons.search),
                ),
              ],
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.md,
                sidePadding,
                AppSpacing.sm,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.recipes,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _HomeFilterBar(),
                  ],
                ),
              ),
            ),
            if (pantryRecommendations.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  0,
                  sidePadding,
                  AppSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: _PantryRecommendationBand(
                    recommendations: pantryRecommendations,
                  ),
                ),
              ),
            if (_error != null && _recipes.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: AppEmptyState(
                        icon: CupertinoIcons.exclamationmark_triangle,
                        title: t.couldNotLoadRecipes,
                        message: t.couldNotLoadRecipes,
                        action: OutlinedButton(
                          onPressed: _loadMore,
                          child: Text(t.tryAgain),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else if (filteredRecipes.isEmpty && !_isLoading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: AppEmptyState(
                        icon: CupertinoIcons.search,
                        title: t.noRecipesFound,
                        message: t.tryAnotherSearchOrAddRecipe,
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  0,
                  sidePadding,
                  AppSpacing.md,
                ),
                sliver: _ResponsiveRecipeSliver(
                  recipes: filteredRecipes,
                  authorProfiles: _authorProfiles,
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                _recipes.isEmpty ? 0 : AppSpacing.sm,
                sidePadding,
                FloatingNavBar.totalHeight(context),
              ),
              sliver: SliverToBoxAdapter(
                child: _LoadMoreFooter(
                  isLoading: _isLoading,
                  hasMore: _hasMore,
                  error: _error,
                  onLoadMore: _loadMore,
                  t: t,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, UserProfile>> _fetchMissingAuthorProfiles(
    Iterable<Recipe> recipes,
  ) {
    final authorIds = recipes
        .where((recipe) => recipe.sourceAuthor == null)
        .map((recipe) => recipe.authorId)
        .where((id) => id.isNotEmpty && !_authorProfiles.containsKey(id))
        .toSet();
    return ref.read(socialServiceProvider).fetchUserProfilesByIds(authorIds);
  }

  Future<Map<String, UserProfile>> _fetchMissingAuthorProfilesSafely(
    Iterable<Recipe> recipes,
  ) async {
    try {
      return await _fetchMissingAuthorProfiles(recipes);
    } catch (_) {
      return const <String, UserProfile>{};
    }
  }

  bool _shouldFallbackRecipeQuery(FirebaseException error) {
    return error.code == 'failed-precondition' || error.code == 'unavailable';
  }
}

class _ResponsiveRecipeSliver extends StatelessWidget {
  const _ResponsiveRecipeSliver({
    required this.recipes,
    required this.authorProfiles,
  });

  final List<Recipe> recipes;
  final Map<String, UserProfile> authorProfiles;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = BumbuBreakpoints.gridColumnsForWidth(
          constraints.crossAxisExtent,
          minTileWidth: 360,
          maxColumns: 3,
        );

        if (columns <= 1) {
          return SliverList.separated(
            itemCount: recipes.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              return _RecipeFeedCard(
                recipe: recipes[index],
                authorProfile: authorProfiles[recipes[index].authorId],
              );
            },
          );
        }

        return SliverGrid.builder(
          itemCount: recipes.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent: 164,
          ),
          itemBuilder: (context, index) {
            return _RecipeFeedCard(
              recipe: recipes[index],
              authorProfile: authorProfiles[recipes[index].authorId],
            );
          },
        );
      },
    );
  }
}

class _RecipeFeedCard extends StatelessWidget {
  const _RecipeFeedCard({required this.recipe, required this.authorProfile});

  final Recipe recipe;
  final UserProfile? authorProfile;

  @override
  Widget build(BuildContext context) {
    return RecipeCard(
      recipe: recipe,
      authorProfile: authorProfile,
      onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
      trailing: _RecipeQuickMenu(recipe: recipe),
    );
  }
}

class _PantryRecommendationBand extends StatelessWidget {
  const _PantryRecommendationBand({required this.recommendations});

  final List<PantryRecipeRecommendation> recommendations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.24),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.secondary.withValues(alpha: 0.18),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  CupertinoIcons.clock,
                  size: 18,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Cook from pantry soon',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final recommendation in recommendations) ...[
                    _PantryRecommendationTile(recommendation: recommendation),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PantryRecommendationTile extends StatelessWidget {
  const _PantryRecommendationTile({required this.recommendation});

  final PantryRecipeRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recipe = recommendation.recipe;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
      child: Container(
        width: 248,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              recipe.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              recommendation.primaryExplanation,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _TinyInfoChip(
                  icon: CupertinoIcons.checkmark_seal,
                  label: recommendation.isReadyFromPantry
                      ? 'Ready'
                      : '${recommendation.missingIngredients.length} missing',
                ),
                if (recommendation.expiringIngredients.isNotEmpty)
                  const _TinyInfoChip(
                    icon: CupertinoIcons.timer,
                    label: 'Use soon',
                  ),
                if (recommendation.uncertainIngredients.isNotEmpty)
                  const _TinyInfoChip(
                    icon: CupertinoIcons.question_circle,
                    label: 'Check pantry',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TinyInfoChip extends StatelessWidget {
  const _TinyInfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 3),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeFilterBar extends ConsumerWidget {
  const _HomeFilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(homeFilterProvider);
    final t = AppLocalizations.of(context)!;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: Text(t.viewAll),
            selected: filter == HomeFilter.all,
            onSelected: (_) =>
                ref.read(homeFilterProvider.notifier).state = HomeFilter.all,
          ),
          const SizedBox(width: AppSpacing.sm),
          FilterChip(
            label: Text(t.pantryOnly),
            selected: filter == HomeFilter.pantryOnly,
            onSelected: (_) => ref.read(homeFilterProvider.notifier).state =
                HomeFilter.pantryOnly,
          ),
          const SizedBox(width: AppSpacing.sm),
          FilterChip(
            label: Text(t.zeroSpend),
            selected: filter == HomeFilter.zeroSpend,
            onSelected: (_) => ref.read(homeFilterProvider.notifier).state =
                HomeFilter.zeroSpend,
          ),
        ],
      ),
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({
    required this.isLoading,
    required this.hasMore,
    required this.error,
    required this.onLoadMore,
    required this.t,
  });
  final bool isLoading;
  final bool hasMore;
  final Object? error;
  final VoidCallback onLoadMore;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading) {
      return Center(child: AppleLoadingOverlay(message: t.loadingRecipes));
    }

    if (error != null) {
      return Center(
        child: OutlinedButton.icon(
          onPressed: onLoadMore,
          icon: const Icon(CupertinoIcons.arrow_clockwise),
          label: Text(t.loadTenMore),
        ),
      );
    }

    if (!hasMore) {
      return Center(
        child: Text(
          t.allCaughtUp,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.cardRadius,
          color: theme.colorScheme.surfaceContainerHighest,
        ),
        child: TextButton.icon(
          onPressed: onLoadMore,
          icon: const Icon(CupertinoIcons.arrow_up),
          label: Text(t.pullUpToLoadTenMore),
        ),
      ),
    );
  }
}

class _RecipeQuickMenu extends ConsumerWidget {
  const _RecipeQuickMenu({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis_vertical,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      onSelected: (value) {
        if (value == 'save') {
          social.toggleSave(recipe.id, recipe.isSavedByMe);
        } else {
          social.togglePlan(recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'save',
          child: Text(
            recipe.isSavedByMe ? t.removedFromSaved : t.saveToCollection,
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'cooking', child: Text(t.activeCooking)),
        PopupMenuItem(value: 'asap', child: Text(t.cookAsap)),
        PopupMenuItem(value: 'planned', child: Text(t.planned)),
      ],
    );
  }
}
