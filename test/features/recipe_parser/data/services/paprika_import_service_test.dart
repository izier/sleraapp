import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe_parser/data/services/paprika_import_service.dart';

void main() {
  group('PaprikaImportService', () {
    test(
      'deterministically parses .paprikarecipes ZIP archive with private visibility',
      () {
        final recipeOne = jsonEncode({
          'uid': 'pap-1',
          'name': 'Crispy Garlic Tofu',
          'description': 'Weeknight crispy tofu',
          'servings': '4 servings',
          'ingredients': '1 1/2 cups cubed tofu\n½ tsp sea salt\n2 tbsp soy sauce (low sodium)',
          'directions': '1. Press tofu for 15 minutes.\n2. Pan-fry for 8 min until golden.',
          'source': 'Grandma Kitchen',
          'source_url': 'https://example.com/tofu',
          'categories': ['Dinner', 'Vegan'],
          'notes': 'Great with rice.',
        });
        final recipeTwo = jsonEncode({
          'uid': 'pap-2',
          'name': 'Quick Chili Oil',
          'ingredients': '3 tbsp chili flakes\n1 cup neutral oil',
          'directions': 'Heat oil for 2 minutes and pour over flakes.',
          'servings': 2,
        });

        final gzipped1 = const GZipEncoder().encode(utf8.encode(recipeOne));
        final gzipped2 = const GZipEncoder().encode(utf8.encode(recipeTwo));

        final archive = Archive()
          ..addFile(ArchiveFile('tofu.paprikarecipe', gzipped1.length, gzipped1))
          ..addFile(
            ArchiveFile('chili_oil.paprikarecipe', gzipped2.length, gzipped2),
          );
        final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));

        final result = PaprikaImportService.parseBytes(
          zipBytes,
          authorId: 'user_123',
          fileName: 'MyBackup.paprikarecipes',
          now: DateTime.utc(2026, 11, 26),
        );

        expect(result.recipes, hasLength(2));
        expect(result.skippedEntries, 0);

        final first = result.recipes[0];
        expect(first.title, 'Crispy Garlic Tofu');
        expect(first.authorId, 'user_123');
        expect(first.visibility, 'private');
        expect(first.sourceType, 'imported');
        expect(first.servings, 4);
        expect(first.sourceAuthor, 'Grandma Kitchen');
        expect(first.sourceUrl, 'https://example.com/tofu');
        expect(first.tags, ['Dinner', 'Vegan']);
        expect(first.notes, 'Great with rice.');
        expect(first.ingredients, hasLength(3));
        expect(first.ingredients[0].quantity, closeTo(1.5, 0.001));
        expect(first.ingredients[0].unit, 'cups');
        expect(first.ingredients[0].name, 'cubed tofu');
        expect(first.ingredients[1].quantity, closeTo(0.5, 0.001));
        expect(first.ingredients[1].unit, 'tsp');
        expect(first.ingredients[2].note, 'low sodium');
        expect(first.steps, hasLength(2));
        expect(first.steps[0].timers, [900]);
        expect(first.steps[1].timers, [480]);
      },
    );

    test('parses single gzipped .paprikarecipe file', () {
      final raw = jsonEncode({
        'name': 'Miso Soup',
        'ingredients': '2 cups dashi\n2 tbsp miso paste',
        'directions': 'Simmer dashi for 5 min then whisk in miso.',
      });
      final gzipped = Uint8List.fromList(
        const GZipEncoder().encode(utf8.encode(raw)),
      );

      final result = PaprikaImportService.parseBytes(
        gzipped,
        authorId: 'user_abc',
        fileName: 'miso.paprikarecipe',
      );

      expect(result.recipes, hasLength(1));
      expect(result.recipes.first.title, 'Miso Soup');
      expect(result.recipes.first.visibility, 'private');
      expect(result.recipes.first.sourceType, 'imported');
    });

    test('detects and parses Slera JSON backup format deterministically', () {
      final jsonBackup = jsonEncode({
        'format': 'slera_recipe_backup_v1',
        'version': 1,
        'recipes': [
          {
            'title': 'Soto Ayam',
            'description': 'Turmeric chicken soup',
            'servings': 4,
            'originalLanguage': 'id',
            'ingredients': [
              {'name': 'chicken thigh', 'quantity': 500, 'unit': 'g'},
              {'name': 'turmeric', 'quantity': 2, 'unit': 'cm'},
            ],
            'steps': [
              {
                'index': 0,
                'instruction': 'Rebus ayam selama 20 menit.',
                'timers': [1200],
              },
            ],
          },
        ],
      });

      expect(PaprikaImportService.looksLikeStructuredBackupJson(jsonBackup), isTrue);
      expect(
        PaprikaImportService.looksLikeStructuredBackupJson(
          '2 eggs, 1 cup flour, mix and fry in butter',
        ),
        isFalse,
      );

      final result = PaprikaImportService.parseJsonString(
        jsonBackup,
        authorId: 'user_id_1',
      );
      expect(result.recipes, hasLength(1));
      final r = result.recipes.first;
      expect(r.title, 'Soto Ayam');
      expect(r.originalLanguage, 'id');
      expect(r.visibility, 'private');
      expect(r.sourceType, 'imported');
      expect(r.ingredients.first.quantity, 500);
      expect(r.steps.first.timers, [1200]);
    });

    test('handles corrupt archive bytes safely', () {
      final result = PaprikaImportService.parseBytes(
        Uint8List.fromList([1, 2, 3, 4, 5]),
        authorId: 'u1',
        fileName: 'broken.paprikarecipes',
      );
      expect(result.recipes, isEmpty);

      final badPayload = utf8.encode('{!!invalid');
      final badArchive = Archive()
        ..addFile(
          ArchiveFile('bad.paprikarecipe', badPayload.length, badPayload),
        );
      final badZip = Uint8List.fromList(ZipEncoder().encode(badArchive));
      final badResult = PaprikaImportService.parseBytes(
        badZip,
        authorId: 'u1',
        fileName: 'bad_entry.paprikarecipes',
      );
      expect(badResult.recipes, isEmpty);
      expect(badResult.skippedEntries, 1);
      expect(badResult.warnings, isNotEmpty);

      final badJson = PaprikaImportService.parseJsonString(
        '{!!invalid',
        authorId: 'u1',
      );
      expect(badJson.recipes, isEmpty);
      expect(badJson.warnings, isNotEmpty);
    });
  });
}
