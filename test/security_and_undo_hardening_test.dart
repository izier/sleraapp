import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/services/firebase/notification_service.dart';
import 'package:slera/services/offline/offline_recipe_cache_service.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  group('canSafelyRestorePantryLine', () {
    test('allows restore when cook updated line and no intervening edit occurred', () {
      final ok = canSafelyRestorePantryLine(
        restoration: {
          'lineId': 'egg',
          'postCookQuantity': 4.0,
          'wasDeleted': false,
        },
        historyId: 'cook_1',
        currentlyExists: true,
        currentData: {
          'lastModifiedByCookId': 'cook_1',
          'quantity': {'value': 4.0, 'unit': 'pcs'},
        },
      );
      expect(ok, isTrue);
    });

    test('blocks restore when another member restocked or edited quantity', () {
      final ok = canSafelyRestorePantryLine(
        restoration: {
          'lineId': 'egg',
          'postCookQuantity': 4.0,
          'wasDeleted': false,
        },
        historyId: 'cook_1',
        currentlyExists: true,
        currentData: {
          'lastModifiedByCookId': 'cook_1',
          'quantity': {'value': 12.0, 'unit': 'pcs'},
        },
      );
      expect(ok, isFalse);
    });

    test('blocks restore when a second cook modified the line', () {
      final ok = canSafelyRestorePantryLine(
        restoration: {
          'lineId': 'egg',
          'postCookQuantity': 4.0,
          'wasDeleted': false,
        },
        historyId: 'cook_1',
        currentlyExists: true,
        currentData: {
          'lastModifiedByCookId': 'cook_2',
          'quantity': {'value': 4.0, 'unit': 'pcs'},
        },
      );
      expect(ok, isFalse);
    });

    test('blocks restore when deleted line was later restocked by another member', () {
      final ok = canSafelyRestorePantryLine(
        restoration: {
          'lineId': 'egg',
          'postCookQuantity': 0.0,
          'wasDeleted': true,
        },
        historyId: 'cook_1',
        currentlyExists: true,
        currentData: {
          'quantity': {'value': 6.0, 'unit': 'pcs'},
        },
      );
      expect(ok, isFalse);
    });

    test('allows restore when deleted line is still absent', () {
      final ok = canSafelyRestorePantryLine(
        restoration: {
          'lineId': 'egg',
          'postCookQuantity': 0.0,
          'wasDeleted': true,
        },
        historyId: 'cook_1',
        currentlyExists: false,
      );
      expect(ok, isTrue);
    });
  });

  group('OfflineRecipeCacheService owner isolation', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('slera_offline_cache_');
      Hive.init(tempDir.path);
    });

    tearDown(() async {
      await Hive.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('isolates cached private recipes by ownerUid across account switches', () async {
      String? activeUid = 'alice';
      final service = OfflineRecipeCacheService(null, () => activeUid);

      final recipe = Recipe(
        id: 'rec_1',
        authorId: 'alice',
        title: 'Secret Soup',
        description: '',
        ingredients: const [],
        steps: const [],
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'en',
        createdAt: DateTime(2026, 12, 1),
        visibility: 'private',
      );

      await service.cacheRecipe(recipe);
      expect((await service.getCachedRecipe('rec_1'))?.title, 'Secret Soup');
      expect(await service.getAllCachedRecipes(), hasLength(1));

      // Switch active user to bob without clearing box
      activeUid = 'bob';
      expect(await service.getCachedRecipe('rec_1'), isNull);
      expect(await service.getAllCachedRecipes(), isEmpty);

      // Clear cache removes entries cleanly
      await service.clearCache();
      activeUid = 'alice';
      expect(await service.getCachedRecipe('rec_1'), isNull);
    });
  });

  group('NotificationService timezone initialization', () {
    test('sets tz.local to match local device offset', () {
      ensureTimeZonesInitializedForTest();
      final now = DateTime.now();
      expect(
        tz.local.currentTimeZone.offset,
        equals(now.timeZoneOffset),
      );
    });
  });

  group('Recipe attribution and video duration clamping', () {
    test('external imported recipe never falls back to importer as author', () {
      final imported = Recipe(
        id: 'rec_yt',
        authorId: 'uid_importer',
        title: 'Garlic Butter Spaghetti',
        description: '',
        ingredients: const [],
        steps: const [],
        servings: 1,
        sourceType: 'imported',
        sourceUrl: 'https://www.youtube.com/watch?v=abc123',
        originalLanguage: 'en',
        createdAt: DateTime(2026, 12, 1),
      );
      expect(imported.isExternalImport, isTrue);
      expect(imported.resolvedSourceAuthor, equals('YouTube'));
    });

    test('normalizeParsedStepClips drops 5-minute steps on a 4-minute video', () {
      final normalized = normalizeParsedStepClips([
        const Step(index: 0, instruction: 'Prep', videoTimestamp: 10, videoEndTimestamp: 60),
        const Step(index: 1, instruction: 'Cook', videoTimestamp: 120, videoEndTimestamp: 260),
        const Step(index: 2, instruction: 'Plate', videoTimestamp: 300, videoEndTimestamp: 330),
      ], maxDurationSeconds: 240);

      expect(normalized[0].videoTimestamp, equals(10));
      expect(normalized[0].videoEndTimestamp, equals(60));
      expect(normalized[1].videoTimestamp, equals(120));
      expect(normalized[1].videoEndTimestamp, equals(240));
      expect(normalized[2].videoTimestamp, isNull);
      expect(normalized[2].videoEndTimestamp, isNull);
    });
  });
}
