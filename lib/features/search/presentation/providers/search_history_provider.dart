import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../domain/entities/search_history_entry.dart';
import '../../domain/services/search_history_service.dart';
import '../../domain/services/search_recommendation_service.dart';

/// Singleton provider for the search history service.
final searchHistoryServiceProvider = Provider<SearchHistoryService>((ref) {
  return SearchHistoryService();
});

/// Singleton provider for search recommendations and autofill.
final searchRecommendationServiceProvider =
    Provider<SearchRecommendationService>((ref) {
      final historyService = ref.watch(searchHistoryServiceProvider);
      return SearchRecommendationService(historyService);
    });

/// StateNotifier for scoped search history.
class SearchHistoryNotifier extends StateNotifier<List<String>> {
  SearchHistoryNotifier(this._service, this._scope)
      : super(_service.getHistory(_scope));

  final SearchHistoryService _service;
  final SearchScope _scope;

  Future<void> addQuery(String query) async {
    await _service.addQuery(_scope, query);
    state = _service.getHistory(_scope);
  }

  Future<void> removeQuery(String query) async {
    await _service.removeQuery(_scope, query);
    state = _service.getHistory(_scope);
  }

  Future<void> clearHistory() async {
    await _service.clearHistory(_scope);
    state = const [];
  }
}

/// Provides the reactive list of search history strings for a given [SearchScope].
final searchHistoryProvider =
    StateNotifierProvider.family<SearchHistoryNotifier, List<String>, SearchScope>((
      ref,
      scope,
    ) {
      final service = ref.watch(searchHistoryServiceProvider);
      return SearchHistoryNotifier(service, scope);
    });

/// Parameter object for suggestions query.
class SearchSuggestionsParams {
  const SearchSuggestionsParams({
    required this.scope,
    required this.query,
    this.region,
    this.cuisinePreferences,
    this.limit = 8,
  });

  final SearchScope scope;
  final String query;
  final String? region;
  final List<String>? cuisinePreferences;
  final int limit;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchSuggestionsParams &&
          runtimeType == other.runtimeType &&
          scope == other.scope &&
          query == other.query &&
          region == other.region &&
          listEquals(cuisinePreferences, other.cuisinePreferences) &&
          limit == other.limit;

  @override
  int get hashCode => Object.hash(
        scope,
        query,
        region,
        Object.hashAll(cuisinePreferences ?? const []),
        limit,
      );
}

/// Computes active search suggestions (history + autofill recommendations) for a scope.
final searchSuggestionsProvider = Provider.family<
  List<SearchSuggestion>,
  SearchSuggestionsParams
>((ref, params) {
  // Watch history for this scope so suggestions refresh immediately when history changes
  ref.watch(searchHistoryProvider(params.scope));
  final recommendationService = ref.watch(searchRecommendationServiceProvider);

  return recommendationService.getSuggestions(
    scope: params.scope,
    query: params.query,
    region: params.region,
    cuisinePreferences: params.cuisinePreferences,
    limit: params.limit,
  );
});
