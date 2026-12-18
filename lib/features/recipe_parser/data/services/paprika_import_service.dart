import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:uuid/uuid.dart';

import '../../../nutrition/domain/entities/nutrition_info.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/step.dart';

class PaprikaImportResult {
  const PaprikaImportResult({
    required this.recipes,
    this.skippedEntries = 0,
    this.warnings = const [],
  });

  final List<RecipeModel> recipes;
  final int skippedEntries;
  final List<String> warnings;
}

/// Deterministic, zero-Spark importer for Paprika archives (`.paprikarecipes`),
/// single `.paprikarecipe` gzip payloads, and Slera JSON backup files.
class PaprikaImportService {
  const PaprikaImportService._();

  static const Uuid _uuid = Uuid();

  static final RegExp _leadingBulletRe = RegExp(r'^[\-\*\•]+\s*');
  static final RegExp _stepPrefixRe = RegExp(
    r'^(?:step\s*\d+\s*[:.)\-]?|\d+\s*[.)\-])\s*',
    caseSensitive: false,
  );
  static final RegExp _mixedFractionRe = RegExp(r'^(\d+)\s+(\d+)/(\d+)\s+');
  static final RegExp _fractionRe = RegExp(r'^(\d+)/(\d+)\s+');
  static final RegExp _decimalRe = RegExp(r'^(\d+(?:[.,]\d+)?)\s*');
  static final RegExp _servingsIntRe = RegExp(r'(\d+)');
  static final RegExp _timerRe = RegExp(
    r'(\d+)\s*(hours?|hrs?|hr|jam|minutes?|mins?|min|menit|seconds?|secs?|sec|detik)\b',
    caseSensitive: false,
  );

  static const Map<String, double> _unicodeFractions = {
    '½': 0.5,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
    '¼': 0.25,
    '¾': 0.75,
    '⅕': 0.2,
    '⅖': 0.4,
    '⅗': 0.6,
    '⅘': 0.8,
    '⅙': 1 / 6,
    '⅚': 5 / 6,
    '⅛': 0.125,
    '⅜': 0.375,
    '⅝': 0.625,
    '⅞': 0.875,
  };

  static const Set<String> _knownUnits = {
    'cup',
    'cups',
    'tbsp',
    'tablespoon',
    'tablespoons',
    'tsp',
    'teaspoon',
    'teaspoons',
    'g',
    'gram',
    'grams',
    'gr',
    'kg',
    'kilogram',
    'ml',
    'l',
    'liter',
    'liters',
    'oz',
    'ounce',
    'ounces',
    'lb',
    'lbs',
    'pound',
    'pounds',
    'pinch',
    'dash',
    'clove',
    'cloves',
    'slice',
    'slices',
    'piece',
    'pieces',
    'pcs',
    'can',
    'cans',
    'bunch',
    'bunches',
    'sprig',
    'sprigs',
    'stalk',
    'stalks',
    'sdm',
    'sdt',
    'buah',
    'butir',
    'siung',
    'batang',
    'lembar',
    'ikat',
    'potong',
    'ekor',
    'bungkus',
    'pack',
  };

  static bool looksLikeStructuredBackupJson(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty ||
        (!trimmed.startsWith('{') && !trimmed.startsWith('['))) {
      return false;
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        if (decoded['recipes'] is List) return true;
        final hasTitle =
            (decoded['title']?.toString().trim().isNotEmpty ?? false) ||
            (decoded['name']?.toString().trim().isNotEmpty ?? false);
        final hasBody =
            decoded.containsKey('ingredients') ||
            decoded.containsKey('directions') ||
            decoded.containsKey('steps');
        return hasTitle && hasBody;
      }
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
        final first = Map<String, dynamic>.from(decoded.first as Map);
        return (first['title']?.toString().trim().isNotEmpty ?? false) ||
            (first['name']?.toString().trim().isNotEmpty ?? false);
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  /// Parses raw file bytes from `.paprikarecipes` (ZIP), `.paprikarecipe`
  /// (gzipped JSON), or `.json` Slera/Paprika export with zero AI calls.
  static PaprikaImportResult parseBytes(
    Uint8List bytes, {
    required String authorId,
    String? fileName,
    DateTime? now,
  }) {
    if (bytes.isEmpty) {
      return const PaprikaImportResult(
        recipes: [],
        warnings: ['Empty backup payload.'],
      );
    }

    final lowerName = (fileName ?? '').trim().toLowerCase();
    final timestamp = now ?? DateTime.now();

    // 1. ZIP magic bytes (PK\x03\x04) or `.paprikarecipes`
    final looksLikeZip =
        lowerName.endsWith('.paprikarecipes') ||
        lowerName.endsWith('.zip') ||
        (bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B);
    if (looksLikeZip) {
      try {
        final archive = ZipDecoder().decodeBytes(bytes);
        final recipes = <RecipeModel>[];
        var skipped = 0;
        final warnings = <String>[];
        for (final file in archive.files) {
          if (!file.isFile) continue;
          final entryBytes = Uint8List.fromList(file.content as List<int>);
          if (entryBytes.isEmpty) {
            skipped++;
            continue;
          }
          final entryResult = _parseSingleEntryBytes(
            entryBytes,
            authorId: authorId,
            createdAt: timestamp,
            entryName: file.name,
          );
          if (entryResult.recipes.isEmpty) {
            skipped++;
            warnings.addAll(entryResult.warnings);
          } else {
            recipes.addAll(entryResult.recipes);
          }
        }
        return PaprikaImportResult(
          recipes: recipes,
          skippedEntries: skipped,
          warnings: warnings,
        );
      } catch (e) {
        return PaprikaImportResult(
          recipes: const [],
          skippedEntries: 1,
          warnings: ['Failed to decode archive: $e'],
        );
      }
    }

    // 2. Single gzipped `.paprikarecipe` or plain JSON
    return _parseSingleEntryBytes(
      bytes,
      authorId: authorId,
      createdAt: timestamp,
      entryName: fileName,
    );
  }

  static PaprikaImportResult parseJsonString(
    String rawJson, {
    required String authorId,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    try {
      final decoded = jsonDecode(rawJson);
      return _parseDecodedJson(
        decoded,
        authorId: authorId,
        createdAt: timestamp,
      );
    } catch (e) {
      return PaprikaImportResult(
        recipes: const [],
        skippedEntries: 1,
        warnings: ['Invalid JSON backup: $e'],
      );
    }
  }

  static PaprikaImportResult _parseSingleEntryBytes(
    Uint8List bytes, {
    required String authorId,
    required DateTime createdAt,
    String? entryName,
  }) {
    Uint8List decodedBytes = bytes;
    final looksGzipped =
        (bytes.length >= 2 && bytes[0] == 0x1F && bytes[1] == 0x8B) ||
        (entryName?.toLowerCase().endsWith('.paprikarecipe') == true &&
            !_startsLikeJson(bytes));

    if (looksGzipped) {
      try {
        decodedBytes = Uint8List.fromList(const GZipDecoder().decodeBytes(bytes));
      } catch (e) {
        return PaprikaImportResult(
          recipes: const [],
          skippedEntries: 1,
          warnings: ['Failed to decompress ${entryName ?? "entry"}: $e'],
        );
      }
    }

    try {
      final text = utf8.decode(decodedBytes, allowMalformed: true).trim();
      if (text.isEmpty) {
        return const PaprikaImportResult(recipes: [], skippedEntries: 1);
      }
      final decoded = jsonDecode(text);
      return _parseDecodedJson(
        decoded,
        authorId: authorId,
        createdAt: createdAt,
      );
    } catch (e) {
      return PaprikaImportResult(
        recipes: const [],
        skippedEntries: 1,
        warnings: ['Could not parse ${entryName ?? "recipe"}: $e'],
      );
    }
  }

  static bool _startsLikeJson(Uint8List bytes) {
    for (final b in bytes) {
      if (b == 0x20 || b == 0x0A || b == 0x0D || b == 0x09) continue;
      return b == 0x7B || b == 0x5B; // '{' or '['
    }
    return false;
  }

  static PaprikaImportResult _parseDecodedJson(
    dynamic decoded, {
    required String authorId,
    required DateTime createdAt,
  }) {
    final candidates = <Map<String, dynamic>>[];
    if (decoded is Map) {
      final root = Map<String, dynamic>.from(decoded);
      if (root['recipes'] is List) {
        for (final item in root['recipes'] as List) {
          if (item is Map) {
            candidates.add(Map<String, dynamic>.from(item));
          }
        }
      } else {
        candidates.add(root);
      }
    } else if (decoded is List) {
      for (final item in decoded) {
        if (item is Map) {
          candidates.add(Map<String, dynamic>.from(item));
        }
      }
    }

    final recipes = <RecipeModel>[];
    var skipped = 0;
    for (final rawMap in candidates) {
      final recipe = _recipeFromMap(
        rawMap,
        authorId: authorId,
        createdAt: createdAt,
      );
      if (recipe != null) {
        recipes.add(recipe);
      } else {
        skipped++;
      }
    }
    return PaprikaImportResult(recipes: recipes, skippedEntries: skipped);
  }

  static RecipeModel? _recipeFromMap(
    Map<String, dynamic> raw, {
    required String authorId,
    required DateTime createdAt,
  }) {
    final title = (raw['title'] ?? raw['name'] ?? '').toString().trim();
    if (title.isEmpty) return null;

    final description = (raw['description'] ?? '').toString().trim();
    final ingredients = _parseIngredients(raw['ingredients']);
    final steps = _parseSteps(raw['steps'] ?? raw['directions']);
    if (ingredients.isEmpty && steps.isEmpty && description.isEmpty) {
      return null;
    }

    final rawServings = raw['servings'];
    var servings = 2;
    if (rawServings is num && rawServings.toInt() > 0) {
      servings = rawServings.toInt();
    } else if (rawServings != null) {
      final match = _servingsIntRe.firstMatch(rawServings.toString());
      final parsed = match != null ? int.tryParse(match.group(1)!) : null;
      if (parsed != null && parsed > 0) servings = parsed;
    }

    final tags = _parseStringList(raw['tags'] ?? raw['categories']);
    final noteParts = <String>[];
    final rawNotes = raw['notes']?.toString().trim();
    if (rawNotes != null && rawNotes.isNotEmpty) {
      noteParts.add(rawNotes);
    }
    final prepTime = raw['prep_time']?.toString().trim();
    final cookTime = raw['cook_time']?.toString().trim();
    if (prepTime != null && prepTime.isNotEmpty) {
      noteParts.add('Prep: $prepTime');
    }
    if (cookTime != null && cookTime.isNotEmpty) {
      noteParts.add('Cook: $cookTime');
    }

    final imageUrls = <String>[];
    for (final candidate in [
      raw['mainImageUrl'],
      raw['image_url'],
      raw['thumbnailUrl'],
    ]) {
      final url = candidate?.toString().trim() ?? '';
      if (_isHttpUrl(url) && !imageUrls.contains(url)) {
        imageUrls.add(url);
      }
    }
    if (raw['imageUrls'] is List) {
      for (final item in raw['imageUrls'] as List) {
        final url = item?.toString().trim() ?? '';
        if (_isHttpUrl(url) && !imageUrls.contains(url)) {
          imageUrls.add(url);
        }
      }
    }

    final sourceUrl = (raw['sourceUrl'] ?? raw['source_url'])
        ?.toString()
        .trim();
    final sourceAuthor = (raw['sourceAuthor'] ?? raw['source'])
        ?.toString()
        .trim();
    final language = (raw['originalLanguage'] ?? raw['language'] ?? 'en')
        .toString()
        .trim();
    final hardware = _parseStringList(raw['hardware']);

    return RecipeModel(
      id: _uuid.v4(),
      title: title,
      description: description,
      ingredients: ingredients,
      steps: steps,
      authorId: authorId,
      createdAt: createdAt,
      servings: servings,
      sourceType: 'imported',
      sourceUrl: sourceUrl != null && sourceUrl.isNotEmpty ? sourceUrl : null,
      sourceAuthor: sourceAuthor != null && sourceAuthor.isNotEmpty
          ? sourceAuthor
          : null,
      originalLanguage: language.isEmpty ? 'en' : language,
      visibility: 'private',
      tags: tags,
      imageUrls: imageUrls,
      mainImageUrl: imageUrls.isNotEmpty ? imageUrls.first : null,
      thumbnailUrl: imageUrls.isNotEmpty ? imageUrls.first : null,
      notes: noteParts.isEmpty ? null : noteParts.join('\n'),
      hardware: hardware,
      originRegion: raw['originRegion']?.toString().trim().isNotEmpty == true
          ? raw['originRegion'].toString().trim()
          : null,
      nutrition: NutritionInfo.tryFromMap(raw['nutrition']),
    );
  }

  static bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const [];
    final items = <String>[];
    for (final entry in raw) {
      final text = entry?.toString().trim() ?? '';
      if (text.isNotEmpty && !items.contains(text)) {
        items.add(text);
      }
    }
    return items;
  }

  static List<Ingredient> _parseIngredients(dynamic raw) {
    if (raw is List) {
      final out = <Ingredient>[];
      for (var i = 0; i < raw.length; i++) {
        final item = raw[i];
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final name = (map['name'] ?? map['displayName'] ?? '')
              .toString()
              .trim();
          if (name.isEmpty) continue;
          final display = (map['displayName'] ?? name).toString().trim();
          final qty = map['quantity'] is num
              ? (map['quantity'] as num).toDouble()
              : (double.tryParse(map['quantity']?.toString() ?? '') ?? 1.0);
          final unit = (map['unit'] ?? '').toString().trim();
          final note = map['note']?.toString().trim();
          out.add(
            Ingredient(
              id: map['id']?.toString().trim().isNotEmpty == true
                  ? map['id'].toString().trim()
                  : 'ing_${i + 1}',
              name: name,
              displayName: display,
              quantity: qty,
              unit: unit,
              note: note != null && note.isNotEmpty ? note : null,
              ingredientId: map['ingredientId']?.toString(),
            ),
          );
        } else if (item != null) {
          final parsed = _parseIngredientLine(item.toString(), out.length);
          if (parsed != null) out.add(parsed);
        }
      }
      return out;
    }

    if (raw is String) {
      final out = <Ingredient>[];
      for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
        final parsed = _parseIngredientLine(rawLine, out.length);
        if (parsed != null) out.add(parsed);
      }
      return out;
    }

    return const [];
  }

  static Ingredient? _parseIngredientLine(String rawLine, int index) {
    var line = rawLine.trim().replaceFirst(_leadingBulletRe, '').trim();
    if (line.isEmpty) return null;
    if (line.endsWith(':') && line.length < 48) {
      // Section header like "For the sauce:" — skip if non-ingredient heading.
      return null;
    }

    double quantity = 1.0;
    String rest = line;
    var foundQty = false;

    for (final entry in _unicodeFractions.entries) {
      if (rest.startsWith(entry.key)) {
        quantity = entry.value;
        rest = rest.substring(entry.key.length).trim();
        foundQty = true;
        break;
      }
    }

    if (!foundQty) {
      final mixed = _mixedFractionRe.firstMatch(rest);
      if (mixed != null) {
        final whole = double.parse(mixed.group(1)!);
        final numPart = double.parse(mixed.group(2)!);
        final denPart = double.parse(mixed.group(3)!);
        quantity = denPart > 0 ? whole + (numPart / denPart) : whole;
        rest = rest.substring(mixed.end).trim();
        foundQty = true;
      }
    }

    if (!foundQty) {
      final frac = _fractionRe.firstMatch(rest);
      if (frac != null) {
        final numPart = double.parse(frac.group(1)!);
        final denPart = double.parse(frac.group(2)!);
        quantity = denPart > 0 ? numPart / denPart : 1.0;
        rest = rest.substring(frac.end).trim();
        foundQty = true;
      }
    }

    if (!foundQty) {
      final dec = _decimalRe.firstMatch(rest);
      if (dec != null) {
        final normalized = dec.group(1)!.replaceAll(',', '.');
        final parsed = double.tryParse(normalized);
        if (parsed != null && parsed > 0) {
          quantity = parsed;
          rest = rest.substring(dec.end).trim();
          foundQty = true;
        }
      }
    }

    var unit = '';
    if (foundQty && rest.isNotEmpty) {
      final firstSpace = rest.indexOf(RegExp(r'\s+'));
      if (firstSpace > 0) {
        final candidateUnit = rest
            .substring(0, firstSpace)
            .replaceAll('.', '')
            .toLowerCase();
        if (_knownUnits.contains(candidateUnit)) {
          unit = rest.substring(0, firstSpace).trim();
          rest = rest.substring(firstSpace).trim();
        }
      }
    }

    String? note;
    final parenMatch = RegExp(r'\(([^)]+)\)\s*$').firstMatch(rest);
    if (parenMatch != null) {
      note = parenMatch.group(1)?.trim();
      rest = rest.substring(0, parenMatch.start).trim();
    } else {
      final commaIdx = rest.indexOf(',');
      if (commaIdx > 1 && commaIdx < rest.length - 1) {
        note = rest.substring(commaIdx + 1).trim();
        rest = rest.substring(0, commaIdx).trim();
      }
    }

    final cleanName = rest.isEmpty ? line : rest;
    return Ingredient(
      id: 'ing_${index + 1}',
      name: cleanName,
      displayName: cleanName,
      quantity: quantity,
      unit: unit,
      note: note != null && note.isNotEmpty ? note : null,
    );
  }

  static List<Step> _parseSteps(dynamic raw) {
    if (raw is List) {
      final out = <Step>[];
      for (final item in raw) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final instruction = (map['instruction'] ?? map['text'] ?? '')
              .toString()
              .trim();
          if (instruction.isEmpty) continue;
          final timers = <int>[];
          if (map['timers'] is List) {
            for (final t in map['timers'] as List) {
              if (t is num && t.toInt() > 0) timers.add(t.toInt());
            }
          } else {
            timers.addAll(_extractTimersSeconds(instruction));
          }
          out.add(
            Step(
              index: out.length,
              instruction: instruction,
              timers: timers,
              imageUrls: _parseStringList(map['imageUrls']),
              videoUrls: _parseStringList(map['videoUrls']),
              videoTimestamp: (map['videoTimestamp'] as num?)?.toInt(),
              videoEndTimestamp: (map['videoEndTimestamp'] as num?)?.toInt(),
            ),
          );
        } else if (item != null) {
          final text = item.toString().trim().replaceFirst(_stepPrefixRe, '');
          if (text.isNotEmpty) {
            out.add(
              Step(
                index: out.length,
                instruction: text,
                timers: _extractTimersSeconds(text),
              ),
            );
          }
        }
      }
      return out;
    }

    if (raw is String) {
      final lines = raw
          .split(RegExp(r'\r?\n+'))
          .map((line) => line.trim().replaceFirst(_stepPrefixRe, '').trim())
          .where((line) => line.isNotEmpty)
          .toList();
      return [
        for (var i = 0; i < lines.length; i++)
          Step(
            index: i,
            instruction: lines[i],
            timers: _extractTimersSeconds(lines[i]),
          ),
      ];
    }

    return const [];
  }

  static List<int> _extractTimersSeconds(String text) {
    final timers = <int>[];
    for (final match in _timerRe.allMatches(text)) {
      final amount = int.tryParse(match.group(1) ?? '');
      if (amount == null || amount <= 0) continue;
      final unit = (match.group(2) ?? '').toLowerCase();
      int seconds;
      if (unit.startsWith('h') || unit == 'jam') {
        seconds = amount * 3600;
      } else if (unit.startsWith('s') || unit == 'detik') {
        seconds = amount;
      } else {
        seconds = amount * 60;
      }
      if (!timers.contains(seconds)) {
        timers.add(seconds);
      }
    }
    return timers;
  }
}
