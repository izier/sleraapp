import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../entities/search_history_entry.dart';

/// Service responsible for managing, persisting, and querying search history
/// across all features in Slera.
class SearchHistoryService {
  SearchHistoryService({this.maxEntries = 15, Box? box}) : _injectedBox = box;

  static const String boxName = 'search_history';

  final int maxEntries;
  final Box? _injectedBox;

  // In-memory fallback for tests or when Hive box is not yet opened.
  final Map<String, List<String>> _inMemoryStore = {};

  Box? _getBox() {
    if (_injectedBox != null) return _injectedBox;
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box(boxName);
    }
    return null;
  }

  /// Retrieve the list of past queries for the given [scope], newest first.
  List<String> getHistory(SearchScope scope) {
    final key = scope.name;
    final box = _getBox();
    if (box != null) {
      final raw = box.get(key);
      if (raw is List) {
        return raw.map((e) => e.toString()).toList(growable: false);
      }
      return const [];
    }
    return List<String>.unmodifiable(_inMemoryStore[key] ?? const []);
  }

  /// Add a query to the history of the given [scope].
  ///
  /// Removes duplicate occurrences (case-insensitive), puts the latest query
  /// at the beginning, and limits total items to [maxEntries].
  Future<void> addQuery(SearchScope scope, String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final key = scope.name;
    final current = List<String>.from(getHistory(scope));

    // Remove any case-insensitive existing match
    current.removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase());
    current.insert(0, trimmed);

    if (current.length > maxEntries) {
      current.removeRange(maxEntries, current.length);
    }

    _inMemoryStore[key] = List<String>.from(current);

    final box = _getBox();
    if (box != null) {
      try {
        await box.put(key, current);
      } catch (e) {
        debugPrint('SearchHistoryService: failed to persist history: $e');
      }
    }
  }

  /// Remove a specific query from history.
  Future<void> removeQuery(SearchScope scope, String query) async {
    final key = scope.name;
    final current = List<String>.from(getHistory(scope));
    final normalized = query.trim().toLowerCase();

    current.removeWhere((item) => item.toLowerCase() == normalized);
    _inMemoryStore[key] = List<String>.from(current);

    final box = _getBox();
    if (box != null) {
      try {
        await box.put(key, current);
      } catch (e) {
        debugPrint('SearchHistoryService: failed to persist remove: $e');
      }
    }
  }

  /// Clear all search history for the given [scope].
  Future<void> clearHistory(SearchScope scope) async {
    final key = scope.name;
    _inMemoryStore.remove(key);

    final box = _getBox();
    if (box != null) {
      try {
        await box.delete(key);
      } catch (e) {
        debugPrint('SearchHistoryService: failed to clear history: $e');
      }
    }
  }
}
