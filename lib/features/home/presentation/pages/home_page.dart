import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../activity/presentation/providers/notification_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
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
import '../providers/home_filter_provider.dart';
import '../widgets/home_daily_focus_card.dart';
import '../widgets/home_dashboard_widgets.dart';
import '../widgets/home_kitchen_pulse_strip.dart';
import '../widgets/home_quick_action_bar.dart';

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

  void _scrollToFeed() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        280,
        duration: AppAnimations.medium,
        curve: AppAnimations.standard,
      );
    }
  }

  void _loadMoreNearBottom() {
    if (_scrollController.position.extentAfter > 360) return;
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;

    setState(() {
      _isLoading = true;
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
      debugPrint('Error loading recipes: $error');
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
    final pantryIndex = PantryMatchIndex.fromPantry(
      pantry,
      assumeImplicitStaples: true,
    );
    final pantryMatches = ref.watch(pantryMatchedRecipesProvider);
    final candidateById = <String, Recipe>{
      for (final r in _recipes) r.id: r,
      for (final match in pantryMatches) match.recipe.id: match.recipe,
    };
    final candidateRecipes = candidateById.values.toList(growable: false);

    bool hasMissingAppliances(Recipe r) => r.steps.any((s) {
          final lower = s.instruction.toLowerCase();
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

    final eligibleCandidates =
        candidateRecipes.where((r) => !hasMissingAppliances(r)).toList();

    final readyCount = eligibleCandidates
        .where((r) => matcher.isReadyToCookWithIndex(r, pantryIndex))
        .length;
    final matchCount = eligibleCandidates
        .where((r) => matcher.countMissingWithIndex(r, pantryIndex) <= 2)
        .length;

    final filteredRecipes = (filter == HomeFilter.all
            ? _recipes
            : eligibleCandidates)
        .where((r) {
      if (hasMissingAppliances(r)) return false;

      if (filter == HomeFilter.pantryOnly) {
        return matcher.countMissingWithIndex(r, pantryIndex) <= 2;
      }
      if (filter == HomeFilter.zeroSpend) {
        return matcher.isReadyToCookWithIndex(r, pantryIndex);
      }
      return true;
    }).toList();

    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      MediaQuery.sizeOf(context).width,
      compactPadding: AppSpacing.screenPadding,
    );

    final now = DateTime.now();
    final user = ref.watch(authStateProvider).value;
    final rawName = user?.displayName.trim();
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
            SliverAppBar.large(
              backgroundColor: AppThemeExtension.of(context).bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              title: Text(greetingTitle),
              actions: [
                parserState.when(
                  data: (job) => job != null && job.isBusy
                      ? Tooltip(
                          message: t.parsingInBackground,
                          child: InkResponse(
                            radius: 22,
                            onTap: () => RecipeImportSheet.show(context),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: AppleLoadingIndicator(
                                  size: AppIconSize.control,
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                        )
                      : SleraIconButton.tonal(
                          appIcon: AppIcons.aiSparkles,
                          tooltip: t.magicAiParser,
                          onPressed: () => RecipeImportSheet.show(context),
                        ),
                  loading: () => const SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: AppleLoadingIndicator(
                        size: AppIconSize.control,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                  error: (_, _) => SleraIconButton.tonal(
                    appIcon: AppIcons.aiSparkles,
                    tooltip: t.magicAiParser,
                    onPressed: () => RecipeImportSheet.show(context),
                  ),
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
                        onPressed: () => context.pushNamed('notifications'),
                      ),
                    );
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                SleraIconButton.tonal(
                  appIcon: AppIcons.search,
                  tooltip: t.searchTitle,
                  onPressed: () => context.push(RouteNames.search),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: sidePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.sm),
                      HomeDailyFocusCard(onExploreRecipes: _scrollToFeed),
                      const SizedBox(height: AppSpacing.md),
                      HomeQuickActionBar(onReadyToCookTap: _scrollToFeed),
                      const SizedBox(height: AppSpacing.md),
                      const HomeKitchenPulseStrip(),
                      const SizedBox(height: AppSpacing.lg),
                      _buildFilterRow(
                        context: context,
                        ref: ref,
                        currentFilter: filter,
                        readyCount: readyCount,
                        matchCount: matchCount,
                        t: t,
                        theme: theme,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ),
                ),
              ),
            ),
            if (ref.watch(
              isFeatureGloballyEnabledProvider(AppFeature.bitesVideoFeed),
            ))
              SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.sm,
                      bottom: AppSpacing.md,
                    ),
                    child: FoodReelsCarouselWidget(sidePadding: sidePadding),
                  ),
                ),
              ),
            if (filteredRecipes.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  0,
                  0,
                  0,
                  FloatingNavBar.totalHeight(context),
                ),
                sliver: SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
                    child: ShortRecipeRecommendationWidget(
                      recipes: filteredRecipes,
                      authorProfiles: _authorProfiles,
                      sidePadding: sidePadding,
                    ),
                  ),
                ),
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
                    theme: theme,
                  ),
                ),
              ),
            if (_isLoading && _recipes.isNotEmpty)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: AppleLoadingIndicator(size: 24),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterRow({
    required BuildContext context,
    required WidgetRef ref,
    required HomeFilter currentFilter,
    required int readyCount,
    required int matchCount,
    required AppLocalizations t,
    required ThemeData theme,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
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
            label: t.homeFilterReadyToCook(readyCount),
            selected: currentFilter == HomeFilter.zeroSpend,
            onSelected: () {
              ref.read(homeFilterProvider.notifier).state =
                  currentFilter == HomeFilter.zeroSpend
                      ? HomeFilter.all
                      : HomeFilter.zeroSpend;
            },
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraFilterChip(
            label: t.homeFilterPantryMatch(matchCount),
            selected: currentFilter == HomeFilter.pantryOnly,
            onSelected: () {
              ref.read(homeFilterProvider.notifier).state =
                  currentFilter == HomeFilter.pantryOnly
                      ? HomeFilter.all
                      : HomeFilter.pantryOnly;
            },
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
    required ThemeData theme,
  }) {
    return AppEmptyState.empty(
      iconPair: AppIcons.search,
      title: t.noRecipesFound,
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
