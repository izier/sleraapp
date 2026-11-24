import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../plates/domain/entities/plate_post.dart';
import '../../../recipe/domain/entities/recipe.dart';

/// Immutable snapshot of a user's local interaction affinities used to rank
/// Home's mixed For You feed.
class UserFeedAffinitySnapshot {
  const UserFeedAffinitySnapshot({
    this.authorScores = const <String, double>{},
    this.tagScores = const <String, double>{},
    this.recipeInteractions = 0.0,
    this.postInteractions = 0.0,
  });

  final Map<String, double> authorScores;
  final Map<String, double> tagScores;
  final double recipeInteractions;
  final double postInteractions;

  /// Returns a gentle format preference in [-1.0, 1.0]: positive prefers
  /// recipes slightly more; negative prefers posts slightly more.
  double get formatBias {
    final total = recipeInteractions + postInteractions;
    if (total < 4.0) return 0.0;
    return ((recipeInteractions - postInteractions) / total).clamp(-1.0, 1.0);
  }
}

/// Persists lightweight, bounded interaction signals (Likes, Comments, Saves,
/// Reposts, Opens) in Hive with an in-memory fallback when Hive isn't opened.
class UserFeedAffinityService {
  UserFeedAffinityService({Box? box}) : _injectedBox = box;

  static const String boxName = 'slera_feed_affinity';
  static const int _maxAuthors = 100;
  static const int _maxTags = 150;

  static const String _keyAuthors = 'authors';
  static const String _keyTags = 'tags';
  static const String _keyRecipeTotal = 'recipeTotal';
  static const String _keyPostTotal = 'postTotal';

  final Box? _injectedBox;
  final Map<String, double> _memAuthors = <String, double>{};
  final Map<String, double> _memTags = <String, double>{};
  double _memRecipeTotal = 0.0;
  double _memPostTotal = 0.0;

  Box? _getBox() {
    if (_injectedBox != null) return _injectedBox;
    if (Hive.isBoxOpen(boxName)) return Hive.box(boxName);
    return null;
  }

  UserFeedAffinitySnapshot snapshot() {
    final box = _getBox();
    if (box != null) {
      return UserFeedAffinitySnapshot(
        authorScores: _readDoubleMap(box.get(_keyAuthors)),
        tagScores: _readDoubleMap(box.get(_keyTags)),
        recipeInteractions: (box.get(_keyRecipeTotal) as num?)?.toDouble() ?? 0.0,
        postInteractions: (box.get(_keyPostTotal) as num?)?.toDouble() ?? 0.0,
      );
    }
    return UserFeedAffinitySnapshot(
      authorScores: Map<String, double>.unmodifiable(_memAuthors),
      tagScores: Map<String, double>.unmodifiable(_memTags),
      recipeInteractions: _memRecipeTotal,
      postInteractions: _memPostTotal,
    );
  }

  Future<void> recordRecipeInteraction(
    Recipe recipe, {
    required double weight,
  }) async {
    if (weight <= 0) return;
    final tags = <String>{
      for (final t in recipe.tags)
        if (t.trim().isNotEmpty) t.trim().toLowerCase(),
      for (final ing in recipe.ingredients.take(6))
        if (ing.name.trim().isNotEmpty) ing.name.trim().toLowerCase(),
      if (recipe.originRegion != null && recipe.originRegion!.trim().isNotEmpty)
        recipe.originRegion!.trim().toLowerCase(),
    };
    await _record(
      authorId: recipe.authorId,
      tokens: tags,
      weight: weight,
      isRecipe: true,
    );
  }

  Future<void> recordPostInteraction(
    PlatePost post, {
    required double weight,
  }) async {
    if (weight <= 0) return;
    final tokens = <String>{
      if (post.hasAttachedRecipe && post.recipeTitle != null)
        for (final word in post.recipeTitle!.toLowerCase().split(RegExp(r'\s+')))
          if (word.length >= 3) word,
    };
    await _record(
      authorId: post.userId,
      tokens: tokens,
      weight: weight,
      isRecipe: false,
    );
  }

  Future<void> recordTokenInteraction({
    String? authorId,
    Iterable<String> tokens = const [],
    required double weight,
    required bool isRecipe,
  }) async {
    if (weight <= 0) return;
    await _record(
      authorId: authorId ?? '',
      tokens: {
        for (final t in tokens)
          if (t.trim().isNotEmpty) t.trim().toLowerCase(),
      },
      weight: weight,
      isRecipe: isRecipe,
    );
  }

  Future<void> _record({
    required String authorId,
    required Set<String> tokens,
    required double weight,
    required bool isRecipe,
  }) async {
    final current = snapshot();
    final nextAuthors = Map<String, double>.from(current.authorScores);
    final nextTags = Map<String, double>.from(current.tagScores);

    final cleanAuthor = authorId.trim();
    if (cleanAuthor.isNotEmpty) {
      nextAuthors[cleanAuthor] = (nextAuthors[cleanAuthor] ?? 0.0) + weight;
    }
    for (final token in tokens) {
      nextTags[token] = (nextTags[token] ?? 0.0) + weight;
    }

    final prunedAuthors = _pruneTopEntries(nextAuthors, _maxAuthors);
    final prunedTags = _pruneTopEntries(nextTags, _maxTags);
    final nextRecipeTotal =
        current.recipeInteractions + (isRecipe ? weight : 0.0);
    final nextPostTotal = current.postInteractions + (isRecipe ? 0.0 : weight);

    _memAuthors
      ..clear()
      ..addAll(prunedAuthors);
    _memTags
      ..clear()
      ..addAll(prunedTags);
    _memRecipeTotal = nextRecipeTotal;
    _memPostTotal = nextPostTotal;

    final box = _getBox();
    if (box != null) {
      await box.putAll({
        _keyAuthors: prunedAuthors,
        _keyTags: prunedTags,
        _keyRecipeTotal: nextRecipeTotal,
        _keyPostTotal: nextPostTotal,
      });
    }
  }

  static Map<String, double> _readDoubleMap(Object? raw) {
    if (raw is! Map) return const <String, double>{};
    final out = <String, double>{};
    raw.forEach((key, value) {
      final k = key?.toString() ?? '';
      final v = (value as num?)?.toDouble();
      if (k.isNotEmpty && v != null && v.isFinite) {
        out[k] = v;
      }
    });
    return out;
  }

  static Map<String, double> _pruneTopEntries(
    Map<String, double> source,
    int limit,
  ) {
    if (source.length <= limit) return source;
    final entries = source.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return LinkedHashMap<String, double>.fromEntries(entries.take(limit));
  }
}

final userFeedAffinityServiceProvider = Provider<UserFeedAffinityService>((ref) {
  return UserFeedAffinityService();
});
