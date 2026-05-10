import 'cache_ds.dart';

/// Last-known pantry line snapshots for offline read (best-effort).
class PantryLocalDataSource {
  PantryLocalDataSource(this.cache);
  final CacheDataSource cache;

  static const _box = 'pantry_v2';

  Future<void> savePantryLines(
    String userId,
    List<Map<String, dynamic>> lines,
  ) async {
    await cache.write(_box, 'lines_$userId', lines);
  }

  Future<List<Map<String, dynamic>>?> getPantryLines(String userId) async {
    final raw = await cache.read<dynamic>(_box, 'lines_$userId');
    if (raw == null) return null;
    if (raw is! List) return null;
    return raw
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  /// Legacy cache key from pre–event-sourced pantry.
  Future<List<Map<String, dynamic>>?> getLegacyPantry(String userId) async {
    final raw = await cache.read<dynamic>('pantry', userId);
    if (raw == null) return null;
    if (raw is! List) return null;
    return raw
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
