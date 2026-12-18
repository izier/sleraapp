import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../shared/utils/web_download_helper.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/step.dart';

enum RecipeExportFormat { json, markdown }

/// Deterministic, zero-Spark recipe library and single-recipe backup exporter.
class RecipeLibraryExportService {
  const RecipeLibraryExportService._();

  static const String backupFormatId = 'slera_recipe_backup_v1';

  /// Deduplicates recipes across multiple collections (e.g. authored,
  /// imported private recipes, and saved bookmarks) preserving first-seen
  /// priority and deterministic order.
  static List<Recipe> deduplicateRecipes(Iterable<Iterable<Recipe>> collections) {
    final seenIds = <String>{};
    final result = <Recipe>[];
    for (final collection in collections) {
      for (final recipe in collection) {
        final id = recipe.id.trim();
        if (id.isEmpty || !seenIds.add(id)) continue;
        result.add(recipe);
      }
    }
    return result;
  }

  static Map<String, dynamic> toBackupRecipeMap(Recipe recipe) {
    return {
      'id': recipe.id,
      'title': recipe.title,
      'description': recipe.description,
      'servings': recipe.servings,
      'sourceType': recipe.sourceType,
      'visibility': recipe.visibility,
      if (recipe.sourceAuthor != null) 'sourceAuthor': recipe.sourceAuthor,
      if (recipe.sourceUrl != null) 'sourceUrl': recipe.sourceUrl,
      'originalLanguage': recipe.originalLanguage,
      if (recipe.originRegion != null) 'originRegion': recipe.originRegion,
      'tags': recipe.tags,
      if (recipe.notes != null && recipe.notes!.trim().isNotEmpty)
        'notes': recipe.notes,
      if (recipe.hardware.isNotEmpty) 'hardware': recipe.hardware,
      if (recipe.mainImageUrl != null) 'mainImageUrl': recipe.mainImageUrl,
      'imageUrls': recipe.imageUrls,
      'createdAt': recipe.createdAt.toUtc().toIso8601String(),
      if (recipe.nutrition != null) 'nutrition': recipe.nutrition!.toMap(),
      'ingredients': recipe.ingredients.map(_ingredientToMap).toList(),
      'steps': recipe.steps.map(_stepToMap).toList(),
    };
  }

  static Map<String, dynamic> _ingredientToMap(Ingredient ingredient) {
    return {
      'id': ingredient.id,
      'name': ingredient.name,
      'displayName': ingredient.displayName,
      'quantity': ingredient.quantity,
      'unit': ingredient.unit,
      if (ingredient.note != null && ingredient.note!.trim().isNotEmpty)
        'note': ingredient.note,
      if (ingredient.ingredientId != null)
        'ingredientId': ingredient.ingredientId,
    };
  }

  static Map<String, dynamic> _stepToMap(Step step) {
    return {
      'index': step.index,
      'instruction': step.instruction,
      if (step.timers.isNotEmpty) 'timers': step.timers,
      if (step.imageUrls.isNotEmpty) 'imageUrls': step.imageUrls,
      if (step.videoUrls.isNotEmpty) 'videoUrls': step.videoUrls,
      if (step.videoTimestamp != null) 'videoTimestamp': step.videoTimestamp,
      if (step.videoEndTimestamp != null)
        'videoEndTimestamp': step.videoEndTimestamp,
    };
  }

  static String buildJsonExport(List<Recipe> recipes, {DateTime? exportedAt}) {
    final timestamp = (exportedAt ?? DateTime.now()).toUtc();
    final payload = <String, dynamic>{
      'format': backupFormatId,
      'version': 1,
      'exportedAt': timestamp.toIso8601String(),
      'recipeCount': recipes.length,
      'recipes': recipes.map(toBackupRecipeMap).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static String buildMarkdownExport(
    List<Recipe> recipes, {
    DateTime? exportedAt,
  }) {
    final timestamp = (exportedAt ?? DateTime.now()).toUtc();
    final buffer = StringBuffer()
      ..writeln('# Slera Recipe Backup')
      ..writeln()
      ..writeln('- Exported: ${timestamp.toIso8601String()}')
      ..writeln('- Recipes: ${recipes.length}')
      ..writeln();

    for (var idx = 0; idx < recipes.length; idx++) {
      final recipe = recipes[idx];
      if (idx > 0) {
        buffer
          ..writeln('---')
          ..writeln();
      }
      buffer.writeln('## ${recipe.title}');
      if (recipe.description.trim().isNotEmpty) {
        buffer
          ..writeln()
          ..writeln(recipe.description.trim());
      }
      buffer
        ..writeln()
        ..writeln('- Servings: ${recipe.servings}')
        ..writeln('- Visibility: ${recipe.visibility}')
        ..writeln('- Source Type: ${recipe.sourceType}');
      if (recipe.sourceAuthor != null &&
          recipe.sourceAuthor!.trim().isNotEmpty) {
        buffer.writeln('- Author: ${recipe.sourceAuthor!.trim()}');
      }
      if (recipe.sourceUrl != null && recipe.sourceUrl!.trim().isNotEmpty) {
        buffer.writeln('- Source URL: ${recipe.sourceUrl!.trim()}');
      }
      if (recipe.tags.isNotEmpty) {
        buffer.writeln('- Tags: ${recipe.tags.join(', ')}');
      }

      if (recipe.ingredients.isNotEmpty) {
        buffer
          ..writeln()
          ..writeln('### Ingredients');
        for (final ing in recipe.ingredients) {
          final qtyUnit = Ingredient.formatQuantity(ing.quantity, ing.unit);
          final name = ing.displayName.trim().isNotEmpty
              ? ing.displayName.trim()
              : ing.name.trim();
          final note = ing.note?.trim().isNotEmpty == true
              ? ' (${ing.note!.trim()})'
              : '';
          final line = qtyUnit.isEmpty ? '$name$note' : '$qtyUnit $name$note';
          buffer.writeln('- $line');
        }
      }

      if (recipe.steps.isNotEmpty) {
        buffer
          ..writeln()
          ..writeln('### Steps');
        for (var s = 0; s < recipe.steps.length; s++) {
          final step = recipe.steps[s];
          buffer.writeln('${s + 1}. ${step.instruction.trim()}');
        }
      }

      if (recipe.notes != null && recipe.notes!.trim().isNotEmpty) {
        buffer
          ..writeln()
          ..writeln('### Notes')
          ..writeln(recipe.notes!.trim());
      }
      buffer.writeln();
    }

    return buffer.toString().trimRight();
  }

  static String fileNameFor({
    required RecipeExportFormat format,
    DateTime? now,
    String prefix = 'slera-recipes',
  }) {
    final utc = (now ?? DateTime.now()).toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${utc.year}${two(utc.month)}${two(utc.day)}-${two(utc.hour)}${two(utc.minute)}${two(utc.second)}';
    final ext = format == RecipeExportFormat.json ? 'json' : 'md';
    return '$prefix-$stamp.$ext';
  }

  static Future<File> writeExportFile({
    required List<Recipe> recipes,
    required RecipeExportFormat format,
    Directory? directory,
    DateTime? now,
    String prefix = 'slera-recipes',
  }) async {
    final targetDir = directory ?? await getTemporaryDirectory();
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final fileName = fileNameFor(format: format, now: now, prefix: prefix);
    final file = File('${targetDir.path}${Platform.pathSeparator}$fileName');
    final content = format == RecipeExportFormat.json
        ? buildJsonExport(recipes, exportedAt: now)
        : buildMarkdownExport(recipes, exportedAt: now);
    return file.writeAsString(content, flush: true);
  }

  static Future<File?> exportAndShare({
    required List<Recipe> recipes,
    required RecipeExportFormat format,
    String? subject,
    Directory? directory,
    DateTime? now,
    String prefix = 'slera-recipes',
    Future<ShareResult> Function(ShareParams params)? shareDelegate,
    bool Function({
      required Uint8List bytes,
      required String fileName,
      required String mimeType,
    })?
    webDownloadDelegate,
    bool? isWebOverride,
  }) async {
    final mimeType = format == RecipeExportFormat.json
        ? 'application/json'
        : 'text/markdown';
    final isWeb = isWebOverride ?? kIsWeb;

    if (isWeb && directory == null) {
      final fileName = fileNameFor(format: format, now: now, prefix: prefix);
      final content = format == RecipeExportFormat.json
          ? buildJsonExport(recipes, exportedAt: now)
          : buildMarkdownExport(recipes, exportedAt: now);
      final bytes = Uint8List.fromList(utf8.encode(content));
      final resolvedSubject = subject ?? fileName;
      final xFile = XFile.fromData(bytes, mimeType: mimeType, name: fileName);
      final params = ShareParams(
        files: [xFile],
        subject: resolvedSubject,
      );
      Future<void> triggerFallbackDownload() async {
        final downloader = webDownloadDelegate ?? triggerWebFileDownload;
        final downloaded = downloader(
          bytes: bytes,
          fileName: fileName,
          mimeType: mimeType,
        );
        if (!downloaded) {
          await Clipboard.setData(ClipboardData(text: content));
        }
      }

      try {
        final result = shareDelegate != null
            ? await shareDelegate(params).timeout(const Duration(seconds: 4))
            : await SharePlus.instance
                  .share(params)
                  .timeout(const Duration(seconds: 4));
        if (result.status == ShareResultStatus.unavailable) {
          await triggerFallbackDownload();
        }
      } catch (_) {
        await triggerFallbackDownload();
      }
      return null;
    }

    final file = await writeExportFile(
      recipes: recipes,
      format: format,
      directory: directory,
      now: now,
      prefix: prefix,
    );
    final xFile = XFile(file.path, mimeType: mimeType);
    final params = ShareParams(
      files: [xFile],
      subject: subject ?? file.uri.pathSegments.last,
    );
    if (shareDelegate != null) {
      await shareDelegate(params);
    } else {
      await SharePlus.instance.share(params);
    }
    return file;
  }
}
