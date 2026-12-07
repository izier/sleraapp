import 'dart:async';
import 'dart:math' as math;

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
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../collections/presentation/providers/collections_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../recipe/data/services/public_recipe_discovery_helpers.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../social/presentation/providers/social_actions_provider.dart'
    show
        RecipeSocialOverridesNotifier,
        recipeSocialOverridesProvider,
        socialActionsProvider,
        userSavedRecipeIdsProvider;
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import '../../domain/entities/search_history_entry.dart';
import '../providers/search_history_provider.dart';
import '../widgets/search_suggestions_view.dart';

const _recipePageSize = publicRecipeSearchPageSize;

typedef SearchRecipesLoader =
    Future<List<Recipe>> Function({
      required String query,
      required Set<String> selectedTags,
    });

/// Optional Riverpod-injected recipe loader used when overriding search data
/// sources without touching Firestore directly.
final searchRecipesLoaderProvider = Provider<SearchRecipesLoader?>(
  (ref) => null,
);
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
  final viewportWidth = MediaQuery.sizeOf(context).width;
  final isDesktop = SleraBreakpoints.isDesktop(viewportWidth);
  final side = SleraBreakpoints.contentSidePaddingForWidth(
    viewportWidth,
    compactPadding: AppSpacing.groupedPadding,
  );
  final bottomInset = isDesktop
      ? AppSpacing.xxl
      : FloatingNavBar.totalHeight(context) + bottom;
  return EdgeInsets.fromLTRB(
    side,
    top,
    side,
    bottomInset + MediaQuery.viewInsetsOf(context).bottom,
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
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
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
  var _recipesVersion = 0;
  Object? _recipeError;

  int? _cachedFilterRecipesVersion;
  String? _cachedFilterQuery;
  String? _cachedTagsKey;
  String? _cachedDifficulty;
  String? _cachedTime;
  String? _cachedPantryMatch;
  String? _cachedDietary;
  bool? _cachedAllergens;
  String? _cachedSortBy;
  PantryMatchIndex? _cachedSearchPantryIndex;
  UserPersonalization? _cachedSearchPersonalization;
  List<Recipe>? _cachedFilteredRecipes;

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
    _tabController = TabController(
      length: 3,
      vsync: this,
    );
    _searchFocusNode.addListener(_onSearchFocusChange);

    // Handle initial tag or search query from query params
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final params = GoRouterState.of(context).uri.queryParameters;
        final tag = params['tag']?.trim();
        final initialQuery = params['q']?.trim();
        if ((tag != null && tag.isNotEmpty) ||
            (initialQuery != null && initialQuery.isNotEmpty)) {
          setState(() {
            if (tag != null && tag.isNotEmpty) {
              _selectedTags.add(tag);
            }
            if (initialQuery != null && initialQuery.isNotEmpty) {
              _searchController.text = initialQuery;
              _query = initialQuery;
            }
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
    super.dispose();
  }

  void _onSearchFocusChange() {
    if (mounted) {
      setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
    }
  }

  Future<void> _loadMoreRecipes({bool clear = false}) async {
    if (_recipeLoading || (!_recipeHasMore && !clear)) return;
    setState(() {
      if (clear) {
        _recipes.clear();
        _authorProfiles.clear();
        _recipesVersion++;
        _lastRecipeDoc = null;
        _recipeHasMore = true;
        _usingRecipeFallback = false;
      }
      _recipeLoading = true;
      _recipeError = null;
    });
    try {
      final injectedLoader = ref.read(searchRecipesLoaderProvider);
      if (injectedLoader != null) {
        final loaded = await injectedLoader(
          query: _query,
          selectedTags: _selectedTags,
        );
        if (!mounted) return;
        setState(() {
          _recipes
            ..clear()
            ..addAll(loaded);
          _recipesVersion++;
          _recipeHasMore = false;
          _usingRecipeFallback = false;
        });
        return;
      }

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
      final userId = ref.read(currentUserIdProvider);
      final privateDocs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      if (clear && userId != null && userId.isNotEmpty) {
        try {
          final privateSnap = await FirebaseFirestore.instance
              .collection('recipes')
              .where('authorId', isEqualTo: userId)
              .where('visibility', isEqualTo: 'private')
              .limit(30)
              .get();
          privateDocs.addAll(privateSnap.docs);
        } catch (_) {}
      }
      final parsedBatch = [
        ...snapshot.docs,
        ...privateDocs,
      ]
          .map(
            (doc) => RecipeModel.fromMap(
              doc.id,
              doc.data(),
              currentUserId: userId,
            ),
          )
          .toList();
      parsedBatch.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final results = await Future.wait<Object>([
        RecipeSocialStateHydrator.hydrateAll(
          recipes: parsedBatch,
          userId: userId,
        ),
        _fetchMissingAuthorProfilesSafely(parsedBatch),
      ]);
      final batch = results[0] as List<Recipe>;
      final authorProfiles = results[1] as Map<String, UserProfile>;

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
        _recipesVersion++;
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

  List<Recipe> _filteredRecipes(
    UserPersonalization personalization,
    PantryMatchIndex pantryIndex,
  ) {
    final q = _query.trim().toLowerCase();
    final tagsKey = _selectedTags.isEmpty
        ? ''
        : (_selectedTags.toList()..sort()).join('\u0000');

    final cached = _cachedFilteredRecipes;
    if (cached != null &&
        _cachedFilterRecipesVersion == _recipesVersion &&
        _cachedFilterQuery == q &&
        _cachedTagsKey == tagsKey &&
        _cachedDifficulty == _filterDifficulty &&
        _cachedTime == _filterTime &&
        _cachedPantryMatch == _filterPantryMatch &&
        _cachedDietary == _filterDietary &&
        _cachedAllergens == _filterAllergens &&
        _cachedSortBy == _sortBy &&
        identical(_cachedSearchPantryIndex, pantryIndex) &&
        identical(_cachedSearchPersonalization, personalization)) {
      return cached;
    }

    const matcher = RecipePantryMatcher();
    final diff = _filterDifficulty != 'All' ? _filterDifficulty.toLowerCase() : '';
    final maxMinutes = _filterTime != 'Any' ? (int.tryParse(_filterTime) ?? 999) : -1;
    final diet = _filterDietary != 'All' ? _filterDietary.toLowerCase() : '';
    final needTimerPrecompute = _sortBy == 'quickest';
    final needPantryMissingPrecompute = _sortBy == 'pantry';
    final needScorePrecompute = _sortBy == 'newest' &&
        (q.isNotEmpty ||
            personalization.cuisinePreferences.isNotEmpty ||
            personalization.dietaryPreferences.isNotEmpty);

    final timerSecondsById = needTimerPrecompute ? <String, int>{} : null;
    final missingById = needPantryMissingPrecompute ? <String, int>{} : null;
    final scoreById = needScorePrecompute ? <String, double>{} : null;

    var filtered = <Recipe>[];
    for (final recipe in _recipes) {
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
      if (!matchesQuery) continue;

      if (_selectedTags.isNotEmpty) {
        final matchesTags = _selectedTags.every(
          (t) => recipe.tags.any(
            (rt) => rt.toLowerCase().contains(t.toLowerCase()),
          ),
        );
        if (!matchesTags) continue;
      }

      if (diff.isNotEmpty) {
        final matchesDifficulty =
            recipe.tags.any((t) => t.toLowerCase() == diff) ||
            title.contains(diff) ||
            desc.contains(diff);
        if (!matchesDifficulty) continue;
      }

      int? computedTimerSeconds;
      if (maxMinutes >= 0 || needTimerPrecompute) {
        computedTimerSeconds = recipe.steps.fold<int>(
          0,
          (total, step) => total + step.timers.fold(0, (s, t) => s + t),
        );
        if (maxMinutes >= 0 && (computedTimerSeconds / 60) > maxMinutes) {
          continue;
        }
      }

      int? computedMissing;
      if (_filterPantryMatch != 'All' || needPantryMissingPrecompute) {
        computedMissing = matcher.countMissingWithIndex(recipe, pantryIndex);
        if (_filterPantryMatch == 'Ready' && computedMissing != 0) continue;
        if (_filterPantryMatch == 'Max2' && computedMissing > 2) continue;
      }

      if (diet.isNotEmpty) {
        final matchesDiet = recipe.tags.any((t) => t.toLowerCase() == diet) ||
            title.contains(diet) ||
            desc.contains(diet);
        if (!matchesDiet) continue;
      }

      if (_filterAllergens && personalization.allergies.isNotEmpty) {
        final haystack =
            '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'
                .toLowerCase();
        final normalizedHaystack = AllergenDictionary.normalizeHaystack(
          haystack,
        );
        var hasAllergen = false;
        for (final allergy in personalization.allergies) {
          if (AllergenDictionary.matchesAllergyNormalized(
            allergy,
            normalizedHaystack,
          )) {
            hasAllergen = true;
            break;
          }
        }
        if (hasAllergen) continue;
      }

      filtered.add(recipe);
      if (timerSecondsById != null && computedTimerSeconds != null) {
        timerSecondsById[recipe.id] = computedTimerSeconds;
      }
      if (missingById != null && computedMissing != null) {
        missingById[recipe.id] = computedMissing;
      }
      if (scoreById != null) {
        scoreById[recipe.id] = _recipeScore(recipe, q, personalization);
      }
    }

    if (_sortBy == 'popular') {
      filtered.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    } else if (timerSecondsById != null) {
      filtered.sort(
        (a, b) => (timerSecondsById[a.id] ?? 0).compareTo(
          timerSecondsById[b.id] ?? 0,
        ),
      );
    } else if (_sortBy == 'rating') {
      filtered.sort((a, b) => b.ratingAverage.compareTo(a.ratingAverage));
    } else if (missingById != null) {
      filtered.sort(
        (a, b) => (missingById[a.id] ?? 0).compareTo(missingById[b.id] ?? 0),
      );
    } else if (scoreById != null) {
      filtered.sort((a, b) {
        final score = (scoreById[b.id] ?? 0.0).compareTo(
          scoreById[a.id] ?? 0.0,
        );
        if (score != 0) return score;
        return b.createdAt.compareTo(a.createdAt);
      });
    } else {
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    _cachedFilterRecipesVersion = _recipesVersion;
    _cachedFilterQuery = q;
    _cachedTagsKey = tagsKey;
    _cachedDifficulty = _filterDifficulty;
    _cachedTime = _filterTime;
    _cachedPantryMatch = _filterPantryMatch;
    _cachedDietary = _filterDietary;
    _cachedAllergens = _filterAllergens;
    _cachedSortBy = _sortBy;
    _cachedSearchPantryIndex = pantryIndex;
    _cachedSearchPersonalization = personalization;
    _cachedFilteredRecipes = filtered;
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
                SleraGroupedSection(
                  children: [
                    SleraListTile(
                      leadingIcon: AppIcons.shieldCheck,
                      leadingTone: AppThemeExtension.of(context).warningText,
                      title: t.filterHideAllergens,
                      onTap: () =>
                          setModalState(() => draftAllergens = !draftAllergens),
                      trailing: Switch.adaptive(
                        value: draftAllergens,
                        onChanged: (v) =>
                            setModalState(() => draftAllergens = v),
                      ),
                    ),
                  ],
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
    final profilesAsync = ref.watch(userProfilesProvider);
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final pantryIndex = ref.watch(pantryMatchIndexProvider);
    final tier = ref.watch(
      authStateProvider.select(
        (s) => s.asData?.value?.subscriptionTier ?? SubscriptionTier.free,
      ),
    );
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = SleraBreakpoints.isDesktop(viewportWidth);
    final searchSidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      viewportWidth,
      compactPadding: AppSpacing.screenPadding,
    );

    final searchBarWidget = AppSearchBar(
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
              _loadMoreRecipes(clear: true);
            }
          },
        );
      },
      onSubmitted: (value) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty) {
          ref
              .read(searchHistoryProvider(SearchScope.explore).notifier)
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
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: SizedBox(
              width: 16,
              height: 16,
              child: AppleSmallLoadingIndicator(),
            ),
          ),
      ],
    );

    final filterButtonWidget = SleraIconButton.tonal(
      appIcon: AppIcons.filter,
      onPressed: () => _showFilterSheet(context, theme, t),
      tooltip: t.filtersTooltip,
      hasBadge: _hasServerFilters || _hasActiveClientFilters,
    );

    final sortAndTagChips = <Widget>[
      SleraFilterChip(
        label: t.newest,
        selected: _sortBy == 'newest',
        onSelected: () => setState(() => _sortBy = 'newest'),
      ),
      SleraFilterChip(
        label: t.popular,
        selected: _sortBy == 'popular',
        onSelected: () => setState(() => _sortBy = 'popular'),
      ),
      Container(width: 1, height: 24, color: ext.dividerColor),
      ..._searchTagFilters.map((tag) {
        final label = TagTranslator.translate(
          tag,
          Localizations.localeOf(context).languageCode,
        );
        return SleraFilterChip(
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
        );
      }),
    ];

    final nestedScrollView = NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        if (!isDesktop) ...[
          SliverAppBar.large(
            pinned: true,
            backgroundColor: ext.bgColor,
            surfaceTintColor: AppColors.transparent,
            scrolledUnderElevation: 0,
            leadingWidth: SleraBackButton.appBarLeadingWidth,
            leading: SleraBackButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(RouteNames.home);
                }
              },
            ),
            title: Text(t.searchTitle),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(
              top: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: searchSidePadding,
                      ),
                      child: Row(
                        children: [
                          Expanded(child: searchBarWidget),
                          const SizedBox(width: AppSpacing.sm),
                          filterButtonWidget,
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
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: searchSidePadding,
                      ),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: sortAndTagChips,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ] else
          SliverToBoxAdapter(
            child: AdaptiveContentWidth(
              maxWidth: SleraBreakpoints.searchExploreMaxWidth,
              padding: EdgeInsets.fromLTRB(
                searchSidePadding,
                AppSpacing.md,
                searchSidePadding,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (Navigator.of(context).canPop()) ...[
                        SleraBackButton(
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(RouteNames.home);
                            }
                          },
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Text(
                        t.searchTitle,
                        style: AppTypography.title2Emphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            const gap = AppSpacing.sm;
                            const filterWidth = AppSpacing.hitTarget;
                            final barWidth = math.max(
                              0.0,
                              math.min(
                                SleraBreakpoints.searchBarMaxWidth,
                                constraints.maxWidth - filterWidth - gap,
                              ),
                            );
                            return Align(
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: barWidth,
                                    child: searchBarWidget,
                                  ),
                                  const SizedBox(width: gap),
                                  filterButtonWidget,
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_isSearchFocused) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.center,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: SleraBreakpoints.searchBarMaxWidth,
                        ),
                        child: SearchSuggestionsView(
                          scope: SearchScope.explore,
                          region: personalization.region,
                          query: _searchController.text,
                          padding: EdgeInsets.zero,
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
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Align(
                    alignment: Alignment.center,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: sortAndTagChips,
                    ),
                  ),
                ],
              ),
            ),
          ),
        SliverPersistentHeader(
          pinned: true,
          delegate: SliverSleraTabBarDelegate(
            tabController: _tabController,
            isScrollable: false,
            maxWidth: isDesktop
                ? SleraBreakpoints.searchExploreMaxWidth
                : null,
            desktopAlignment: Alignment.center,
            padding: isDesktop
                ? EdgeInsets.symmetric(horizontal: searchSidePadding)
                : null,
            items: [
              SleraTabItem(
                value: 0,
                label: t.tabRecipes,
                iconPair: AppIcons.recipes,
              ),
              SleraTabItem(
                value: 1,
                label: t.collections,
                iconPair: AppIcons.bookmark,
              ),
              SleraTabItem(
                value: 2,
                label: isDesktop ? t.personPlural : t.tabAccounts,
                iconPair: AppIcons.people,
              ),
            ],
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollUpdateNotification &&
                  notification.depth == 0 &&
                  notification.metrics.axis == Axis.vertical &&
                  notification.metrics.extentAfter <= 360) {
                _loadMoreRecipes();
              }
              return false;
            },
            child: _RecipesTabBody(
              query: _query,
              recipes: _filteredRecipes(personalization, pantryIndex),
              authorProfiles: _authorProfiles,
              isLoading: _recipeLoading,
              error: _recipeError,
              errorMessage: _recipeErrorMessage(t, _recipeError),
              hasBaseList: _recipes.isNotEmpty,
              onRetry: _loadMoreRecipes,
              onTagTap: (tag) {
                _searchController.text = tag;
                ref
                    .read(searchHistoryProvider(SearchScope.explore).notifier)
                    .addQuery(tag);
                setState(() => _query = tag);
                _loadMoreRecipes(clear: true);
              },
              t: t,
              tier: tier,
            ),
          ),
          _CollectionsTabBody(query: _query, t: t),
          _AccountsTabBody(
            query: _query,
            profilesAsync: profilesAsync,
            filter: _filteredUsers,
            t: t,
          ),
        ],
      ),
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: isDesktop
          ? SafeArea(bottom: false, child: nestedScrollView)
          : nestedScrollView,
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
          _searchMessageShell(child: AppleLoadingView(message: t.loading)),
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
        final isDesktop = SleraBreakpoints.isDesktop(
          MediaQuery.sizeOf(context).width,
        );
        if (isDesktop) {
          final rowCount = (users.length / 2).ceil();
          return AdaptiveContentWidth(
            maxWidth: SleraBreakpoints.searchExploreMaxWidth,
            padding: EdgeInsets.zero,
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: _searchContentPadding(context),
              itemCount: rowCount,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, rowIdx) {
                final leftIdx = rowIdx * 2;
                final rightIdx = leftIdx + 1;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: RepaintBoundary(
                        child: _SearchUserTile(
                          profile: users[leftIdx],
                          onTap: () => context.push(
                            '${RouteNames.search}/user-profile',
                            extra: users[leftIdx],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: rightIdx < users.length
                          ? RepaintBoundary(
                              child: _SearchUserTile(
                                profile: users[rightIdx],
                                onTap: () => context.push(
                                  '${RouteNames.search}/user-profile',
                                  extra: users[rightIdx],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                );
              },
            ),
          );
        }
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: _searchContentPadding(context),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, i) => AdaptiveContentWidth(
            maxWidth: SleraBreakpoints.searchExploreMaxWidth,
            padding: EdgeInsets.zero,
            child: RepaintBoundary(
              child: _SearchUserTile(
                profile: users[i],
                onTap: () => context.push(
                  '${RouteNames.search}/user-profile',
                  extra: users[i],
                ),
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
    final isDesktop = SleraBreakpoints.isDesktop(
      MediaQuery.sizeOf(context).width,
    );

    return AdaptiveContentWidth(
      maxWidth: SleraBreakpoints.searchExploreMaxWidth,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = isDesktop
              ? 3
              : SleraBreakpoints.gridColumnsForWidth(
                  constraints.maxWidth,
                  minTileWidth: 320,
                  maxColumns: 3,
                );
          final hasFooterRow = isLoading || showInlineError;

          if (columns <= 1) {
            final itemCount = recipes.length + (hasFooterRow ? 1 : 0);
            return ListView.separated(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: _searchContentPadding(context),
              itemCount: itemCount,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) => _recipeSearchItem(
                context,
                index,
                showInlineError: showInlineError,
                gridLayout: false,
              ),
            );
          }

          final recipeRows = (recipes.length / columns).ceil();
          final rowCount = recipeRows + (hasFooterRow ? 1 : 0);
          return ListView.separated(
            physics: const BouncingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: _searchContentPadding(context),
            itemCount: rowCount,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, rowIdx) {
              if (hasFooterRow && rowIdx == recipeRows) {
                return _recipeSearchItem(
                  context,
                  recipes.length,
                  showInlineError: showInlineError,
                  gridLayout: false,
                );
              }
              final startIndex = rowIdx * columns;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: startIndex + col < recipes.length
                          ? _recipeSearchItem(
                              context,
                              startIndex + col,
                              showInlineError: showInlineError,
                              gridLayout: isDesktop,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _recipeSearchItem(
    BuildContext context,
    int index, {
    required bool showInlineError,
    required bool gridLayout,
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
        child: AppleLoadingView(
          message: t.loadingRecipes,
          padding: EdgeInsets.zero,
        ),
      );
    }
    final recipe = recipes[index];
    return RecipeCard(
      recipe: recipe,
      gridLayout: gridLayout,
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
    final ext = AppThemeExtension.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final parentId = RecipeSocialOverridesNotifier.parentId(recipe.id);
    final overrideIsSaved = ref.watch(
      recipeSocialOverridesProvider.select((map) => map[parentId]?.isSaved),
    );
    final savedInSet = ref.watch(
      userSavedRecipeIdsProvider.select(
        (asyncIds) => asyncIds.value?.contains(parentId),
      ),
    );
    final isSaved = overrideIsSaved ?? savedInSet ?? recipe.isSavedByMe;

    return SleraIconButton.ghost(
      appIcon: AppIcons.more,
      size: SleraIconButtonSize.small,
      iconColor: ext.textSecondary,
      tooltip: t.menu,
      onPressed: () => AppBottomSheet.showActionMenu(
        context: context,
        items: [
          SleraActionSheetItem(
            title: isSaved ? t.removeFromSaved : t.saveRecipe,
            svgAsset: isSaved ? SleraIcons.bookmarkFill : SleraIcons.bookmark,
            iconColor: isSaved ? ext.primaryText : null,
            onTap: () => social.toggleSave(recipe.id, isSaved),
          ),
          SleraActionSheetItem(
            title: t.activeCooking,
            svgAsset: SleraIcons.flame,
            iconColor: ext.errorText,
            showDividerBefore: true,
            onTap: () => social.togglePlan(recipe.id, false, type: 'cooking'),
          ),
          SleraActionSheetItem(
            title: t.cookAsap,
            svgAsset: SleraIcons.timer,
            iconColor: ext.warningText,
            onTap: () => social.togglePlan(recipe.id, false, type: 'asap'),
          ),
          SleraActionSheetItem(
            title: t.quickPlan,
            svgAsset: SleraIcons.calendar_schedule,
            iconColor: ext.primaryText,
            onTap: () => social.togglePlan(recipe.id, false, type: 'planned'),
          ),
          SleraActionSheetItem(
            title: t.scheduleMeal,
            svgAsset: SleraIcons.calendar,
            iconColor: ext.infoText,
            onTap: () {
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
            },
          ),
        ],
      ),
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
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      borderRadius: AppRadius.card,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            UserAvatar(url: profile.avatarUrl, radius: 24),
            const SizedBox(width: AppSpacing.base),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          profile.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headline.copyWith(
                            color: ext.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      UserTierBadge(tier: profile.subscriptionTier, size: 16),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '@${profile.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ref
                          .watch(followersCountProvider(profile.id))
                          .when(
                            data: (followerCount) => Flexible(
                              child: Text(
                                followerCount == 1
                                    ? t.followerCountOne
                                    : t.followerCountOther(followerCount),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption2Emphasized
                                    .copyWith(color: ext.primaryText),
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                          ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppIcon(
              AppIcons.forward,
              size: AppIconSize.inline,
              color: ext.textTertiary,
            ),
          ],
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
    final ext = AppThemeExtension.of(context);

    return collectionsAsync.when(
      loading: () =>
          _searchMessageShell(child: AppleLoadingView(message: t.loading)),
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

        final isDesktop = SleraBreakpoints.isDesktop(
          MediaQuery.sizeOf(context).width,
        );

        return AdaptiveContentWidth(
          maxWidth: SleraBreakpoints.searchExploreMaxWidth,
          padding: EdgeInsets.zero,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : MediaQuery.sizeOf(context).width;
              final padding = SleraBreakpoints.contentSidePaddingForWidth(
                MediaQuery.sizeOf(context).width,
                compactPadding: AppSpacing.screenPadding,
              );
              final isPhone = SleraBreakpoints.classifyWidth(width).isPhone;
              final crossAxisCount = isDesktop
                  ? 2
                  : (isPhone
                        ? 2
                        : SleraBreakpoints.gridColumnsForWidth(
                            width,
                            minTileWidth: 180,
                            maxColumns: 4,
                          ));

              return GridView.builder(
                physics: const BouncingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  padding,
                  AppSpacing.md,
                  padding,
                  isDesktop
                      ? AppSpacing.xxl
                      : FloatingNavBar.totalHeight(context) + AppSpacing.xl,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisSpacing: AppSpacing.md,
                  childAspectRatio: isDesktop ? 1.25 : 0.85,
                ),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final collection = filtered[index];
                  final hasCover =
                      collection.coverImageUrl != null &&
                      collection.coverImageUrl!.trim().isNotEmpty;

                  return RepaintBoundary(
                    child: SleraCard.elevated(
                      borderRadius: AppRadius.card,
                      padding: EdgeInsets.zero,
                      onTap: () {
                        context.push(
                          RouteNames.collectionDetailPath(collection.id),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              color: ext.surfaceAltColor,
                              child: hasCover
                                  ? RecipeImage(
                                      url: collection.coverImageUrl,
                                      width: double.infinity,
                                      height: double.infinity,
                                      borderRadius: BorderRadius.zero,
                                      fit: BoxFit.cover,
                                    )
                                  : Center(
                                      child: AppIcon(
                                        AppIcons.bookmark,
                                        size: AppIconSize.hero,
                                        color: ext.primaryText,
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
                                  style: AppTypography.subheadlineEmphasized
                                      .copyWith(color: ext.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  '${collection.recipeCount} ${t.tabRecipes}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

