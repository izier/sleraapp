import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../../shared/widgets/layout/bumbu_breakpoints.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../recipe/data/services/public_recipe_discovery_helpers.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../social/presentation/providers/social_actions_provider.dart'
    show socialActionsProvider;

const _recipePageSize = publicRecipeSearchPageSize;
const _searchTagFilters = [
  'Budget',
  'Quick',
  'Easy',
  'Healthy',
  'Vegan',
  'Halal',
];

/// Centers empty/error messaging and keeps line length readable on wide layouts.
Widget _searchMessageShell({required Widget child}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : MediaQuery.sizeOf(context).width;
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BumbuBreakpoints.contentSidePaddingForWidth(
              width,
              compactPadding: AppSpacing.screenPadding,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: child,
          ),
        ),
      );
    },
  );
}

EdgeInsets _searchContentPadding(
  BuildContext context, {
  double top = AppSpacing.sm,
  double bottom = AppSpacing.md,
}) {
  final side = BumbuBreakpoints.contentSidePaddingForWidth(
    MediaQuery.sizeOf(context).width,
    compactPadding: AppSpacing.groupedPadding,
  );
  return EdgeInsets.fromLTRB(
    side,
    top,
    side,
    FloatingNavBar.totalHeight(context) +
        MediaQuery.viewInsetsOf(context).bottom +
        bottom,
  );
}

Widget _boundedSearchRow(BuildContext context, Widget child) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : MediaQuery.sizeOf(context).width;
      final maxWidth = BumbuBreakpoints.contentMaxWidthForWidth(width);
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
    },
  );
}

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();
  final _recipeScrollController = ScrollController();
  final _nestedScrollController = ScrollController();
  var _appBarCollapsed = false;

  final List<Recipe> _recipes = [];
  final Map<String, UserProfile> _authorProfiles = {};
  DocumentSnapshot<Map<String, dynamic>>? _lastRecipeDoc;
  Timer? _searchDebounce;
  var _query = '';
  var _isDebouncing = false;
  var _recipeLoading = false;
  var _recipeHasMore = true;
  var _usingRecipeFallback = false;
  Object? _recipeError;

  // Sorting and Filtering
  String _sortBy = 'newest'; // newest, popular
  final Set<String> _selectedTags = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _recipeScrollController.addListener(_onRecipeScroll);
    _nestedScrollController.addListener(_onNestedScroll);

    // Task 2: Handle initial tag from query params
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tag = GoRouterState.of(context).uri.queryParameters['tag'];
      if (tag != null && tag.isNotEmpty) {
        setState(() {
          _selectedTags.add(tag);
        });
      }
      _loadMoreRecipes(clear: true);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    _recipeScrollController.dispose();
    _nestedScrollController.dispose();
    super.dispose();
  }

  void _onRecipeScroll() {
    if (_tabController.index != 1) return;
    if (_recipeScrollController.position.extentAfter > 360) return;
    _loadMoreRecipes();
  }

  void _onNestedScroll() {
    // SliverAppBar.large expands to ~152 px; treat it as collapsed once
    // the outer scroll position passes that threshold.
    const collapseThreshold = 100.0;
    final isCollapsed =
        _nestedScrollController.hasClients &&
        _nestedScrollController.offset >= collapseThreshold;
    if (isCollapsed != _appBarCollapsed) {
      setState(() => _appBarCollapsed = isCollapsed);
    }
  }

  Future<void> _loadMoreRecipes({bool clear = false}) async {
    if (_recipeLoading || (!_recipeHasMore && !clear)) return;
    setState(() {
      if (clear) {
        _recipes.clear();
        _authorProfiles.clear();
        _lastRecipeDoc = null;
        _recipeHasMore = true;
        _usingRecipeFallback = false;
      }
      _recipeLoading = true;
      _recipeError = null;
    });
    try {
      var q = _buildRecipeQuery().limit(_recipePageSize);

      final last = _lastRecipeDoc;
      if (last != null && !_usingRecipeFallback) q = q.startAfterDocument(last);

      QuerySnapshot<Map<String, dynamic>> snapshot;
      var usedFallback = false;
      try {
        snapshot = await q.get();
      } on FirebaseException catch (error) {
        if (!_shouldFallbackRecipeQuery(error) || last != null) rethrow;
        snapshot = await _fallbackRecipeQuery();
        usedFallback = true;
      }
      if (clear && snapshot.docs.isEmpty && _hasServerFilters) {
        snapshot = await FirebaseFirestore.instance
            .collection('recipes')
            .where('visibility', isEqualTo: 'public')
            .orderBy('createdAt', descending: true)
            .limit(_recipePageSize)
            .get();
      }
      final user = ref.read(authStateProvider).value;
      final parsedBatch = snapshot.docs
          .map(
            (doc) => RecipeModel.fromMap(
              doc.id,
              doc.data(),
              currentUserId: user?.id,
            ),
          )
          .toList();
      parsedBatch.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final batch = await RecipeSocialStateHydrator.hydrateAll(
        recipes: parsedBatch,
        userId: user?.id,
      );
      final authorProfiles = await _fetchMissingAuthorProfilesSafely(batch);

      if (!mounted) return;
      setState(() {
        _authorProfiles.addAll(authorProfiles);
        final mergedRecipes = appendUniqueRecipesById(
          current: _recipes,
          incoming: batch,
        );
        _recipes
          ..clear()
          ..addAll(mergedRecipes);
        _lastRecipeDoc = snapshot.docs.isEmpty
            ? _lastRecipeDoc
            : snapshot.docs.last;
        _usingRecipeFallback = usedFallback;
        _recipeHasMore =
            !usedFallback && snapshot.docs.length == _recipePageSize;
      });
    } catch (e) {
      if (e is FirebaseException && e.code == 'failed-precondition') {
        debugPrint(
          '\n\n[FIRESTORE INDEX REQUIRED]\n'
          'The recipe search query requires a composite index.\n'
          'Click the link below to create it:\n'
          '${e.message}\n\n',
        );
      }
      if (mounted) setState(() => _recipeError = e);
    } finally {
      if (mounted) setState(() => _recipeLoading = false);
    }
  }

  bool get _hasServerFilters {
    return publicRecipeQueryPlan(
      query: _query,
      selectedTags: _selectedTags,
      pageSize: _recipePageSize,
    ).hasServerFilters;
  }

  bool _shouldFallbackRecipeQuery(FirebaseException error) {
    return shouldFallbackPublicRecipeQueryCode(error.code);
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _fallbackRecipeQuery() {
    final plan = publicRecipeQueryPlan(
      query: _query,
      selectedTags: _selectedTags,
      pageSize: _recipePageSize,
    );
    return FirebaseFirestore.instance
        .collection('recipes')
        .where('visibility', isEqualTo: 'public')
        .orderBy('createdAt', descending: true)
        .limit(plan.fallbackLimit)
        .get();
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

  Query<Map<String, dynamic>> _buildRecipeQuery() {
    final plan = publicRecipeQueryPlan(
      query: _query,
      selectedTags: _selectedTags,
      pageSize: _recipePageSize,
    );
    var q = FirebaseFirestore.instance
        .collection('recipes')
        .where('visibility', isEqualTo: 'public');
    if (plan.usesTokenQuery) {
      return q
          .where('searchTokens', arrayContainsAny: plan.tokens)
          .orderBy('createdAt', descending: true);
    }
    if (plan.usesTagQuery) {
      return q
          .where('tagSlugs', arrayContainsAny: plan.tagSlugs)
          .orderBy('createdAt', descending: true);
    }
    return q.orderBy('createdAt', descending: true);
  }

  List<Recipe> _filteredRecipes(UserPersonalization personalization) {
    final q = _query.trim().toLowerCase();

    var filtered = _recipes.where((recipe) {
      final title = recipe.title.toLowerCase();
      final desc = recipe.description.toLowerCase();
      final tags = recipe.tags.join(' ').toLowerCase();
      final author = recipe.sourceAuthor?.toLowerCase() ?? '';

      final matchesQuery =
          q.isEmpty ||
          title.contains(q) ||
          desc.contains(q) ||
          tags.contains(q) ||
          author.contains(q);

      final matchesTags =
          _selectedTags.isEmpty ||
          _selectedTags.every(
            (t) => recipe.tags.any(
              (rt) => rt.toLowerCase().contains(t.toLowerCase()),
            ),
          );

      return matchesQuery && matchesTags;
    }).toList();

    if (_sortBy == 'popular') {
      filtered.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    } else if (q.isNotEmpty ||
        personalization.cuisinePreferences.isNotEmpty ||
        personalization.dietaryPreferences.isNotEmpty) {
      filtered.sort((a, b) {
        final score = _recipeScore(
          b,
          q,
          personalization,
        ).compareTo(_recipeScore(a, q, personalization));
        if (score != 0) return score;
        return b.createdAt.compareTo(a.createdAt);
      });
    } else {
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return filtered;
  }

  double _recipeScore(
    Recipe recipe,
    String query,
    UserPersonalization personalization,
  ) {
    var score = 0.0;
    final title = recipe.title.toLowerCase();
    final description = recipe.description.toLowerCase();
    final tags = recipe.tags.join(' ').toLowerCase();
    final ingredients = recipe.ingredients
        .map((ingredient) => ingredient.name.toLowerCase())
        .join(' ');
    final haystack = '$title $description $tags $ingredients';

    if (query.isNotEmpty) {
      if (title.contains(query)) score += 10;
      if (tags.contains(query)) score += 5;
      if (description.contains(query)) score += 3;
      if (ingredients.contains(query)) score += 2;
    }

    for (final cuisine in personalization.cuisinePreferences) {
      if (haystack.contains(cuisine.toLowerCase())) score += 4;
    }
    for (final diet in personalization.dietaryPreferences) {
      if (haystack.contains(diet.toLowerCase())) score += 2;
    }
    return score;
  }

  List<UserProfile> _filteredUsers(List<UserProfile> profiles) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return profiles
        .where(
          (p) => '${p.username} ${p.displayName}'.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final profilesAsync = ref.watch(userProfilesProvider);
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final searchSidePadding = BumbuBreakpoints.contentSidePaddingForWidth(
      MediaQuery.sizeOf(context).width,
      compactPadding: AppSpacing.screenPadding,
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: NestedScrollView(
        controller: _nestedScrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 3.0,
            title: Text(t.searchTitle),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              searchSidePadding,
              AppSpacing.md,
              searchSidePadding,
              AppSpacing.md,
            ),
            sliver: SliverToBoxAdapter(
              child: _boundedSearchRow(
                context,
                Column(
                  children: [
                    SearchBar(
                      controller: _searchController,
                      leading: Icon(
                        CupertinoIcons.search,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      hintText: t.searchPeopleAndRecipes,
                      onChanged: (value) {
                        if (value.isEmpty) {
                          _searchDebounce?.cancel();
                          setState(() {
                            _query = '';
                            _isDebouncing = false;
                          });
                          _loadMoreRecipes(clear: true);
                          return;
                        }
                        setState(() => _isDebouncing = true);
                        _searchDebounce?.cancel();
                        _searchDebounce = Timer(
                          const Duration(milliseconds: 600),
                          () {
                            if (mounted) {
                              setState(() {
                                _query = value;
                                _isDebouncing = false;
                              });
                              _loadMoreRecipes(
                                clear: true,
                              ); // Task 13: Refresh list on search
                            }
                          },
                        );
                      },
                      trailing: [
                        if (_isDebouncing)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: AppleSmallLoadingIndicator(),
                            ),
                          ),
                        if (_query.isNotEmpty ||
                            _searchController.text.isNotEmpty)
                          IconButton(
                            tooltip: t.cancel,
                            onPressed: () {
                              _searchDebounce?.cancel();
                              _searchController.clear();
                              setState(() {
                                _query = '';
                                _isDebouncing = false;
                              });
                              _loadMoreRecipes(clear: true);
                            },
                            icon: Icon(
                              CupertinoIcons.xmark_circle_fill,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: Text(t.newest),
                            selected: _sortBy == 'newest',
                            onSelected: (v) =>
                                setState(() => _sortBy = 'newest'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          FilterChip(
                            label: Text(t.popular),
                            selected: _sortBy == 'popular',
                            onSelected: (v) =>
                                setState(() => _sortBy = 'popular'),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            child: SizedBox(
                              height: 24,
                              child: VerticalDivider(width: 1),
                            ),
                          ),
                          ..._searchTagFilters.map((tag) {
                            final label = TagTranslator.translate(
                              tag,
                              Localizations.localeOf(context).languageCode,
                            );
                            return Padding(
                              padding: const EdgeInsets.only(
                                right: AppSpacing.sm,
                              ),
                              child: FilterChip(
                                label: Text(label),
                                selected: _selectedTags.contains(tag),
                                onSelected: (v) {
                                  setState(() {
                                    if (v) {
                                      _selectedTags.add(tag);
                                    } else {
                                      _selectedTags.remove(tag);
                                    }
                                  });
                                  _loadMoreRecipes(clear: true);
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: SliverTabBarDelegate(
              tabController: _tabController,
              tabs: [
                Tab(text: t.tabRecipes),
                Tab(text: t.tabAccounts),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _RecipesTabBody(
              query: _query,
              recipes: _filteredRecipes(personalization),
              authorProfiles: _authorProfiles,
              isLoading: _recipeLoading,
              error: _recipeError,
              errorMessage: _recipeErrorMessage(t, _recipeError),
              hasBaseList: _recipes.isNotEmpty,
              onRetry: _loadMoreRecipes,
              scrollController: _recipeScrollController,
              onTagTap: (tag) {
                _searchController.text = tag;
                setState(() => _query = tag);
                _loadMoreRecipes(clear: true);
              },
              t: t,
            ),
            _AccountsTabBody(
              query: _query,
              profilesAsync: profilesAsync,
              filter: _filteredUsers,
              t: t,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab bodies
// ---------------------------------------------------------------------------

class _AccountsTabBody extends StatelessWidget {
  const _AccountsTabBody({
    required this.query,
    required this.profilesAsync,
    required this.filter,
    required this.t,
  });

  final String query;
  final AsyncValue<List<UserProfile>> profilesAsync;
  final List<UserProfile> Function(List<UserProfile>) filter;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    return profilesAsync.when(
      loading: () =>
          _searchMessageShell(child: AppleLoadingOverlay(message: t.loading)),
      error: (e, _) => _searchMessageShell(
        child: AppEmptyState.error(
          title: t.errorSomethingWentWrong,
          message: e.toString(),
        ),
      ),
      data: (profiles) {
        final trimmed = query.trim();
        if (trimmed.isEmpty) {
          return _searchMessageShell(
            child: AppEmptyState(
              icon: CupertinoIcons.person_2,
              title: t.searchTitle,
              message: t.searchCreatorsEngage,
            ),
          );
        }
        final users = filter(profiles);
        if (users.isEmpty) {
          return _searchMessageShell(
            child: AppEmptyState(
              icon: CupertinoIcons.person_crop_circle_badge_xmark,
              title: t.noSearchResults,
              message: t.searchCreatorsEngage,
            ),
          );
        }
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: _searchContentPadding(context),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, i) => _boundedSearchRow(
            context,
            _SearchUserTile(
              profile: users[i],
              onTap: () => context.push(
                '${RouteNames.search}/user-profile',
                extra: users[i],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecipesTabBody extends StatelessWidget {
  const _RecipesTabBody({
    required this.query,
    required this.recipes,
    required this.authorProfiles,
    required this.isLoading,
    required this.error,
    required this.errorMessage,
    required this.hasBaseList,
    required this.onRetry,
    required this.scrollController,
    required this.onTagTap,
    required this.t,
  });

  final String query;
  final List<Recipe> recipes;
  final Map<String, UserProfile> authorProfiles;
  final bool isLoading;
  final Object? error;
  final String? errorMessage;
  final bool hasBaseList;
  final VoidCallback onRetry;
  final ScrollController scrollController;
  final ValueChanged<String> onTagTap;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final trimmed = query.trim();
    if (trimmed.isEmpty && recipes.isEmpty && !isLoading) {
      return _searchMessageShell(
        child: AppEmptyState(
          icon: CupertinoIcons.book,
          title: t.searchTitle,
          message: t.searchRecipesEngage,
        ),
      );
    }

    if (error != null && !hasBaseList) {
      return _searchMessageShell(
        child: AppEmptyState.error(
          title: t.couldNotLoadRecipes,
          message: errorMessage,
          action: OutlinedButton(onPressed: onRetry, child: Text(t.tryAgain)),
        ),
      );
    }

    if (recipes.isEmpty && !isLoading) {
      return _searchMessageShell(
        child: AppEmptyState(
          icon: CupertinoIcons.doc_text_search,
          title: t.noRecipesFound,
          message: t.tryAnotherSearchOrAddRecipe,
        ),
      );
    }

    final showInlineError = error != null && hasBaseList && !isLoading;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = BumbuBreakpoints.gridColumnsForWidth(
          constraints.maxWidth,
          minTileWidth: 360,
          maxColumns: 3,
        );
        final itemCount =
            recipes.length + (isLoading ? 1 : 0) + (showInlineError ? 1 : 0);

        if (columns <= 1) {
          return ListView.separated(
            controller: scrollController,
            physics: const BouncingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: _searchContentPadding(context),
            itemCount: itemCount,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) => _recipeSearchItem(
              context,
              index,
              showInlineError: showInlineError,
            ),
          );
        }

        return GridView.builder(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: _searchContentPadding(context),
          itemCount: itemCount,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent: 164,
          ),
          itemBuilder: (context, index) => _recipeSearchItem(
            context,
            index,
            showInlineError: showInlineError,
          ),
        );
      },
    );
  }

  Widget _recipeSearchItem(
    BuildContext context,
    int index, {
    required bool showInlineError,
  }) {
    if (index >= recipes.length) {
      if (showInlineError) {
        return AppEmptyState.error(
          title: t.searchPartialFailureTitle,
          message: errorMessage ?? t.searchPartialFailureMessage,
          action: OutlinedButton(onPressed: onRetry, child: Text(t.tryAgain)),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: AppleLoadingOverlay(message: t.loadingRecipes),
      );
    }
    final recipe = recipes[index];
    return RecipeCard(
      recipe: recipe,
      authorProfile: authorProfiles[recipe.authorId],
      onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
      trailing: _RecipeQuickMenu(recipe: recipe),
      onTagTap: onTagTap,
    );
  }
}

String? _recipeErrorMessage(AppLocalizations t, Object? error) {
  if (error == null) return null;
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' => t.searchPermissionDenied,
      'unavailable' => t.searchOfflineMessage,
      'failed-precondition' => t.searchIndexPreparing,
      _ => t.searchPartialFailureMessage,
    };
  }
  return t.searchPartialFailureMessage;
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

// ---------------------------------------------------------------------------
// User tile
// ---------------------------------------------------------------------------

class _SearchUserTile extends ConsumerWidget {
  const _SearchUserTile({required this.profile, required this.onTap});

  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        leading: UserAvatar(url: profile.avatarUrl, radius: 24),
        title: Text(
          profile.displayName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Row(
          children: [
            Text(
              '@${profile.username}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            ref
                .watch(followersCountProvider(profile.id))
                .when(
                  data: (followerCount) => Text(
                    followerCount == 1
                        ? t.followerCountOne
                        : t.followerCountOther(followerCount),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
          ],
        ),
        trailing: Icon(
          CupertinoIcons.chevron_forward,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
