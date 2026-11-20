import 'package:translator/translator.dart';

import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart';

typedef TranslateTextFn = Future<String> Function(
  String text, {
  required String to,
});

/// Translates [Recipe] fields using the `translator` pub package rather than
/// LLM/AI inference, preserving numeric quantities, units, timers, and media URLs.
class RecipeTranslationService {
  RecipeTranslationService({
    TranslateTextFn? translateText,
    GoogleTranslator? translator,
  }) : _translateText =
           translateText ?? _createDefaultTranslator(translator ?? GoogleTranslator());

  final TranslateTextFn _translateText;

  static TranslateTextFn _createDefaultTranslator(GoogleTranslator translator) {
    return (String text, {required String to}) async {
      final result = await translator.translate(text, to: to);
      return result.text;
    };
  }

  static String normalizeLanguageCode(String targetLanguage) {
    final trimmed = targetLanguage.trim().toLowerCase();
    if (trimmed.isEmpty) return 'en';
    final primary = trimmed.split(RegExp(r'[-_]')).first;
    if (primary == 'in') return 'id';
    return primary;
  }

  Future<Recipe> translateRecipe(Recipe recipe, String targetLanguage) async {
    final targetCode = normalizeLanguageCode(targetLanguage);
    final textsToTranslate = <String>[
      recipe.title,
      recipe.description,
      if (recipe.notes != null) recipe.notes!,
      for (final ing in recipe.ingredients) ...[
        ing.displayName,
        ing.name,
        if (ing.note != null) ing.note!,
      ],
      for (final step in recipe.steps) step.instruction,
      for (final tag in recipe.tags) tag,
    ];

    final translatedMap = await _translateUniqueTexts(
      textsToTranslate,
      targetCode,
    );

    String lookup(String original) {
      final trimmed = original.trim();
      if (trimmed.isEmpty) return original;
      return translatedMap[trimmed] ?? original;
    }

    final translatedIngredients = [
      for (final ing in recipe.ingredients)
        Ingredient(
          id: ing.id,
          name: lookup(ing.name),
          displayName: lookup(ing.displayName),
          quantity: ing.quantity,
          unit: ing.unit,
          note: ing.note == null ? null : lookup(ing.note!),
          ingredientId: ing.ingredientId,
        ),
    ];

    final translatedSteps = [
      for (final step in recipe.steps)
        Step(
          index: step.index,
          instruction: lookup(step.instruction),
          timers: step.timers,
          imageUrls: step.imageUrls,
          videoUrls: step.videoUrls,
          videoTimestamp: step.videoTimestamp,
          videoEndTimestamp: step.videoEndTimestamp,
        ),
    ];

    return recipe.copyWith(
      title: lookup(recipe.title),
      description: lookup(recipe.description),
      notes: recipe.notes == null ? null : lookup(recipe.notes!),
      ingredients: translatedIngredients,
      steps: translatedSteps,
      tags: [for (final tag in recipe.tags) lookup(tag)],
    );
  }

  Future<Map<String, String>> _translateUniqueTexts(
    List<String> rawTexts,
    String targetCode,
  ) async {
    final unique = <String>[];
    final seen = <String>{};
    for (final text in rawTexts) {
      final trimmed = text.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        unique.add(trimmed);
      }
    }
    if (unique.isEmpty) return const {};

    final result = <String, String>{};
    const maxBatchItems = 12;
    const maxBatchChars = 2800;

    var cursor = 0;
    while (cursor < unique.length) {
      final batch = <String>[];
      var charCount = 0;
      while (cursor < unique.length && batch.length < maxBatchItems) {
        final candidate = unique[cursor];
        if (batch.isNotEmpty && charCount + candidate.length > maxBatchChars) {
          break;
        }
        batch.add(candidate);
        charCount += candidate.length + 16;
        cursor++;
      }

      if (batch.length == 1) {
        final single = batch.first;
        result[single] = (await _translateText(single, to: targetCode)).trim();
        continue;
      }

      final buffer = StringBuffer();
      for (var i = 0; i < batch.length; i++) {
        if (i > 0) buffer.writeln();
        buffer.writeln('[###$i###]');
        buffer.write(batch[i]);
      }

      final batchOutput = await _translateText(
        buffer.toString(),
        to: targetCode,
      );
      final parsed = _parseIndexedBatch(batchOutput, batch.length);
      for (var i = 0; i < batch.length; i++) {
        final piece = parsed[i];
        if (piece != null && piece.isNotEmpty) {
          result[batch[i]] = piece;
        } else {
          result[batch[i]] =
              (await _translateText(batch[i], to: targetCode)).trim();
        }
      }
    }

    return result;
  }

  Map<int, String> _parseIndexedBatch(String raw, int count) {
    final markerPattern = RegExp(r'\[\s*#{2,3}\s*(\d+)\s*#{2,3}\s*\]');
    final matches = markerPattern.allMatches(raw).toList();
    if (matches.isEmpty) return const {};

    final parsed = <int, String>{};
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final idx = int.tryParse(match.group(1) ?? '');
      if (idx == null || idx < 0 || idx >= count) continue;
      final start = match.end;
      final end = (i + 1 < matches.length) ? matches[i + 1].start : raw.length;
      final segment = raw.substring(start, end).trim();
      if (segment.isNotEmpty) {
        parsed[idx] = segment;
      }
    }
    return parsed;
  }
}
