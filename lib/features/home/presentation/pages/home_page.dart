import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/ads/slera_native_ad_card.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/create_content_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../activity/presentation/providers/notification_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../plates/domain/entities/plate_post.dart';
import '../../../plates/presentation/providers/plate_providers.dart';
import '../../../plates/presentation/widgets/plate_feed_card.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/public_recipe_discovery_helpers.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../../recipe_parser/presentation/providers/recipe_parser_provider.dart';
import '../../../recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../domain/entities/home_feed_item.dart';
import '../../domain/services/home_feed_ranker.dart';
import '../../domain/services/user_feed_affinity_service.dart';
import '../providers/home_filter_provider.dart';
import '../widgets/home_daily_focus_card.dart';
import '../widgets/home_dashboard_widgets.dart'
    show nativeFeedAdInsertAfterRecipeIndices;
import '../widgets/home_kitchen_pulse_strip.dart';
import '../widgets/home_pantry_rescue_strip.dart';
import '../widgets/home_quick_action_bar.dart';
import '../widgets/recipe_card.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  static const int _initialPageLimit = 30;
  static const int _nextPageLimit = 20;

  final _scrollController = ScrollController();
  final List<Recipe> _recipes = [];
  final Map<String, UserProfile> _authorProfiles = {};

  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;
  var _isLoading = false;
  var _hasMore = true;
  var _usingRecipeFallback = false;
  var _recipesVersion = 0;
  var _nudgeDismissed = false;
  Object? _loadError;

  int? _cachedRecipesVersion;
  PantryMatchIndex? _cachedPantryIndex;
  List<PantryRecipeMatch>? _cachedPantryMatches;
  ({int readyCount, int matchCount, Map<String, int> missingByRecipeId})?
      _cachedPantryMetrics;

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
      _loadError = null;
    });

    try {
      final pageLimit = _lastDocument == null ? _initialPageLimit : _nextPageLimit;
      var query = FirebaseFirestore.instance
          .collection('recipes')
          .where('visibility', isEqualTo: 'public')
          .orderBy('createdAt', descending: true)
          .limit(pageLimit);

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
            .limit(40)
            .get();
        usedFallback = true;
      }

      final userId = ref.read(currentUserIdProvider);
      final blockedUsers =
          ref.read(blockedUsersProvider).value ?? const <String>{};
      final parsedRecipes = snapshot.docs
          .map(
            (doc) => RecipeModel.fromMap(
              doc.id,
              doc.data(),
              currentUserId: userId,
            ),
          )
          .where((r) => !blockedUsers.contains(r.authorId))
          .toList();
      parsedRecipes.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final results = await Future.wait<Object>([
        RecipeSocialStateHydrator.hydrateAll(
          recipes: parsedRecipes,
          userId: userId,
        ),
        _fetchMissingAuthorProfilesSafely(parsedRecipes),
      ]);
      final recipes = results[0] as List<Recipe>;
      final authorProfiles = results[1] as Map<String, UserProfile>;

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
        _recipesVersion++;
        _lastDocument = snapshot.docs.isEmpty
            ? _lastDocument
            : snapshot.docs.last;
        _usingRecipeFallback = usedFallback;
        _hasMore = !usedFallback && snapshot.docs.length == pageLimit;
      });
    } catch (error) {
      debugPrint('Error loading recipes: $error');
      if (mounted) {
        _loadError = error;
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshRecipes() async {
    if (_isLoading) return;

    ref.invalidate(publicPlatesProvider);
    ref.invalidate(followingPlatesProvider);
    ref.invalidate(followingRecipesProvider);

    setState(() {
      _recipes.clear();
      _authorProfiles.clear();
      _recipesVersion++;
      _lastDocument = null;
      _hasMore = true;
      _usingRecipeFallback = false;
      _loadError = null;
    });
    await _loadMore();
  }

  ({int readyCount, int matchCount, Map<String, int> missingByRecipeId})
      _computePantryMetrics({
    required PantryMatchIndex pantryIndex,
    required List<PantryRecipeMatch> pantryMatches,
  }) {
    final cached = _cachedPantryMetrics;
    if (cached != null &&
        _cachedRecipesVersion == _recipesVersion &&
        identical(_cachedPantryIndex, pantryIndex) &&
        identical(_cachedPantryMatches, pantryMatches)) {
      return cached;
    }

    const matcher = RecipePantryMatcher();
    final candidateById = <String, Recipe>{
      for (final r in _recipes) r.id: r,
      for (final match in pantryMatches) match.recipe.id: match.recipe,
    };

    var readyCount = 0;
    var matchCount = 0;
    final missingByRecipeId = <String, int>{};

    for (final r in candidateById.values) {
      if (r.ingredients.isEmpty) continue;
      final missing = matcher.countMissingWithIndex(r, pantryIndex);
      missingByRecipeId[r.id] = missing;
      if (missing == 0) {
        readyCount++;
        matchCount++;
      } else if (missing <= 2) {
        matchCount++;
      }
    }

    final computed = (
      readyCount: readyCount,
      matchCount: matchCount,
      missingByRecipeId: Map<String, int>.unmodifiable(missingByRecipeId),
    );
    _cachedRecipesVersion = _recipesVersion;
    _cachedPantryIndex = pantryIndex;
    _cachedPantryMatches = pantryMatches;
    _cachedPantryMetrics = computed;
    return computed;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final feedTab = ref.watch(homeFeedTabProvider);
    final filter = ref.watch(homeFilterProvider);
    final currentUserId = ref.watch(currentUserIdProvider);
    final publicPosts =
        ref.watch(publicPlatesProvider).asData?.value ?? const <PlatePost>[];
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final pantryIndex = ref.watch(pantryMatchIndexWithStaplesProvider);
    final pantryMatches = ref.watch(pantryMatchedRecipesProvider);
    final pantryLines =
        ref.watch(pantryLinesProvider).asData?.value ?? const <PantryLine>[];
    final followingIds =
        (ref.watch(followingUserIdsProvider).asData?.value ?? const <String>[])
            .toSet();
    final showAds = ref.watch(isFeatureEnabledProvider(AppFeature.ads));
    final affinity = ref.watch(userFeedAffinityServiceProvider).snapshot();

    final pantryMetrics = _computePantryMetrics(
      pantryIndex: pantryIndex,
      pantryMatches: pantryMatches,
    );

    final now = DateTime.now();
    final expiringLines = pantryLines
        .where(
          (line) =>
              line.expirationExpected != null &&
              line.expirationExpected!.difference(now).inDays <= 2,
        )
        .toList(growable: false);
    final expiringNames = expiringLines
        .map((e) => e.displayName.trim().toLowerCase())
        .where((n) => n.isNotEmpty)
        .toSet();

    // Merge _recipes and pantryMatches so Pantry filters also surface matched
    // recipes beyond the newest page window.
    final candidateRecipes = appendUniqueRecipesById(
      current: _recipes,
      incoming: pantryMatches.map((m) => m.recipe),
    );

    final rankedForYou = const HomeFeedRanker().rankForYou(
      recipes: candidateRecipes,
      posts: publicPosts,
      personalization: personalization,
      affinity: affinity,
      pantryIndex: pantryIndex,
      expiringIngredientNames: expiringNames,
      followingIds: followingIds,
      now: now,
    );

    final filteredItems = _applyFilter(
      items: rankedForYou,
      filter: filter,
      missingByRecipeId: pantryMetrics.missingByRecipeId,
    );

    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      MediaQuery.sizeOf(context).width,
      compactPadding: AppSpacing.screenPadding,
    );

    final rawName = ref
        .watch(authStateProvider.select((s) => s.asData?.value?.displayName))
        ?.trim();
    final name = (rawName != null && rawName.isNotEmpty)
        ? rawName.split(' ').first
        : t.homeGreetingChef;
    final String greetingTitle;
    if (now.hour < 12) {
      greetingTitle = t.homeGreetingMorning(name);
    } else if (now.hour < 18) {
      greetingTitle = t.homeGreetingAfternoon(name);
    } else {
      greetingTitle = t.homeGreetingEvening(name);
    }

    return Scaffold(
      body: RefreshIndicator.adaptive(
        onRefresh: _refreshRecipes,
        edgeOffset: MediaQuery.paddingOf(context).top + 56,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 112,
              backgroundColor: AppThemeExtension.of(context).bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              titleSpacing: sidePadding,
              title: Builder(
                builder: (context) {
                  final settings = context.dependOnInheritedWidgetOfExactType<
                      FlexibleSpaceBarSettings>();
                  final delta = settings == null
                      ? 0.0
                      : (settings.maxExtent - settings.minExtent);
                  final progress = (settings == null || delta <= 0)
                      ? 0.0
                      : ((settings.maxExtent - settings.currentExtent) / delta)
                            .clamp(0.0, 1.0);
                  final showCollapsedHome = progress >= 0.55;
                  return AnimatedOpacity(
                    duration: AppAnimations.fast,
                    opacity: showCollapsedHome ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: !showCollapsedHome,
                      child: Text(t.home),
                    ),
                  );
                },
              ),
              flexibleSpace: Builder(
                builder: (context) {
                  final settings = context.dependOnInheritedWidgetOfExactType<
                      FlexibleSpaceBarSettings>();
                  final delta = settings == null
                      ? 0.0
                      : (settings.maxExtent - settings.minExtent);
                  final progress = (settings == null || delta <= 0)
                      ? 0.0
                      : ((settings.maxExtent - settings.currentExtent) / delta)
                            .clamp(0.0, 1.0);
                  final expandedOpacity = (1.0 - (progress * 1.8)).clamp(
                    0.0,
                    1.0,
                  );
                  return FlexibleSpaceBar(
                    titlePadding: EdgeInsets.zero,
                    background: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePadding,
                          0,
                          sidePadding,
                          AppSpacing.sm,
                        ),
                        child: Opacity(
                          opacity: expandedOpacity,
                          child: Text(
                            greetingTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppThemeExtension.of(
                                    context,
                                  ).textPrimary,
                                ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              actions: [
                Consumer(
                  builder: (context, ref, _) {
                    final parserState = ref.watch(
                      recipeParserControllerProvider,
                    );
                    final isParsing = parserState.maybeWhen(
                      data: (job) => job != null && job.isBusy,
                      orElse: () => false,
                    );
                    if (isParsing) {
                      return Tooltip(
                        message: t.parsingInBackground,
                        child: InkResponse(
                          radius: 22,
                          onTap: () => RecipeImportSheet.show(context),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: AppleLoadingIndicator.small(),
                            ),
                          ),
                        ),
                      );
                    }
                    return SleraIconButton.tonal(
                      appIcon: AppIcons.add,
                      tooltip: t.create,
                      onPressed: () {
                        if (!requireSignedInUser(context, ref)) return;
                        showCreateContentSheet(context, ref);
                      },
                    );
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                Consumer(
                  builder: (context, ref, _) {
                    final unreadCount = ref.watch(
                      unreadNotificationsCountProvider,
                    );
                    return Badge(
                      isLabelVisible: unreadCount > 0,
                      label: Text('$unreadCount'),
                      offset: const Offset(-4, 4),
                      child: SleraIconButton.tonal(
                        appIcon: AppIcons.bell,
                        tooltip: t.notifications,
                        onPressed: () {
                          if (!requireSignedInUser(context, ref)) return;
                          context.pushNamed('notifications');
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                Consumer(
                  builder: (context, ref, _) {
                    final unreadChats = ref.watch(unreadChatsCountProvider);
                    return Badge(
                      isLabelVisible: unreadChats > 0,
                      label: Text('$unreadChats'),
                      offset: const Offset(-4, 4),
                      child: SleraIconButton.tonal(
                        appIcon: AppIcons.chat,
                        tooltip: t.chat,
                        onPressed: () {
                          if (!requireSignedInUser(context, ref)) return;
                          context.push(RouteNames.chat);
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
            SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: sidePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.xs),
                      HomeQuickActionBar(
                        onReadyToCookTap: () {
                          ref.read(homeFeedTabProvider.notifier).state =
                              HomeFeedTab.forYou;
                          ref.read(homeFilterProvider.notifier).state =
                              HomeFilter.zeroSpend;
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const HomeKitchenPulseStrip(),
                      const SizedBox(height: AppSpacing.md),
                      HomeDailyFocusCard(
                        onExploreRecipes: () {
                          ref.read(homeFeedTabProvider.notifier).state =
                              HomeFeedTab.forYou;
                          ref.read(homeFilterProvider.notifier).state =
                              HomeFilter.recipes;
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const HomePantryRescueStrip(),
                      const SizedBox(height: AppSpacing.md),
                      _HomeSavedLibraryShelf(isSignedIn: currentUserId != null),
                      const SizedBox(height: AppSpacing.md),
                      SleraSectionHeader(
                        title: t.homeSocialSectionTitle,
                        padding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SleraTabBar<HomeFeedTab>(
                        selectedValue: feedTab,
                        onChanged: (next) {
                          ref.read(homeFeedTabProvider.notifier).state = next;
                        },
                        items: [
                          SleraTabItem(
                            value: HomeFeedTab.forYou,
                            label: t.homeFeedForYou,
                            iconPair: AppIcons.aiSparkles,
                          ),
                          SleraTabItem(
                            value: HomeFeedTab.following,
                            label: t.homeFeedFollowing,
                            iconPair: AppIcons.people,
                          ),
                        ],
                      ),
                      if (feedTab == HomeFeedTab.forYou) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _buildFilterRow(
                          ref: ref,
                          currentFilter: filter,
                          readyCount: pantryMetrics.readyCount,
                          matchCount: pantryMetrics.matchCount,
                          t: t,
                        ),
                        if (currentUserId != null && !_nudgeDismissed)
                          _HomeContextNudge(
                            expiringLine: expiringLines.isNotEmpty
                                ? expiringLines.first
                                : null,
                            onDismiss: () =>
                                setState(() => _nudgeDismissed = true),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ),
            ),
            if (feedTab == HomeFeedTab.following)
              ..._buildFollowingSlivers(
                context: context,
                currentUserId: currentUserId,
                sidePadding: sidePadding,
                t: t,
              )
            else if (filteredItems.isNotEmpty)
              ..._buildMixedFeedSlivers(
                context: context,
                items: filteredItems,
                sidePadding: sidePadding,
                showAds: showAds,
              )
            else if (_isLoading)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: AppleLoadingIndicator(),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  child: _buildEmptyState(
                    context: context,
                    ref: ref,
                    currentFilter: filter,
                    t: t,
                  ),
                ),
              ),
            if (feedTab == HomeFeedTab.forYou &&
                _isLoading &&
                filteredItems.isNotEmpty)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: AppleLoadingIndicator.medium(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<HomeFeedItem> _applyFilter({
    required List<HomeFeedItem> items,
    required HomeFilter filter,
    required Map<String, int> missingByRecipeId,
  }) {
    switch (filter) {
      case HomeFilter.all:
        return items;
      case HomeFilter.recipes:
        return items.whereType<HomeFeedRecipe>().toList(growable: false);
      case HomeFilter.posts:
        return items.whereType<HomeFeedPost>().toList(growable: false);
      case HomeFilter.zeroSpend:
        return items
            .whereType<HomeFeedRecipe>()
            .where((item) => missingByRecipeId[item.recipe.id] == 0)
            .toList(growable: false);
      case HomeFilter.pantryOnly:
        return items
            .whereType<HomeFeedRecipe>()
            .where((item) {
              final missing = missingByRecipeId[item.recipe.id];
              return missing != null && missing <= 2;
            })
            .toList(growable: false);
    }
  }

  List<Widget> _buildMixedFeedSlivers({
    required BuildContext context,
    required List<HomeFeedItem> items,
    required double sidePadding,
    required bool showAds,
  }) {
    final adAfterIndices = showAds
        ? nativeFeedAdInsertAfterRecipeIndices(items.length)
        : const <int>[];
    final adPositions = {
      for (int k = 0; k < adAfterIndices.length; k++) adAfterIndices[k] + k + 1,
    };
    final totalCount = items.length + adPositions.length;

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          sidePadding,
          0,
          sidePadding,
          FloatingNavBar.totalHeight(context),
        ),
        sliver: SliverList.separated(
          itemCount: totalCount,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            if (adPositions.contains(index)) {
              return const AdaptiveContentWidth(
                child: SleraNativeAdCard(margin: EdgeInsets.zero),
              );
            }
            final adsBefore = adPositions.where((pos) => pos < index).length;
            final item = items[index - adsBefore];
            return AdaptiveContentWidth(
              child: switch (item) {
                HomeFeedRecipe(:final recipe) => RecipeCard(
                  key: ValueKey(item.itemKey),
                  recipe: recipe,
                  expanded: true,
                  authorProfile: _authorProfiles[recipe.authorId],
                ),
                HomeFeedPost(:final post) => PlateFeedCard(
                  key: ValueKey(item.itemKey),
                  plate: post,
                ),
              },
            );
          },
        ),
      ),
    ];
  }

  Widget _buildFilterRow({
    required WidgetRef ref,
    required HomeFilter currentFilter,
    required int readyCount,
    required int matchCount,
    required AppLocalizations t,
  }) {
    void select(HomeFilter next) {
      ref.read(homeFilterProvider.notifier).state =
          currentFilter == next ? HomeFilter.all : next;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          SleraFilterChip(
            label: t.homeFilterAll,
            selected: currentFilter == HomeFilter.all,
            onSelected: () {
              ref.read(homeFilterProvider.notifier).state = HomeFilter.all;
            },
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraFilterChip(
            label: t.homeFilterRecipes,
            selected: currentFilter == HomeFilter.recipes,
            onSelected: () => select(HomeFilter.recipes),
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraFilterChip(
            label: t.homeFilterPosts,
            selected: currentFilter == HomeFilter.posts,
            onSelected: () => select(HomeFilter.posts),
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraFilterChip(
            label: t.homeFilterReadyToCook(readyCount),
            selected: currentFilter == HomeFilter.zeroSpend,
            onSelected: () => select(HomeFilter.zeroSpend),
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraFilterChip(
            label: t.homeFilterPantryMatch(matchCount),
            selected: currentFilter == HomeFilter.pantryOnly,
            onSelected: () => select(HomeFilter.pantryOnly),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required BuildContext context,
    required WidgetRef ref,
    required HomeFilter currentFilter,
    required AppLocalizations t,
  }) {
    if (_recipes.isEmpty && _loadError != null) {
      return AppEmptyState.error(
        title: t.errorSomethingWentWrong,
        message: t.errorNetwork,
        compact: true,
        action: SleraButton.tonal(
          label: t.retry,
          size: SleraButtonSize.small,
          onPressed: _refreshRecipes,
        ),
      );
    }
    return AppEmptyState.empty(
      iconPair: AppIcons.search,
      title: currentFilter == HomeFilter.posts
          ? t.plateEmptySelfTitle
          : t.noRecipesFound,
      compact: true,
      action: currentFilter != HomeFilter.all
          ? SleraButton.tonal(
              label: t.filterReset,
              size: SleraButtonSize.small,
              onPressed: () {
                ref.read(homeFilterProvider.notifier).state = HomeFilter.all;
              },
            )
          : null,
    );
  }

  List<Widget> _buildFollowingSlivers({
    required BuildContext context,
    required String? currentUserId,
    required double sidePadding,
    required AppLocalizations t,
  }) {
    if (currentUserId == null) {
      return [
        SliverToBoxAdapter(
          child: AdaptiveContentWidth(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.lg,
                sidePadding,
                FloatingNavBar.totalHeight(context),
              ),
              child: AppEmptyState.empty(
                iconPair: AppIcons.people,
                title: t.homeFeedFollowing,
                message: t.homeFollowingGuestSubtitle,
                action: SleraButton.filled(
                  label: t.guestSignInAction,
                  onPressed: () => context.push(RouteNames.auth),
                ),
              ),
            ),
          ),
        ),
      ];
    }

    final postsAsync = ref.watch(followingPlatesProvider);
    final recipesAsync = ref.watch(followingRecipesProvider);
    final isFeedLoading =
        (postsAsync.isLoading && !postsAsync.hasValue) ||
        (recipesAsync.isLoading && !recipesAsync.hasValue);

    if (isFeedLoading) {
      return const [
        SliverToBoxAdapter(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: AppleLoadingIndicator(),
            ),
          ),
        ),
      ];
    }

    final followingPosts = postsAsync.asData?.value ?? const <PlatePost>[];
    final followingRecipes = recipesAsync.asData?.value ?? const <Recipe>[];

    final entries = const HomeFeedRanker().buildFollowing(
      recipes: followingRecipes,
      posts: followingPosts,
    );

    if (entries.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: AdaptiveContentWidth(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.lg,
                sidePadding,
                FloatingNavBar.totalHeight(context),
              ),
              child: AppEmptyState.empty(
                iconPair: AppIcons.people,
                title: t.homeFollowingEmptyTitle,
                message: t.homeFollowingEmptySubtitle,
                action: SleraButton.tonal(
                  label: t.homeFollowingDiscoverAction,
                  onPressed: () {
                    ref.read(homeFeedTabProvider.notifier).state =
                        HomeFeedTab.forYou;
                  },
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          sidePadding,
          AppSpacing.xs,
          sidePadding,
          FloatingNavBar.totalHeight(context),
        ),
        sliver: SliverList.separated(
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final item = entries[index];
            return AdaptiveContentWidth(
              child: switch (item) {
                HomeFeedRecipe(:final recipe) => RecipeCard(
                  key: ValueKey(item.itemKey),
                  recipe: recipe,
                  expanded: true,
                  authorProfile: _authorProfiles[recipe.authorId],
                ),
                HomeFeedPost(:final post) => PlateFeedCard(
                  key: ValueKey(item.itemKey),
                  plate: post,
                ),
              },
            );
          },
        ),
      ),
    ];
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

class _HomeContextNudge extends ConsumerWidget {
  const _HomeContextNudge({
    required this.expiringLine,
    required this.onDismiss,
  });

  final PantryLine? expiringLine;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final plans = ref.watch(cookingPlansProvider).asData?.value ?? const [];
    final now = DateTime.now();
    final todayPlan = plans.where((p) {
      final pf = p.plannedFor;
      return pf != null &&
          pf.year == now.year &&
          pf.month == now.month &&
          pf.day == now.day;
    }).firstOrNull;

    final String? label;
    final AppIconPair icon;
    final Color accent;
    final VoidCallback? onTap;

    if (todayPlan != null) {
      label = t.homeNudgeTodayPlan(todayPlan.recipe.title);
      icon = AppIcons.calendar;
      accent = ext.primaryText;
      onTap = () =>
          context.push(RouteNames.recipeDetailPath(todayPlan.recipe.id));
    } else if (expiringLine != null) {
      label = t.homeNudgeExpiring(expiringLine!.displayName);
      icon = AppIcons.warning;
      accent = ext.warningText;
      onTap = () => context.go('${RouteNames.kitchen}?tab=pantry');
    } else {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Material(
        color: ext.surfaceAltColor,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillRadius,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: ext.borderHairline),
            ),
            child: Row(
              children: [
                AppIcon(
                  icon,
                  size: AppIconSize.inline,
                  color: accent,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
                SleraIconButton.ghost(
                  appIcon: AppIcons.close,
                  size: SleraIconButtonSize.small,
                  iconColor: ext.textTertiary,
                  onPressed: onDismiss,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeSavedLibraryShelf extends ConsumerWidget {
  const _HomeSavedLibraryShelf({required this.isSignedIn});

  final bool isSignedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final libraryAsync = ref.watch(homeSavedAndImportedRecipesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SleraSectionHeader(
          title: t.homeSavedLibraryTitle,
          subtitle: t.homeSavedLibrarySubtitle,
          padding: EdgeInsets.zero,
          actionLabel: isSignedIn ? t.saved : null,
          onAction: isSignedIn ? () => context.push(RouteNames.saved) : null,
        ),
        const SizedBox(height: AppSpacing.xs),
        libraryAsync.when(
          loading: () => const SizedBox(
            height: 92,
            child: Center(child: AppleLoadingIndicator.small()),
          ),
          error: (_, _) => const SizedBox.shrink(),
          data: (recipes) {
            if (!isSignedIn || recipes.isEmpty) {
              return SleraCard.outlined(
                onTap: () {
                  if (!requireSignedInUser(context, ref)) return;
                  RecipeImportSheet.show(context);
                },
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    AppIcon(
                      AppIcons.bookmark,
                      size: AppIconSize.control,
                      color: ext.primaryText,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        t.homeSavedLibraryEmpty,
                        style: AppTypography.footnote.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    SleraBadge(
                      label: t.homeQuickActionAiRecipe,
                      tone: SleraBadgeTone.ai,
                      compact: true,
                    ),
                  ],
                ),
              );
            }

            final visible = recipes.take(10).toList(growable: false);
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    _HomeLibraryCard(recipe: visible[i]),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _HomeLibraryCard extends StatelessWidget {
  const _HomeLibraryCard({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final thumbUrl =
        recipe.mainImageUrl ??
        recipe.thumbnailUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null);
    final isImported = recipe.sourceType == 'imported';
    final isPrivate = recipe.visibility == 'private';

    return SizedBox(
      width: 248,
      child: SleraCard.outlined(
        padding: const EdgeInsets.all(AppSpacing.sm),
        onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
        child: Row(
          children: [
            RecipeImage(
              url: thumbUrl,
              width: 60,
              height: 60,
              borderRadius: AppRadius.smRadius,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      SleraBadge(
                        label: isPrivate ? t.visibilityPrivate : t.saved,
                        tone: isImported
                            ? SleraBadgeTone.ai
                            : SleraBadgeTone.neutral,
                        compact: true,
                      ),
                      Text(
                        t.ingredientCountLabel(recipe.ingredients.length),
                        style: AppTypography.caption2.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
