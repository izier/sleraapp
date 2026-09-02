import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/storage/cache_manager.dart';

void main() {
  group('CacheManager LRU Bounded Storage Tests', () {
    test('stores and retrieves cached values', () {
      final cache = CacheManager(maxEntries: 3);
      cache.set('key1', 'value1');
      cache.set('key2', 'value2');

      expect(cache.get<String>('key1'), 'value1');
      expect(cache.get<String>('key2'), 'value2');
      expect(cache.get<String>('key3'), isNull);
      expect(cache.length, 2);
    });

    test('evicts least recently used items when max capacity is reached', () {
      final cache = CacheManager(maxEntries: 3);
      cache.set('a', 1);
      cache.set('b', 2);
      cache.set('c', 3);

      expect(cache.length, 3);

      // Access 'a' so it becomes most recently used; order now: b, c, a
      expect(cache.get<int>('a'), 1);

      // Add 'd' -> 'b' (oldest) should be evicted
      cache.set('d', 4);

      expect(cache.length, 3);
      expect(cache.get<int>('b'), isNull);
      expect(cache.get<int>('c'), 3);
      expect(cache.get<int>('a'), 1);
      expect(cache.get<int>('d'), 4);
    });

    test('updates existing key without exceeding capacity', () {
      final cache = CacheManager(maxEntries: 2);
      cache.set('x', 10);
      cache.set('y', 20);
      cache.set('x', 99);

      expect(cache.length, 2);
      expect(cache.get<int>('x'), 99);
      expect(cache.get<int>('y'), 20);
    });

    test('removes and clears keys cleanly', () {
      final cache = CacheManager(maxEntries: 5);
      cache.set('k1', 'v1');
      cache.set('k2', 'v2');

      cache.remove('k1');
      expect(cache.get<String>('k1'), isNull);
      expect(cache.length, 1);

      cache.clear();
      expect(cache.length, 0);
    });
  });
}
