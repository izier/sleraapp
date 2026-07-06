// ignore_for_file: experimental_member_use

import 'dart:convert';

import 'package:slera/core/utils/logger.dart';
import 'package:firebase_ai/firebase_ai.dart';

import 'ai_service.dart';

class GeminiRecipeParser implements AIService {
  GeminiRecipeParser(this._model, this._templateId);

  final TemplateGenerativeModel _model;
  final String _templateId;

  @override
  Future<Map<String, dynamic>> process(String input, {String? locale}) async {
    Logger.log('PARSER: Using recipe template ID: $_templateId');

    final response = await _model.generateContent(
      _templateId,
      inputs: {
        'recipeEvidence': input,
        'locale': (locale != null && locale.trim().isNotEmpty) ? locale : 'en',
      },
    );

    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('Empty response from AI');
    }

    final decoded = _decodeJsonObject(text);
    return decoded;
  }

  @override
  Future<List<String>> generateTags(String title, String description) async {
    final response = await _model.generateContent(
      _templateId,
      inputs: {
        'recipeEvidence':
            '''
Generate tags for this recipe.
Title: $title
Description: $description
Return ONLY a JSON array of strings.
''',
        'locale': 'en',
      },
    );

    final text = response.text;
    if (text == null || text.trim().isEmpty) return const [];

    try {
      final decoded = _decodeAnyJson(text);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}

    return const [];
  }

  Map<String, dynamic> _decodeJsonObject(String rawText) {
    final decoded = _decodeAnyJson(rawText);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
    throw FormatException(
      'AI returned JSON, but it was not an object. Preview: ${_preview(rawText)}',
    );
  }

  dynamic _decodeAnyJson(String rawText) {
    final candidates = _jsonCandidates(rawText);

    FormatException? lastError;
    for (final candidate in candidates) {
      try {
        return json.decode(candidate);
      } on FormatException catch (e) {
        lastError = e;
      }
    }

    throw FormatException(
      'Could not decode AI JSON. Preview: ${_preview(rawText)}',
      lastError?.source,
      lastError?.offset,
    );
  }

  List<String> _jsonCandidates(String rawText) {
    var text = rawText.trim();
    final candidates = <String>[];

    if (text.isNotEmpty) candidates.add(text);

    // Handles ```json, ```JSON, and plain fenced blocks.
    final fenceMatch = RegExp(
      r'```(?:json)?\s*([\s\S]*?)\s*```',
      caseSensitive: false,
    ).firstMatch(text);
    if (fenceMatch != null) {
      final fenced = fenceMatch.group(1)?.trim();
      if (fenced != null && fenced.isNotEmpty) candidates.add(fenced);
    }

    final objectCandidate = _sliceBalancedJson(text, '{', '}');
    if (objectCandidate != null) candidates.add(objectCandidate);

    final arrayCandidate = _sliceBalancedJson(text, '[', ']');
    if (arrayCandidate != null) candidates.add(arrayCandidate);

    // Remove duplicate candidates while preserving order.
    final seen = <String>{};
    return [
      for (final candidate in candidates)
        if (seen.add(candidate)) candidate,
    ];
  }

  String? _sliceBalancedJson(String text, String open, String close) {
    final start = text.indexOf(open);
    if (start == -1) return null;

    var depth = 0;
    var inString = false;
    var escaped = false;

    for (var i = start; i < text.length; i++) {
      final char = text[i];

      if (escaped) {
        escaped = false;
        continue;
      }

      if (char == r'\') {
        escaped = true;
        continue;
      }

      if (char == '"') {
        inString = !inString;
        continue;
      }

      if (inString) continue;

      if (char == open) depth++;
      if (char == close) depth--;

      if (depth == 0) {
        return text.substring(start, i + 1).trim();
      }
    }

    return null;
  }

  String _preview(String value) {
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 240) return normalized;
    return '${normalized.substring(0, 240)}...';
  }
}
