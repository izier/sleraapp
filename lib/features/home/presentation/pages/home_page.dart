import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';

import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/ads/banner_ad_widget.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/public_recipe_discovery_helpers.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe_parser/presentation/providers/recipe_parser_provider.dart';
import '../../../recipe_parser/presentation/widgets/recipe_import_sheet.dart';

import '../widgets/home_dashboard_widgets.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../activity/presentation/providers/notification_provider.dart';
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
      // Error is caught, but we don't display a retry bar so we can safely swallow or log it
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

    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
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
                0,
              ),
              sliver: const SliverToBoxAdapter(child: KitchenGlanceWidget()),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.md,
                sidePadding,
                0,
              ),
              sliver: const SliverToBoxAdapter(child: CookingPlanWidget()),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.md,
                sidePadding,
                0,
              ),
              sliver: const SliverToBoxAdapter(
                child: FoodReelsCarouselWidget(),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.md,
                sidePadding,
                0,
              ),
              sliver: const SliverToBoxAdapter(child: BannerAdWidget()),
            ),
            if (filteredRecipes.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  AppSpacing.md,
                  sidePadding,
                  FloatingNavBar.totalHeight(context),
                ),
                sliver: SliverToBoxAdapter(
                  child: ShortRecipeRecommendationWidget(
                    recipes: filteredRecipes.take(4).toList(),
                    authorProfiles: _authorProfiles,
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
