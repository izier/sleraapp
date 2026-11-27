import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe_parser/data/services/paprika_import_service.dart';
import 'package:slera/features/recipe_parser/data/services/recipe_library_export_service.dart';

void main() {
  RecipeModel makeRecipe({
    required String id,
    required String title,
    String sourceType = 'user',
    String visibility = 'public',
  }) {
    return RecipeModel(
      id: id,
      title: title,
      description: 'Description for $title',
      ingredients: const [
        Ingredient(
          id: 'i1',
          name: 'flour',
          displayName: 'flour',
          quantity: 200,
          unit: 'g',
        ),
      ],
      steps: const [
        Step(index: 0, instruction: 'Mix and bake for 15 minutes.', timers: [900]),
      ],
      authorId: 'user_1',
      createdAt: DateTime.utc(2026, 11, 26),
      servings: 2,
      sourceType: sourceType,
      originalLanguage: 'en',
      visibility: visibility,
      tags: const ['Baked'],
      notes: 'Family favorite',
    );
  }

  group('RecipeLibraryExportService', () {
    test('deduplicates recipes across authored, imported, and saved collections', () {
      final imported = makeRecipe(
        id: 'rec_1',
        title: 'Private Imported Noodles',
        sourceType: 'imported',
        visibility: 'private',
      );
      final authored = makeRecipe(id: 'rec_2', title: 'Authored Soup');
      final savedDuplicate = makeRecipe(id: 'rec_2', title: 'Authored Soup Copy');
      final savedBookmark = makeRecipe(id: 'rec_3', title: 'Bookmarked Curry');

      final deduped = RecipeLibraryExportService.deduplicateRecipes([
        [imported],
        [authored],
        [savedDuplicate, savedBookmark],
      ]);

      expect(deduped.map((r) => r.id).toList(), ['rec_1', 'rec_2', 'rec_3']);
      expect(deduped[1].title, 'Authored Soup');
    });

    test('exports valid JSON backup that round-trips through PaprikaImportService', () {
      final recipes = [
        makeRecipe(
          id: 'rec_priv',
          title: 'Secret Sambal',
          sourceType: 'imported',
          visibility: 'private',
        ),
      ];

      final jsonStr = RecipeLibraryExportService.buildJsonExport(
        recipes,
        exportedAt: DateTime.utc(2026, 11, 26, 12, 0),
      );
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['format'], RecipeLibraryExportService.backupFormatId);
      expect(decoded['recipeCount'], 1);

      final reimported = PaprikaImportService.parseJsonString(
        jsonStr,
        authorId: 'user_2',
      );
      expect(reimported.recipes, hasLength(1));
      expect(reimported.recipes.first.title, 'Secret Sambal');
      expect(reimported.recipes.first.visibility, 'private');
      expect(reimported.recipes.first.ingredients.first.quantity, 200);
    });

    test('exports clean Markdown with ingredients, steps, and notes', () {
      final md = RecipeLibraryExportService.buildMarkdownExport(
        [makeRecipe(id: 'r1', title: 'Matcha Muffin')],
        exportedAt: DateTime.utc(2026, 11, 26, 9, 30),
      );

      expect(md, contains('# Slera Recipe Backup'));
      expect(md, contains('## Matcha Muffin'));
      expect(md, contains('### Ingredients'));
      expect(md, contains('200 g flour'));
      expect(md, contains('### Steps'));
      expect(md, contains('1. Mix and bake for 15 minutes.'));
      expect(md, contains('### Notes'));
      expect(md, contains('Family favorite'));
    });

    test('writes timestamped json and md files cleanly', () async {
      final testDir = Directory('.dart_tool/slera_export_test_tmp');
      if (testDir.existsSync()) {
        testDir.deleteSync(recursive: true);
      }
      addTearDown(() {
        if (testDir.existsSync()) {
          testDir.deleteSync(recursive: true);
        }
      });

      final now = DateTime.utc(2026, 11, 26, 14, 5, 9);
      final jsonFile = await RecipeLibraryExportService.writeExportFile(
        recipes: [makeRecipe(id: 'r1', title: 'Pancakes')],
        format: RecipeExportFormat.json,
        directory: testDir,
        now: now,
      );
      final mdFile = await RecipeLibraryExportService.writeExportFile(
        recipes: [makeRecipe(id: 'r1', title: 'Pancakes')],
        format: RecipeExportFormat.markdown,
        directory: testDir,
        now: now,
      );

      expect(jsonFile.existsSync(), isTrue);
      expect(jsonFile.uri.pathSegments.last, 'slera-recipes-20261126-140509.json');
      expect(mdFile.existsSync(), isTrue);
      expect(mdFile.uri.pathSegments.last, 'slera-recipes-20261126-140509.md');
    });

    test('exportAndShare on Web exports JSON and Markdown in-memory without path_provider', () async {
      final downloads = <({String fileName, String mimeType, Uint8List bytes})>[];
      final now = DateTime.utc(2026, 11, 26, 15, 0, 0);
      final recipes = [makeRecipe(id: 'r_web', title: 'Web Pancakes')];

      final jsonRes = await RecipeLibraryExportService.exportAndShare(
        recipes: recipes,
        format: RecipeExportFormat.json,
        subject: 'Backup',
        now: now,
        isWebOverride: true,
        shareDelegate: (ShareParams params) async {
          expect(params.files, hasLength(1));
          expect(params.files!.single.mimeType, 'application/json');
          throw UnsupportedError('Desktop headless browser');
        },
        webDownloadDelegate: ({
          required bytes,
          required fileName,
          required mimeType,
        }) {
          downloads.add((
            fileName: fileName,
            mimeType: mimeType,
            bytes: bytes,
          ));
          return true;
        },
      );

      final mdRes = await RecipeLibraryExportService.exportAndShare(
        recipes: recipes,
        format: RecipeExportFormat.markdown,
        subject: 'Backup MD',
        now: now,
        isWebOverride: true,
        shareDelegate: (ShareParams params) async {
          expect(params.files, hasLength(1));
          expect(params.files!.single.mimeType, 'text/markdown');
          throw UnsupportedError('Desktop headless browser');
        },
        webDownloadDelegate: ({
          required bytes,
          required fileName,
          required mimeType,
        }) {
          downloads.add((
            fileName: fileName,
            mimeType: mimeType,
            bytes: bytes,
          ));
          return true;
        },
      );

      expect(jsonRes, isNull);
      expect(mdRes, isNull);
      expect(downloads, hasLength(2));
      expect(downloads[0].fileName, 'slera-recipes-20261126-150000.json');
      expect(downloads[0].mimeType, 'application/json');
      expect(utf8.decode(downloads[0].bytes), contains('Web Pancakes'));
      expect(downloads[1].fileName, 'slera-recipes-20261126-150000.md');
      expect(downloads[1].mimeType, 'text/markdown');
      expect(utf8.decode(downloads[1].bytes), contains('## Web Pancakes'));
    });

    test('exportAndShare on Web falls back to webDownloadDelegate when ShareResultStatus is unavailable', () async {
      final downloads = <String>[];
      final recipes = [makeRecipe(id: 'r_unavail', title: 'Unavailable Share Dish')];

      await RecipeLibraryExportService.exportAndShare(
        recipes: recipes,
        format: RecipeExportFormat.json,
        isWebOverride: true,
        shareDelegate: (_) async =>
            const ShareResult('unavailable', ShareResultStatus.unavailable),
        webDownloadDelegate: ({
          required bytes,
          required fileName,
          required mimeType,
        }) {
          downloads.add(fileName);
          return true;
        },
      );

      expect(downloads, hasLength(1));
      expect(downloads.single, endsWith('.json'));
    });

    test('exportAndShare on Web falls back to webDownloadDelegate if shareDelegate hangs past timeout', () async {
      final downloads = <String>[];
      final recipes = [makeRecipe(id: 'r_hang', title: 'Timeout Share Dish')];

      await RecipeLibraryExportService.exportAndShare(
        recipes: recipes,
        format: RecipeExportFormat.markdown,
        isWebOverride: true,
        shareDelegate: (_) => Completer<ShareResult>().future,
        webDownloadDelegate: ({
          required bytes,
          required fileName,
          required mimeType,
        }) {
          downloads.add(fileName);
          return true;
        },
      );

      expect(downloads, hasLength(1));
      expect(downloads.single, endsWith('.md'));
    });
  });
}
