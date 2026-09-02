import 'dart:collection';

/// Generic in-memory key-value cache manager with bounded LRU eviction.
class CacheManager {
  CacheManager({this.maxEntries = 200});

  final int maxEntries;
  final LinkedHashMap<String, dynamic> _cache = LinkedHashMap<String, dynamic>();

  int get length => _cache.length;

  void set(String key, dynamic value) {
    if (_cache.containsKey(key)) {
      _cache.remove(key);
    } else if (_cache.length >= maxEntries) {
      final oldestKey = _cache.keys.first;
      _cache.remove(oldestKey);
    }
    _cache[key] = value;
  }

  T? get<T>(String key) {
    if (!_cache.containsKey(key)) return null;
    // Move accessed key to the end of the LinkedHashMap for LRU ordering
    final value = _cache.remove(key);
    _cache[key] = value;
    return value as T?;
  }

  void remove(String key) {
    _cache.remove(key);
  }

  void clear() {
    _cache.clear();
  }
}
