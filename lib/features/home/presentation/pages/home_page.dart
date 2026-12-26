import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../../shared/widgets/ads/slera_native_ad_card.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/ds/slera_ds.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/create_content_sheet.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../activity/presentation/providers/notification_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../plates/domain/entities/plate_post.dart';
import '../../../plates/presentation/providers/plate_providers.dart';
import '../../../plates/presentation/widgets/plate_feed_card.dart';
import '../../../plates/presentation/widgets/share_plate_sheet.dart';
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
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../domain/entities/home_feed_item.dart';
import '../../domain/services/home_feed_ranker.dart';
import '../../domain/services/user_feed_affinity_service.dart';
import '../providers/home_filter_provider.dart';
import '../widgets/home_dashboard_widgets.dart'
    show nativeFeedAdInsertAfterRecipeIndices;
import '../widgets/recipe_card.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  static const int _initialPageLimit = 30;
  static const int _nextPageLimit = 20;
  static const ScrollPhysics _feedScrollPhysics = kIsWeb
      ? ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
      : BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  static const ScrollPhysics _paneScrollPhysics = kIsWeb
      ? ClampingScrollPhysics()
      : BouncingScrollPhysics();

  late final TabController _feedTabController;
  final List<Recipe> _recipes = [];
  final Map<String, UserProfile> _authorProfiles = {};

  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;
  var _isLoading = false;
  var _hasMore = true;
  var _usingRecipeFallback = false;
  var _recipesVersion = 0;
  Object? _loadError;

  int? _cachedRecipesVersion;
  PantryMatchIndex? _cachedPantryIndex;
  List<PantryRecipeMatch>? _cachedPantryMatches;
  ({int readyCount, int matchCount, Map<String, int> missingByRecipeId})?
      _cachedPantryMetrics;

  int? _cachedFeedRecipesVersion;
  List<PlatePost>? _cachedFeedPosts;
  UserPersonalization? _cachedFeedPersonalization;
  PantryMatchIndex? _cachedFeedPantryIndex;
  List<PantryRecipeMatch>? _cachedFeedPantryMatches;
  List<PantryLine>? _cachedFeedPantryLines;
  List<String>? _cachedFeedFollowingIds;
  Map<String, int>? _cachedFeedMissingByRecipeId;
  HomeFilter? _cachedFeedFilter;
  int? _cachedFeedMinuteBucket;
  double? _cachedFeedAffinityRecipe;
  double? _cachedFeedAffinityPost;
  int? _cachedFeedAffinityAuthorCount;
  int? _cachedFeedAffinityTagCount;
  List<HomeFeedItem>? _cachedFilteredItems;

  @override
  void initState() {
    super.initState();
    final initialTab = ref.read(homeFeedTabProvider);
    _feedTabController = TabController(
      length: 2,
      initialIndex: initialTab == HomeFeedTab.following ? 1 : 0,
      vsync: this,
    );
    _feedTabController.addListener(_onFeedTabControllerChanged);
    _loadMore();
  }

  @override
  void dispose() {
    _feedTabController.removeListener(_onFeedTabControllerChanged);
    _feedTabController.dispose();
    super.dispose();
  }

  void _onFeedTabControllerChanged() {
    if (_feedTabController.indexIsChanging) return;
    final desired = _feedTabController.index == 1
        ? HomeFeedTab.following
        : HomeFeedTab.forYou;
    if (ref.read(homeFeedTabProvider) != desired) {
      ref.read(homeFeedTabProvider.notifier).state = desired;
    }
  }

  bool _onFeedScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification &&
        notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter <= 360) {
      _loadMore();
    }
    return false;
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
        if (!mounted) return;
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

      if (!mounted) return;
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

  List<HomeFeedItem> _computeFilteredFeed({
    required List<PlatePost> publicPosts,
    required UserPersonalization personalization,
    required PantryMatchIndex pantryIndex,
    required List<PantryRecipeMatch> pantryMatches,
    required List<PantryLine> pantryLines,
    required List<String> rawFollowingIds,
    required Map<String, int> missingByRecipeId,
    required HomeFilter filter,
    required UserFeedAffinitySnapshot affinity,
  }) {
    final now = DateTime.now();
    final nowMinuteBucket = now.millisecondsSinceEpoch ~/ 60000;
    final cached = _cachedFilteredItems;
    if (cached != null &&
        _cachedFeedRecipesVersion == _recipesVersion &&
        identical(_cachedFeedPosts, publicPosts) &&
        identical(_cachedFeedPersonalization, personalization) &&
        identical(_cachedFeedPantryIndex, pantryIndex) &&
        identical(_cachedFeedPantryMatches, pantryMatches) &&
        identical(_cachedFeedPantryLines, pantryLines) &&
        identical(_cachedFeedFollowingIds, rawFollowingIds) &&
        identical(_cachedFeedMissingByRecipeId, missingByRecipeId) &&
        _cachedFeedFilter == filter &&
        _cachedFeedMinuteBucket == nowMinuteBucket &&
        _cachedFeedAffinityRecipe == affinity.recipeInteractions &&
        _cachedFeedAffinityPost == affinity.postInteractions &&
        _cachedFeedAffinityAuthorCount == affinity.authorScores.length &&
        _cachedFeedAffinityTagCount == affinity.tagScores.length) {
      return cached;
    }

    final expiringNames = <String>{
      for (final line in pantryLines)
        if (line.expirationExpected != null &&
            line.expirationExpected!.difference(now).inDays <= 2 &&
            line.displayName.trim().isNotEmpty)
          line.displayName.trim().toLowerCase(),
    };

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
      followingIds: rawFollowingIds.toSet(),
      now: now,
    );

    final filteredItems = List<HomeFeedItem>.unmodifiable(
      _applyFilter(
        items: rankedForYou,
        filter: filter,
        missingByRecipeId: missingByRecipeId,
      ),
    );

    _cachedFeedRecipesVersion = _recipesVersion;
    _cachedFeedPosts = publicPosts;
    _cachedFeedPersonalization = personalization;
    _cachedFeedPantryIndex = pantryIndex;
    _cachedFeedPantryMatches = pantryMatches;
    _cachedFeedPantryLines = pantryLines;
    _cachedFeedFollowingIds = rawFollowingIds;
    _cachedFeedMissingByRecipeId = missingByRecipeId;
    _cachedFeedFilter = filter;
    _cachedFeedMinuteBucket = nowMinuteBucket;
    _cachedFeedAffinityRecipe = affinity.recipeInteractions;
    _cachedFeedAffinityPost = affinity.postInteractions;
    _cachedFeedAffinityAuthorCount = affinity.authorScores.length;
    _cachedFeedAffinityTagCount = affinity.tagScores.length;
    _cachedFilteredItems = filteredItems;
    return filteredItems;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    ref.listen<HomeFeedTab>(homeFeedTabProvider, (_, next) {
      final target = next == HomeFeedTab.following ? 1 : 0;
      if (_feedTabController.index != target) {
        _feedTabController.animateTo(target);
      }
    });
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
    final rawFollowingIds =
        ref.watch(followingUserIdsProvider).asData?.value ?? const <String>[];
    final showAds = ref.watch(isFeatureEnabledProvider(AppFeature.ads));
    final affinity = ref.watch(userFeedAffinityServiceProvider).snapshot();

    final pantryMetrics = _computePantryMetrics(
      pantryIndex: pantryIndex,
      pantryMatches: pantryMatches,
    );

    final filteredItems = _computeFilteredFeed(
      publicPosts: publicPosts,
      personalization: personalization,
      pantryIndex: pantryIndex,
      pantryMatches: pantryMatches,
      pantryLines: pantryLines,
      rawFollowingIds: rawFollowingIds,
      missingByRecipeId: pantryMetrics.missingByRecipeId,
      filter: filter,
      affinity: affinity,
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenClass = SleraBreakpoints.classifyWidth(screenWidth);
    final isMini = screenClass.isMini;
    final isDesktop = SleraBreakpoints.isDesktop(screenWidth);
    final isWideDesktop = screenWidth >= 1024.0;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      screenWidth,
      compactPadding: AppSpacing.screenPadding,
    );

    if (isDesktop) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: isWideDesktop
              ? _buildWideDesktopBody(
                  context: context,
                  t: t,
                  feedTab: feedTab,
                  filter: filter,
                  currentUserId: currentUserId,
                  filteredItems: filteredItems,
                  pantryMetrics: pantryMetrics,
                  showAds: showAds,
                  sidePadding: sidePadding,
                )
              : _buildDesktopFeedScrollView(
                  context: context,
                  t: t,
                  feedTab: feedTab,
                  filter: filter,
                  currentUserId: currentUserId,
                  filteredItems: filteredItems,
                  pantryMetrics: pantryMetrics,
                  showAds: showAds,
                  sidePadding: sidePadding,
                  constrainSlivers: true,
                ),
        ),
      );
    }

    const useTwoCol = false;
    const feedMaxWidth = 640.0;

    return Scaffold(
      body: SleraFloatingAppBarShell(
        appBar: SleraFloatingPillBar(
          titleWidget: SleraBrandMark(
            size: SleraBrandSize.sm,
            showWordmark: !isMini,
          ),
          sidePadding: isMini ? AppSpacing.sm : sidePadding,
          actionGap: isMini ? AppSpacing.xs : AppSpacing.sm,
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
                      context.push(RouteNames.chat);
                    },
                  ),
                );
              },
            ),
          ],
        ),
        builder: (context, topClearanceSliver) => NestedScrollView(
          floatHeaderSlivers: false,
          physics: _feedScrollPhysics,
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            topClearanceSliver,
          SliverToBoxAdapter(
            child: AdaptiveContentWidth(
              maxWidth: feedMaxWidth,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  AppSpacing.xs,
                  sidePadding,
                  AppSpacing.xxs,
                ),
                child: SleraUniversalCaptureBar(
                  placeholder: t.pasteLinkOrText,
                  submitLabel: t.recipeParser,
                  onTapReadOnly: () {
                    if (!requireSignedInUser(context, ref)) return;
                    RecipeImportSheet.show(context);
                  },
                ),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: SliverSleraTabBarDelegate(
              tabController: _feedTabController,
              maxWidth: feedMaxWidth,
              padding: EdgeInsets.symmetric(horizontal: sidePadding),
              items: [
                SleraTabItem(
                  value: 0,
                  label: t.homeFeedForYou,
                  iconPair: AppIcons.home,
                ),
                SleraTabItem(
                  value: 1,
                  label: t.homeFeedFollowing,
                  iconPair: AppIcons.people,
                ),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _feedTabController,
          physics: const BouncingScrollPhysics(),
          children: [
            _buildForYouTabScrollView(
              context: context,
              t: t,
              filter: filter,
              filteredItems: filteredItems,
              pantryMetrics: pantryMetrics,
              showAds: showAds,
              sidePadding: sidePadding,
              feedMaxWidth: feedMaxWidth,
              useTwoCol: useTwoCol,
              isDesktop: false,
              storageKey: 'homeForYouMobile',
            ),
            _buildFollowingTabScrollView(
              context: context,
              t: t,
              currentUserId: currentUserId,
              sidePadding: sidePadding,
              feedMaxWidth: feedMaxWidth,
              useTwoCol: useTwoCol,
              isDesktop: false,
              storageKey: 'homeFollowingMobile',
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildWideDesktopBody({
    required BuildContext context,
    required AppLocalizations t,
    required HomeFeedTab feedTab,
    required HomeFilter filter,
    required String? currentUserId,
    required List<HomeFeedItem> filteredItems,
    required ({
      int readyCount,
      int matchCount,
      Map<String, int> missingByRecipeId,
    }) pantryMetrics,
    required bool showAds,
    required double sidePadding,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SleraBreakpoints.homeContainerMaxWidth,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildDesktopFeedScrollView(
                  context: context,
                  t: t,
                  feedTab: feedTab,
                  filter: filter,
                  currentUserId: currentUserId,
                  filteredItems: filteredItems,
                  pantryMetrics: pantryMetrics,
                  showAds: showAds,
                  sidePadding: 0.0,
                  constrainSlivers: false,
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              SizedBox(
                width: SleraBreakpoints.rightSidebarWidth,
                child: SingleChildScrollView(
                  physics: _paneScrollPhysics,
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.xxl,
                  ),
                  child: _HomeRightSidebar(
                    pantryMetrics: pantryMetrics,
                    currentFilter: filter,
                    currentFeedTab: feedTab,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopFeedScrollView({
    required BuildContext context,
    required AppLocalizations t,
    required HomeFeedTab feedTab,
    required HomeFilter filter,
    required String? currentUserId,
    required List<HomeFeedItem> filteredItems,
    required ({
      int readyCount,
      int matchCount,
      Map<String, int> missingByRecipeId,
    }) pantryMetrics,
    required bool showAds,
    required double sidePadding,
    required bool constrainSlivers,
  }) {
    final feedMaxWidth = constrainSlivers
        ? SleraBreakpoints.workspaceMaxWidth
        : double.infinity;
    final horizontalPad = constrainSlivers ? sidePadding : 0.0;

    Widget wrapFeedSliver(Widget child) {
      if (!constrainSlivers) return child;
      return AdaptiveContentWidth(
        maxWidth: feedMaxWidth,
        padding: EdgeInsets.symmetric(horizontal: sidePadding),
        child: child,
      );
    }

    return SleraFloatingAppBarShell(
      appBar: SleraFloatingPillBar(
        title: t.home,
        maxWidth: constrainSlivers ? feedMaxWidth : null,
        sidePadding: horizontalPad,
      ),
      builder: (context, topClearanceSliver) => NestedScrollView(
        floatHeaderSlivers: false,
        physics: _feedScrollPhysics,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          topClearanceSliver,
        SliverToBoxAdapter(
          child: wrapFeedSliver(
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.xs,
                bottom: AppSpacing.xxs,
              ),
              child: SleraUniversalCaptureBar(
                placeholder: t.pasteLinkOrText,
                submitLabel: t.recipeParser,
                onTapReadOnly: () {
                  if (!requireSignedInUser(context, ref)) return;
                  RecipeImportSheet.show(context);
                },
              ),
            ),
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: SliverSleraTabBarDelegate(
            tabController: _feedTabController,
            desktopAlignment: Alignment.center,
            maxWidth: constrainSlivers ? feedMaxWidth : null,
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            items: [
              SleraTabItem(
                value: 0,
                label: t.homeFeedForYou,
                iconPair: AppIcons.home,
              ),
              SleraTabItem(
                value: 1,
                label: t.homeFeedFollowing,
                iconPair: AppIcons.people,
              ),
            ],
          ),
        ),
      ],
      body: TabBarView(
        controller: _feedTabController,
        physics: const BouncingScrollPhysics(),
        children: [
          _buildForYouTabScrollView(
            context: context,
            t: t,
            filter: filter,
            filteredItems: filteredItems,
            pantryMetrics: pantryMetrics,
            showAds: showAds,
            sidePadding: horizontalPad,
            feedMaxWidth: feedMaxWidth,
            useTwoCol: false,
            isDesktop: true,
            storageKey: 'homeForYouDesktop',
            constrainSlivers: constrainSlivers,
          ),
          _buildFollowingTabScrollView(
            context: context,
            t: t,
            currentUserId: currentUserId,
            sidePadding: horizontalPad,
            feedMaxWidth: feedMaxWidth,
            useTwoCol: false,
            isDesktop: true,
            storageKey: 'homeFollowingDesktop',
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildForYouTabScrollView({
    required BuildContext context,
    required AppLocalizations t,
    required HomeFilter filter,
    required List<HomeFeedItem> filteredItems,
    required ({
      int readyCount,
      int matchCount,
      Map<String, int> missingByRecipeId,
    }) pantryMetrics,
    required bool showAds,
    required double sidePadding,
    required double feedMaxWidth,
    required bool useTwoCol,
    required bool isDesktop,
    required String storageKey,
    bool constrainSlivers = true,
  }) {
    final bottomPadding = isDesktop
        ? AppSpacing.xxl
        : FloatingNavBar.totalHeight(context) + AppSpacing.md;

    Widget wrapFilter(Widget child) {
      if (!constrainSlivers) return child;
      return AdaptiveContentWidth(
        maxWidth: feedMaxWidth,
        padding: EdgeInsets.symmetric(horizontal: sidePadding),
        child: child,
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: _onFeedScrollNotification,
      child: RefreshIndicator(
        color: AppColors.primary,
        displacement: 28,
        onRefresh: _refreshRecipes,
        child: CustomScrollView(
          key: PageStorageKey<String>(storageKey),
          physics: _feedScrollPhysics,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  bottom: AppSpacing.sm,
                ),
                child: _buildFilterRow(
                  ref: ref,
                  currentFilter: filter,
                  readyCount: pantryMetrics.readyCount,
                  matchCount: pantryMetrics.matchCount,
                  sidePadding: sidePadding,
                  feedMaxWidth: feedMaxWidth,
                  isDesktop: isDesktop,
                  t: t,
                ),
              ),
            ),
            if (filteredItems.isNotEmpty)
              ..._buildMixedFeedSlivers(
                context: context,
                items: filteredItems,
                sidePadding: sidePadding,
                showAds: showAds,
                useTwoCol: useTwoCol,
                feedMaxWidth: feedMaxWidth,
                hasBottomLoader: _isLoading,
                isDesktop: isDesktop,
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
                child: wrapFilter(
                  Padding(
                    padding: EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: bottomPadding,
                    ),
                    child: _buildEmptyState(
                      context: context,
                      ref: ref,
                      currentFilter: filter,
                      t: t,
                    ),
                  ),
                ),
              ),
            if (_isLoading && filteredItems.isNotEmpty)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      sidePadding,
                      AppSpacing.md,
                      sidePadding,
                      bottomPadding,
                    ),
                    child: const AppleLoadingIndicator.medium(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFollowingTabScrollView({
    required BuildContext context,
    required AppLocalizations t,
    required String? currentUserId,
    required double sidePadding,
    required double feedMaxWidth,
    required bool useTwoCol,
    required bool isDesktop,
    required String storageKey,
  }) {
    return RefreshIndicator(
      color: AppColors.primary,
      displacement: 28,
      onRefresh: _refreshRecipes,
      child: CustomScrollView(
        key: PageStorageKey<String>(storageKey),
        physics: _feedScrollPhysics,
        slivers: _buildFollowingSlivers(
          context: context,
          currentUserId: currentUserId,
          sidePadding: sidePadding,
          useTwoCol: useTwoCol,
          feedMaxWidth: feedMaxWidth,
          t: t,
          isDesktop: isDesktop,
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

  Widget _buildFeedCard(HomeFeedItem item) {
    return switch (item) {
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
    };
  }

  List<Widget> _buildMixedFeedSlivers({
    required BuildContext context,
    required List<HomeFeedItem> items,
    required double sidePadding,
    required bool showAds,
    required bool useTwoCol,
    required double feedMaxWidth,
    required bool hasBottomLoader,
    bool isDesktop = false,
  }) {
    final bottomPadding = hasBottomLoader
        ? AppSpacing.md
        : (isDesktop
            ? AppSpacing.xxl
            : FloatingNavBar.totalHeight(context) + AppSpacing.md);

    if (useTwoCol) {
      final adAfterIndices = showAds
          ? nativeFeedAdInsertAfterRecipeIndices(items.length).toSet()
          : const <int>{};
      final rows = <Widget>[];
      var i = 0;
      while (i < items.length) {
        final first = items[i];
        final second = (i + 1 < items.length && !adAfterIndices.contains(i))
            ? items[i + 1]
            : null;
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildFeedCard(first)),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: second != null
                    ? _buildFeedCard(second)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
        if (adAfterIndices.contains(i) ||
            (second != null && adAfterIndices.contains(i + 1))) {
          rows.add(const SleraNativeAdCard(margin: EdgeInsets.zero));
        }
        i += second != null ? 2 : 1;
      }

      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            sidePadding,
            0,
            sidePadding,
            bottomPadding,
          ),
          sliver: SliverList.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) => AdaptiveContentWidth(
              maxWidth: feedMaxWidth,
              child: rows[index],
            ),
          ),
        ),
      ];
    }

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
          bottomPadding,
        ),
        sliver: SliverList.separated(
          itemCount: totalCount,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            if (adPositions.contains(index)) {
              return AdaptiveContentWidth(
                maxWidth: feedMaxWidth,
                child: const SleraNativeAdCard(margin: EdgeInsets.zero),
              );
            }
            final adsBefore = adPositions.where((pos) => pos < index).length;
            final item = items[index - adsBefore];
            return AdaptiveContentWidth(
              maxWidth: feedMaxWidth,
              child: _buildFeedCard(item),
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
    required double sidePadding,
    required double feedMaxWidth,
    required bool isDesktop,
    required AppLocalizations t,
  }) {
    void select(HomeFilter next) {
      ref.read(homeFilterProvider.notifier).state =
          currentFilter == next ? HomeFilter.all : next;
    }

    final row = Row(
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
    );

    if (isDesktop) {
      return AdaptiveContentWidth(
        maxWidth: feedMaxWidth,
        padding: EdgeInsets.symmetric(horizontal: sidePadding),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: row,
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: sidePadding),
      child: row,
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
    if (currentFilter == HomeFilter.all) {
      return SleraEmptyState(
        icon: const AppIcon(AppIcons.recipes),
        title: t.homeForYouEmptyTitle,
        subtitle: t.homeForYouEmptySubtitle,
        action: SleraButton.filled(
          label: t.recipeParser,
          size: SleraButtonSize.small,
          onPressed: () {
            if (!requireSignedInUser(context, ref)) return;
            RecipeImportSheet.show(context);
          },
        ),
      );
    }
    return AppEmptyState.empty(
      iconPair: AppIcons.search,
      title: currentFilter == HomeFilter.posts
          ? t.plateEmptySelfTitle
          : t.homeForYouEmptyTitle,
      compact: true,
      action: SleraButton.tonal(
        label: t.filterReset,
        size: SleraButtonSize.small,
        onPressed: () {
          ref.read(homeFilterProvider.notifier).state = HomeFilter.all;
        },
      ),
    );
  }

  List<Widget> _buildFollowingSlivers({
    required BuildContext context,
    required String? currentUserId,
    required double sidePadding,
    required bool useTwoCol,
    required double feedMaxWidth,
    required AppLocalizations t,
    bool isDesktop = false,
  }) {
    final bottomPadding = isDesktop
        ? AppSpacing.xxl
        : FloatingNavBar.totalHeight(context) + AppSpacing.md;
    if (currentUserId == null) {
      return [
        SliverToBoxAdapter(
          child: AdaptiveContentWidth(
            maxWidth: feedMaxWidth,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.lg,
                sidePadding,
                bottomPadding,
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
            maxWidth: feedMaxWidth,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.lg,
                sidePadding,
                bottomPadding,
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

    if (useTwoCol) {
      final rowCount = (entries.length / 2).ceil();
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            sidePadding,
            AppSpacing.xs,
            sidePadding,
            bottomPadding,
          ),
          sliver: SliverList.separated(
            itemCount: rowCount,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, rowIndex) {
              final leftIdx = rowIndex * 2;
              final rightIdx = leftIdx + 1;
              return AdaptiveContentWidth(
                maxWidth: feedMaxWidth,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildFeedCard(entries[leftIdx])),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: rightIdx < entries.length
                          ? _buildFeedCard(entries[rightIdx])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              );
            },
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
          bottomPadding,
        ),
        sliver: SliverList.separated(
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final item = entries[index];
            return AdaptiveContentWidth(
              maxWidth: feedMaxWidth,
              child: _buildFeedCard(item),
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

class _HomeRightSidebar extends ConsumerWidget {
  const _HomeRightSidebar({
    required this.pantryMetrics,
    required this.currentFilter,
    required this.currentFeedTab,
  });

  static const List<String> _exploreTags = [
    'Budget',
    'Quick',
    'Easy',
    'Healthy',
    'Vegan',
    'Halal',
  ];

  final ({
    int readyCount,
    int matchCount,
    Map<String, int> missingByRecipeId,
  }) pantryMetrics;
  final HomeFilter currentFilter;
  final HomeFeedTab currentFeedTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final parserState = ref.watch(recipeParserControllerProvider);
    final isParsing = parserState.maybeWhen(
      data: (job) => job != null && job.isBusy,
      orElse: () => false,
    );

    void togglePantryFilter(HomeFilter target) {
      final isAlreadyActive =
          currentFeedTab == HomeFeedTab.forYou && currentFilter == target;
      ref.read(homeFeedTabProvider.notifier).state = HomeFeedTab.forYou;
      ref.read(homeFilterProvider.notifier).state =
          isAlreadyActive ? HomeFilter.all : target;
    }

    final isReadySelected =
        currentFeedTab == HomeFeedTab.forYou &&
        currentFilter == HomeFilter.zeroSpend;
    final isMatchSelected =
        currentFeedTab == HomeFeedTab.forYou &&
        currentFilter == HomeFilter.pantryOnly;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. Quick Import / Create Recipe card
        SleraCard.elevated(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.quickActionsTitle,
                style: AppTypography.headline.copyWith(color: ext.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                t.recipeImportHint,
                style: AppTypography.footnote.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SleraButton.filled(
                width: double.infinity,
                size: SleraButtonSize.small,
                icon: isParsing
                    ? const AppleLoadingIndicator.small(
                        color: AppColors.textOnPrimary,
                      )
                    : const AppIcon(AppIcons.cloudDownload),
                label: isParsing ? t.parsingInBackground : t.recipeParser,
                onPressed: () {
                  if (!isParsing && !requireSignedInUser(context, ref)) return;
                  RecipeImportSheet.show(context);
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              SleraButton.tonal(
                width: double.infinity,
                size: SleraButtonSize.small,
                icon: const AppIcon(AppIcons.add),
                label: t.createRecipe,
                onPressed: () {
                  if (!requireSignedInUser(context, ref)) return;
                  context.push(RouteNames.recipeEditor);
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              SleraButton.tonal(
                width: double.infinity,
                size: SleraButtonSize.small,
                icon: const AppIcon(AppIcons.edit),
                label: t.createNewPost,
                onPressed: () {
                  if (!requireSignedInUser(context, ref)) return;
                  SharePlateSheet.show(context);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. Pantry Ready Summary card
        SleraCard.elevated(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.pantryReadySummaryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headline.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                  SleraButton.ghost(
                    label: t.pantry,
                    size: SleraButtonSize.small,
                    icon: const AppIcon(
                      AppIcons.forward,
                      size: AppIconSize.inline,
                    ),
                    isTrailingIcon: true,
                    onPressed: () => context.go(RouteNames.kitchen),
                  ),
                ],
              ),
              Text(
                t.pantryReadySummarySubtitle,
                style: AppTypography.footnote.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SidebarMetricTile(
                icon: AppIcons.checkCircle,
                label: t.homeFilterReadyToCook(pantryMetrics.readyCount),
                selected: isReadySelected,
                onTap: () => togglePantryFilter(HomeFilter.zeroSpend),
              ),
              const SizedBox(height: AppSpacing.xs),
              _SidebarMetricTile(
                icon: AppIcons.pantry,
                label: t.homeFilterPantryMatch(pantryMetrics.matchCount),
                selected: isMatchSelected,
                onTap: () => togglePantryFilter(HomeFilter.pantryOnly),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 3. Explore Tags card
        SleraCard.elevated(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.exploreTags,
                style: AppTypography.headline.copyWith(color: ext.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: _exploreTags.map((tag) {
                  final translated = TagTranslator.translate(tag, locale);
                  return SleraFilterChip(
                    label: translated,
                    selected: false,
                    onSelected: () {
                      context.push(
                        '${RouteNames.search}?tag=${Uri.encodeComponent(tag)}',
                      );
                    },
                  );
                }).toList(growable: false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SidebarMetricTile extends StatelessWidget {
  const _SidebarMetricTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppIconPair icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final bgColor = selected ? ext.tonalBg : ext.surfaceAltColor;
    final borderColor = selected ? ext.tonalBorder : ext.borderHairline;
    final fgColor = selected ? ext.primaryText : ext.textPrimary;

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdRadius,
        side: BorderSide(color: borderColor, width: selected ? 1.0 : 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              AppIcon(
                icon,
                selected: selected,
                size: AppIconSize.inline,
                color: selected ? ext.primaryText : ext.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: fgColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppIcon(
                selected ? AppIcons.checkCircle : AppIcons.forward,
                selected: selected,
                size: AppIconSize.inline,
                color: selected ? ext.primaryText : ext.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
