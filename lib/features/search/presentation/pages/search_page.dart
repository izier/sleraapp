import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/menus/slera_menu_item.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../collections/presentation/providers/collections_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../recipe/data/services/public_recipe_discovery_helpers.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../social/presentation/providers/video_post_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart'
    show socialActionsProvider;
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import '../../domain/entities/search_history_entry.dart';
import '../providers/search_history_provider.dart';
import '../widgets/search_suggestions_view.dart';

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
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                width,
                compactPadding: AppSpacing.screenPadding,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: child,
            ),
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
  final side = SleraBreakpoints.contentSidePaddingForWidth(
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
      final maxWidth = SleraBreakpoints.contentMaxWidthForWidth(width);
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
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _showBitesTab = true;
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _recipeScrollController = ScrollController();
  final _nestedScrollController = ScrollController();
  var _appBarCollapsed = false;
  var _isSearchFocused = false;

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
  String _sortBy = 'newest'; // newest, popular, quickest, rating, pantry
  final Set<String> _selectedTags = {};

  // Robust search filters
  String _filterDifficulty = 'All';
  String _filterTime = 'Any';
  String _filterPantryMatch = 'All';
  String _filterDietary = 'All';
  bool _filterAllergens = false;

  @override
  void initState() {
    super.initState();
    _showBitesTab = ref.read(
      isFeatureGloballyEnabledProvider(AppFeature.bitesVideoFeed),
    );
    _tabController = TabController(
      length: _showBitesTab ? 4 : 3,
      vsync: this,
    );
    _recipeScrollController.addListener(_onRecipeScroll);
    _nestedScrollController.addListener(_onNestedScroll);
    _searchFocusNode.addListener(_onSearchFocusChange);

    // Task 2: Handle initial tag from query params
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final tag = GoRouterState.of(context).uri.queryParameters['tag'];
        if (tag != null && tag.isNotEmpty) {
          setState(() {
            _selectedTags.add(tag);
          });
        }
      } catch (_) {
        // Router state not available in widget tests
      }
      _loadMoreRecipes(clear: true);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController.dispose();
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    _recipeScrollController.dispose();
    _nestedScrollController.dispose();
    super.dispose();
  }

  void _onSearchFocusChange() {
    if (mounted) {
      setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
    }
  }

  void _onRecipeScroll() {
    if (_tabController.index != 0) return;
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

  bool get _hasActiveClientFilters {
    return _filterDifficulty != 'All' ||
        _filterTime != 'Any' ||
        _filterPantryMatch != 'All' ||
        _filterDietary != 'All' ||
        _filterAllergens ||
        _sortBy != 'newest';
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
    final pantry = ref.read(pantryLinesProvider).asData?.value ?? [];
    const matcher = RecipePantryMatcher();
    final pantryIndex = PantryMatchIndex.fromPantry(pantry);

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

      if (!matchesQuery) return false;

      final matchesTags =
          _selectedTags.isEmpty ||
          _selectedTags.every(
            (t) => recipe.tags.any(
              (rt) => rt.toLowerCase().contains(t.toLowerCase()),
            ),
          );
      if (!matchesTags) return false;

      // 3. Difficulty Filter (derived from tags and content)
      if (_filterDifficulty != 'All') {
        final diff = _filterDifficulty.toLowerCase();
        final matchesDifficulty =
            recipe.tags.any((t) => t.toLowerCase() == diff) ||
            recipe.title.toLowerCase().contains(diff) ||
            recipe.description.toLowerCase().contains(diff);
        if (!matchesDifficulty) return false;
      }

      // 4. Time Filter (derived from step timers)
      if (_filterTime != 'Any') {
        final seconds = recipe.steps.fold<int>(
          0,
          (total, step) => total + step.timers.fold(0, (s, t) => s + t),
        );
        final totalMinutes = seconds / 60;
        final maxMinutes = int.tryParse(_filterTime) ?? 999;
        if (totalMinutes > maxMinutes) return false;
      }

      // 5. Pantry Match Filter (Fast O(1) indexed matching)
      if (_filterPantryMatch != 'All') {
        if (_filterPantryMatch == 'Ready') {
          if (!matcher.isReadyToCookWithIndex(recipe, pantryIndex)) return false;
        } else if (_filterPantryMatch == 'Max2') {
          if (matcher.countMissingWithIndex(recipe, pantryIndex) > 2) return false;
        }
      }

      // 6. Dietary Filter
      if (_filterDietary != 'All') {
        final diet = _filterDietary.toLowerCase();
        final matchesDiet = recipe.tags.any((t) => t.toLowerCase() == diet) ||
            recipe.title.toLowerCase().contains(diet) ||
            recipe.description.toLowerCase().contains(diet);
        if (!matchesDiet) return false;
      }

      // 7. Allergen Filter
      if (_filterAllergens) {
        final haystack =
            '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'
                .toLowerCase();
        for (final allergy in personalization.allergies) {
          if (AllergenDictionary.matchesAllergy(allergy, haystack)) {
            return false;
          }
        }
      }

      return true;
    }).toList();

    if (_sortBy == 'popular') {
      filtered.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    } else if (_sortBy == 'quickest') {
      filtered.sort((a, b) {
        final aTime = a.steps.fold<int>(
          0,
          (tot, s) => tot + s.timers.fold(0, (x, y) => x + y),
        );
        final bTime = b.steps.fold<int>(
          0,
          (tot, s) => tot + s.timers.fold(0, (x, y) => x + y),
        );
        return aTime.compareTo(bTime);
      });
    } else if (_sortBy == 'rating') {
      filtered.sort((a, b) => b.ratingAverage.compareTo(a.ratingAverage));
    } else if (_sortBy == 'pantry') {
      filtered.sort((a, b) {
        final aMissing = matcher.countMissingWithIndex(a, pantryIndex);
        final bMissing = matcher.countMissingWithIndex(b, pantryIndex);
        return aMissing.compareTo(bMissing);
      });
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

  void _showFilterSheet(
    BuildContext context,
    ThemeData theme,
    AppLocalizations t,
  ) {
    String draftSortBy = _sortBy;
    String draftDifficulty = _filterDifficulty;
    String draftTime = _filterTime;
    String draftPantryMatch = _filterPantryMatch;
    String draftDietary = _filterDietary;
    bool draftAllergens = _filterAllergens;

    AppBottomSheet.show(
      context: context,
      title: t.filterRecipes,
      child: StatefulBuilder(
        builder: (context, setModalState) {
          final sortOptions = [
            ('newest', t.newest),
            ('popular', t.popular),
            ('quickest', t.sortQuickest),
            ('rating', t.sortRating),
            ('pantry', t.sortPantryMatch),
          ];

          final difficultyOptions = [
            ('All', t.filterAll),
            ('Easy', t.filterEasy),
            ('Medium', t.filterMedium),
            ('Hard', t.filterHard),
          ];

          final timeOptions = [
            ('Any', t.filterAnyTime),
            ('15', t.filterUnder15m),
            ('30', t.filterUnder30m),
            ('60', t.filterUnder60m),
          ];

          final pantryOptions = [
            ('All', t.filterAllRecipes),
            ('Ready', t.filterReadyToCook),
            ('Max2', t.filterMax2Missing),
          ];

          final dietaryOptions = [
            ('All', t.filterAll),
            ('Halal', t.filterHalal),
            ('Vegetarian', t.filterVegetarian),
            ('Vegan', t.filterVegan),
            ('Gluten-Free', t.filterGlutenFree),
          ];

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                // Sort By
                Text(
                  t.sortBy,
                  style: AppTypography.subheadlineEmphasized,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: sortOptions.map((opt) {
                    return SleraFilterChip(
                      label: opt.$2,
                      selected: draftSortBy == opt.$1,
                      onSelected: () =>
                          setModalState(() => draftSortBy = opt.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),

                // Difficulty Filter
                Text(
                  t.filterDifficulty,
                  style: AppTypography.subheadlineEmphasized,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: difficultyOptions.map((opt) {
                    return SleraFilterChip(
                      label: opt.$2,
                      selected: draftDifficulty == opt.$1,
                      onSelected: () =>
                          setModalState(() => draftDifficulty = opt.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),

                // Cooking Time Filter
                Text(
                  t.filterMaxCookingTime,
                  style: AppTypography.subheadlineEmphasized,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: timeOptions.map((opt) {
                    return SleraFilterChip(
                      label: opt.$2,
                      selected: draftTime == opt.$1,
                      onSelected: () => setModalState(() => draftTime = opt.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),

                // Pantry Match Filter
                Text(
                  t.filterPantryMatch,
                  style: AppTypography.subheadlineEmphasized,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: pantryOptions.map((opt) {
                    return SleraFilterChip(
                      label: opt.$2,
                      selected: draftPantryMatch == opt.$1,
                      onSelected: () =>
                          setModalState(() => draftPantryMatch = opt.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),

                // Dietary Filter
                Text(
                  t.filterDietary,
                  style: AppTypography.subheadlineEmphasized,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: dietaryOptions.map((opt) {
                    return SleraFilterChip(
                      label: opt.$2,
                      selected: draftDietary == opt.$1,
                      onSelected: () =>
                          setModalState(() => draftDietary = opt.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),

                // Allergen Warning Filter
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    t.filterHideAllergens,
                    style: AppTypography.subheadlineEmphasized,
                  ),
                  value: draftAllergens,
                  onChanged: (v) => setModalState(() => draftAllergens = v),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Apply & Reset Buttons
                Row(
                  children: [
                    Expanded(
                      child: SleraButton.outlined(
                        label: t.filterReset,
                        width: double.infinity,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setModalState(() {
                            draftSortBy = 'newest';
                            draftDifficulty = 'All';
                            draftTime = 'Any';
                            draftPantryMatch = 'All';
                            draftDietary = 'All';
                            draftAllergens = false;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: SleraButton.filled(
                        label: t.filterApply,
                        width: double.infinity,
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          setState(() {
                            _sortBy = draftSortBy;
                            _filterDifficulty = draftDifficulty;
                            _filterTime = draftTime;
                            _filterPantryMatch = draftPantryMatch;
                            _filterDietary = draftDietary;
                            _filterAllergens = draftAllergens;
                          });
                          Navigator.pop(context);
                          _loadMoreRecipes(clear: true);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
      ),
    );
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

  void _syncBitesTabController(bool showBites) {
    if (_showBitesTab == showBites) return;
    _showBitesTab = showBites;
    final nextLength = showBites ? 4 : 3;
    final nextIndex = _tabController.index.clamp(0, nextLength - 1);
    _tabController.dispose();
    _tabController = TabController(
      length: nextLength,
      initialIndex: nextIndex,
      vsync: this,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final showBites = ref.watch(
      isFeatureGloballyEnabledProvider(AppFeature.bitesVideoFeed),
    );
    _syncBitesTabController(showBites);
    final profilesAsync = ref.watch(userProfilesProvider);
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final user = ref.watch(authStateProvider).value;
    final tier = user?.subscriptionTier ?? SubscriptionTier.free;
    final searchSidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      MediaQuery.sizeOf(context).width,
      compactPadding: AppSpacing.screenPadding,
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: NestedScrollView(
        controller: _nestedScrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 2.0,
            leading: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs),
              child: SleraBackButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(RouteNames.home);
                  }
                },
              ),
            ),
            title: Text(t.searchTitle, style: AppTypography.title3Emphasized),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(
              top: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: _boundedSearchRow(
                context,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: searchSidePadding,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: AppSearchBar(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              hintText: t.searchRecipes,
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
                                  const Duration(milliseconds: 200),
                                  () {
                                    if (mounted) {
                                      setState(() {
                                        _query = value;
                                        _isDebouncing = false;
                                      });
                                      _loadMoreRecipes(
                                        clear: true,
                                      );
                                    }
                                  },
                                );
                              },
                              onSubmitted: (value) {
                                final trimmed = value.trim();
                                if (trimmed.isNotEmpty) {
                                  ref
                                      .read(
                                        searchHistoryProvider(
                                          SearchScope.explore,
                                        ).notifier,
                                      )
                                      .addQuery(trimmed);
                                }
                                _searchFocusNode.unfocus();
                                setState(() {
                                  _query = value;
                                  _isSearchFocused = false;
                                  _isDebouncing = false;
                                });
                                _loadMoreRecipes(clear: true);
                              },
                              onClear: () {
                                _searchDebounce?.cancel();
                                setState(() {
                                  _query = '';
                                  _isDebouncing = false;
                                });
                                _loadMoreRecipes(clear: true);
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
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          SleraIconButton.tonal(
                            appIcon: AppIcons.filter,
                            onPressed: () => _showFilterSheet(context, theme, t),
                            tooltip: t.filtersTooltip,
                            hasBadge: _hasServerFilters || _hasActiveClientFilters,
                          ),
                        ],
                      ),
                    ),
                    if (_isSearchFocused) ...[
                      const SizedBox(height: AppSpacing.sm),
                      SearchSuggestionsView(
                        scope: SearchScope.explore,
                        region: personalization.region,
                        query: _searchController.text,
                        padding: EdgeInsets.symmetric(
                          horizontal: searchSidePadding,
                        ),
                        onSelect: (selected) {
                          _searchController.text = selected;
                          _searchDebounce?.cancel();
                          _searchFocusNode.unfocus();
                          ref
                              .read(
                                searchHistoryProvider(
                                  SearchScope.explore,
                                ).notifier,
                              )
                              .addQuery(selected);
                          setState(() {
                            _query = selected;
                            _isSearchFocused = false;
                            _isDebouncing = false;
                          });
                          _loadMoreRecipes(clear: true);
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: searchSidePadding,
                      ),
                      child: Row(
                        children: [
                          SleraFilterChip(
                            label: t.newest,
                            selected: _sortBy == 'newest',
                            onSelected: () =>
                                setState(() => _sortBy = 'newest'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          SleraFilterChip(
                            label: t.popular,
                            selected: _sortBy == 'popular',
                            onSelected: () =>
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
                              child: SleraFilterChip(
                                label: label,
                                selected: _selectedTags.contains(tag),
                                onSelected: () {
                                  setState(() {
                                    if (_selectedTags.contains(tag)) {
                                      _selectedTags.remove(tag);
                                    } else {
                                      _selectedTags.add(tag);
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
            delegate: SliverSleraTabBarDelegate(
              tabController: _tabController,
              isScrollable: false,
              items: [
                SleraTabItem(
                  value: 0,
                  label: t.tabRecipes,
                  iconPair: AppIcons.recipes,
                ),
                if (showBites)
                  SleraTabItem(
                    value: 1,
                    label: t.bites,
                    iconPair: AppIcons.video,
                  ),
                SleraTabItem(
                  value: showBites ? 2 : 1,
                  label: t.collections,
                  iconPair: AppIcons.bookmark,
                ),
                SleraTabItem(
                  value: showBites ? 3 : 2,
                  label: t.tabAccounts,
                  iconPair: AppIcons.people,
                ),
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
                ref
                    .read(
                      searchHistoryProvider(SearchScope.explore).notifier,
                    )
                    .addQuery(tag);
                setState(() => _query = tag);
                _loadMoreRecipes(clear: true);
              },
              t: t,
              tier: tier,
            ),
            if (showBites) _BitesTabBody(query: _query, t: t),
            _CollectionsTabBody(query: _query, t: t),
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
            child: AppEmptyState.initial(
              iconPair: AppIcons.people,
              title: t.searchCreatorsInitialTitle,
              message: t.searchCreatorsInitialMessage,
            ),
          );
        }
        final users = filter(profiles);
        if (users.isEmpty) {
          return _searchMessageShell(
            child: AppEmptyState.searchEmpty(
              query: trimmed,
              title: t.noSearchResultsForQuery(trimmed),
              message: t.noSearchResultsHint,
              iconPair: AppIcons.personRemove,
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
    required this.tier,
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
  final SubscriptionTier tier;

  @override
  Widget build(BuildContext context) {
    final trimmed = query.trim();
    if (trimmed.isEmpty && recipes.isEmpty && !isLoading) {
      return _searchMessageShell(
        child: AppEmptyState.initial(
          iconPair: AppIcons.aiSparkles,
          title: t.searchLoadedRecipes,
          message: t.searchRecipesEngage,
        ),
      );
    }

    if (error != null && !hasBaseList) {
      return _searchMessageShell(
        child: AppEmptyState.error(
          title: t.couldNotLoadRecipes,
          message: errorMessage,
          action: SleraButton.outlined(label: t.tryAgain, onPressed: onRetry),
        ),
      );
    }

    if (recipes.isEmpty && !isLoading) {
      return _searchMessageShell(
        child: AppEmptyState.searchEmpty(
          query: trimmed,
          title: t.noRecipesFound,
          message: t.tryAnotherSearchOrAddRecipe,
        ),
      );
    }

    final showInlineError = error != null && hasBaseList && !isLoading;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = SleraBreakpoints.gridColumnsForWidth(
          constraints.maxWidth,
          minTileWidth: 360,
          maxColumns: 3,
        );
        final itemCount =
            recipes.length +
            (isLoading ? 1 : 0) +
            (showInlineError ? 1 : 0);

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
          action: SleraButton.outlined(label: t.tryAgain, onPressed: onRetry),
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
      icon: AppIcon(
        AppIcons.ellipsisVertical,
        color: AppThemeExtension.of(context).textSecondary,
        size: AppIconSize.control,
      ),
      onSelected: (value) {
        if (value == 'save') {
          social.toggleSave(recipe.id, recipe.isSavedByMe);
        } else if (value == 'schedule') {
          MealPlanSchedulingSheet.show(
            context: context,
            recipeId: recipe.id,
            recipeTitle: recipe.title,
            defaultServings: recipe.servings,
          ).then((result) {
            if (result != null) {
              social.togglePlan(
                recipe.id,
                false,
                type: result.type,
                plannedFor: result.plannedFor,
                servings: result.servings,
                leftoversPlanned: result.leftoversPlanned,
                leftoverServings: result.leftoverServings,
              );
            }
          });
        } else {
          social.togglePlan(recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        SleraPopupMenuItem(
          value: 'save',
          text: recipe.isSavedByMe ? t.removedFromSaved : t.saveToCollection,
          svgAsset: recipe.isSavedByMe
              ? SleraIcons.bookmarkFill
              : SleraIcons.bookmark,
          color: recipe.isSavedByMe ? theme.colorScheme.primary : null,
        ),
        const PopupMenuDivider(),
        SleraPopupMenuItem(
          value: 'cooking',
          text: t.activeCooking,
          svgAsset: SleraIcons.flame,
          color: AppColors.error,
        ),
        SleraPopupMenuItem(
          value: 'asap',
          text: t.cookAsap,
          svgAsset: SleraIcons.timer,
          color: AppColors.warning,
        ),
        SleraPopupMenuItem(
          value: 'planned',
          text: t.quickPlan,
          svgAsset: SleraIcons.calendar_schedule,
          color: theme.colorScheme.primary,
        ),
        SleraPopupMenuItem(
          value: 'schedule',
          text: t.scheduleMeal,
          svgAsset: SleraIcons.calendar,
          color: theme.colorScheme.secondary,
        ),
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                profile.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 4),
            UserTierBadge(tier: profile.subscriptionTier, size: 16),
          ],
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
        trailing: AppIcon(
          AppIcons.forward,
          size: AppIconSize.inline,
          color: AppThemeExtension.of(context).textTertiary,
        ),
      ),
    );
  }
}

class _BitesTabBody extends ConsumerWidget {
  const _BitesTabBody({required this.query, required this.t});

  final String query;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bitesAsync = ref.watch(videoPostsProvider);
    final theme = Theme.of(context);

    return bitesAsync.when(
      data: (bites) {
        final q = query.trim().toLowerCase();
        final filtered = bites.where((b) {
          return q.isEmpty ||
              b.title.toLowerCase().contains(q) ||
              b.caption.toLowerCase().contains(q) ||
              b.creatorName.toLowerCase().contains(q) ||
              b.category.toLowerCase().contains(q) ||
              (b.recipeTitle?.toLowerCase().contains(q) ?? false);
        }).toList();

        if (filtered.isEmpty) {
          if (q.isEmpty) {
            return Center(
              child: AppEmptyState.initial(
                iconPair: AppIcons.play,
                title: t.searchBitesInitialTitle,
                message: t.searchBitesInitialMessage,
              ),
            );
          }
          return Center(
            child: AppEmptyState.searchEmpty(
              query: query.trim(),
              title: t.noSleraBitesFound,
              message: t.noSearchResultsHint,
              iconPair: AppIcons.play,
            ),
          );
        }

        final padding = SleraBreakpoints.contentSidePaddingForWidth(
          MediaQuery.sizeOf(context).width,
          compactPadding: AppSpacing.screenPadding,
        );

        return GridView.builder(
          padding: EdgeInsets.fromLTRB(
            padding,
            AppSpacing.md,
            padding,
            FloatingNavBar.totalHeight(context),
          ),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.65,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final bite = filtered[index];
            final originalIndex = bites.indexOf(bite);

            return GestureDetector(
              onTap: () {
                context.push(
                  RouteNames.videoFeed,
                  extra: {
                    'biteId': bite.id,
                    'initialIndex': originalIndex,
                  },
                );
              },
              child: ClipRRect(
                borderRadius: AppRadius.cardRadius,
                child: Container(
                  color: theme.cardColor,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (bite.thumbnail.trim().isNotEmpty)
                        Image.network(
                          bite.thumbnail.trim(),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: theme.cardColor,
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.transparent,
                              AppColors.overlayDark,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      const Center(
                        child: AppIcon(
                          AppIcons.play,
                          selected: true,
                          color: AppColors.textOnDark,
                          size: AppIconSize.hero,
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
                              '@${bite.creatorName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: AppColors.textOnDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              bite.caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption2.copyWith(
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(
        child: AppEmptyState.error(
          title: t.couldNotLoadBites,
          message: e.toString(),
        ),
      ),
    );
  }
}

class _CollectionsTabBody extends ConsumerWidget {
  const _CollectionsTabBody({required this.query, required this.t});

  final String query;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collectionsAsync = ref.watch(allPublicCollectionsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return collectionsAsync.when(
      loading: () =>
          _searchMessageShell(child: AppleLoadingOverlay(message: t.loading)),
      error: (e, _) => _searchMessageShell(
        child: AppEmptyState.error(
          title: t.errorSomethingWentWrong,
          message: e.toString(),
        ),
      ),
      data: (collections) {
        final q = query.trim().toLowerCase();
        final filtered = collections.where((c) {
          if (q.isEmpty) return true;
          return c.title.toLowerCase().contains(q) ||
              (c.description?.toLowerCase().contains(q) ?? false);
        }).toList();

        if (filtered.isEmpty) {
          if (q.isEmpty) {
            return _searchMessageShell(
              child: AppEmptyState.initial(
                iconPair: AppIcons.bookmark,
                title: t.searchCollectionsInitialTitle,
                message: t.searchCollectionsInitialMessage,
              ),
            );
          }
          return _searchMessageShell(
            child: AppEmptyState.searchEmpty(
              query: query.trim(),
              title: t.noPublicCollectionsFound,
              message: t.noSearchResultsHint,
              iconPair: AppIcons.bookmark,
            ),
          );
        }

        final padding = SleraBreakpoints.contentSidePaddingForWidth(
          MediaQuery.sizeOf(context).width,
          compactPadding: AppSpacing.screenPadding,
        );

        return GridView.builder(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            padding,
            AppSpacing.md,
            padding,
            FloatingNavBar.totalHeight(context) + AppSpacing.xl,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: SleraBreakpoints.gridColumnsForWidth(
              MediaQuery.sizeOf(context).width,
              minTileWidth: 160,
              maxColumns: 4,
            ),
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.85,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final collection = filtered[index];
            final hasCover = collection.coverImageUrl != null &&
                collection.coverImageUrl!.isNotEmpty;

            return SleraCard.elevated(
              borderRadius: AppRadius.card,
              padding: EdgeInsets.zero,
              onTap: () {
                context.push(RouteNames.collectionDetailPath(collection.id));
              },
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.card),
                        ),
                        child: Container(
                          width: double.infinity,
                          color: isDark
                              ? AppColors.surfaceAltDark
                              : AppColors.surfaceAlt,
                          child: hasCover
                              ? Image.network(
                                  collection.coverImageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Center(
                                    child: AppIcon(
                                      AppIcons.bookmark,
                                      size: 36,
                                      color: AppThemeExtension.of(context).primaryText,
                                    ),
                                  ),
                                )
                              : Center(
                                  child: AppIcon(
                                    AppIcons.bookmark,
                                    size: 36,
                                    color: AppThemeExtension.of(context).primaryText,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            collection.title,
                            style: AppTypography.subheadlineEmphasized.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${collection.recipeCount} ${t.tabRecipes}',
                            style: AppTypography.caption1.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            );
          },
        );
      },
    );
  }
}

