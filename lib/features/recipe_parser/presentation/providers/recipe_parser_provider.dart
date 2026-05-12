import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/ai/ai_providers.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/step.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';

enum RecipeParserStatus { idle, checkingDuplicate, processing, success, error }

class RecipeParserState {
  const RecipeParserState({
    this.status = RecipeParserStatus.idle,
    this.parsedRecipe,
    this.error,
    this.input = '',
    this.sourceUrl,
    this.reusedExistingRecipe = false,
  });

  final RecipeParserStatus status;
  final Recipe? parsedRecipe;
  final String? error;
  final String input;
  final String? sourceUrl;
  final bool reusedExistingRecipe;

  bool get isBusy =>
      status == RecipeParserStatus.checkingDuplicate ||
      status == RecipeParserStatus.processing;

  RecipeParserState copyWith({
    RecipeParserStatus? status,
    Recipe? parsedRecipe,
    String? error,
    String? input,
    String? sourceUrl,
    bool? reusedExistingRecipe,
    bool clearRecipe = false,
    bool clearError = false,
    bool clearSourceUrl = false,
  }) {
    return RecipeParserState(
      status: status ?? this.status,
      parsedRecipe: clearRecipe ? null : parsedRecipe ?? this.parsedRecipe,
      error: clearError ? null : error ?? this.error,
      input: input ?? this.input,
      sourceUrl: clearSourceUrl ? null : sourceUrl ?? this.sourceUrl,
      reusedExistingRecipe: reusedExistingRecipe ?? this.reusedExistingRecipe,
    );
  }
}

final recipeParserControllerProvider =
    NotifierProvider<RecipeParserController, RecipeParserState>(
      RecipeParserController.new,
    );

class RecipeParserController extends Notifier<RecipeParserState> {
  int _parseGeneration = 0;

  @override
  RecipeParserState build() {
    return const RecipeParserState();
  }

  Future<void> parse(String input, {String? locale}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final generation = ++_parseGeneration;
    final sourceUrl = _extractFirstUrl(trimmed);

    state = RecipeParserState(
      status: sourceUrl == null
          ? RecipeParserStatus.processing
          : RecipeParserStatus.checkingDuplicate,
      input: trimmed,
      sourceUrl: sourceUrl,
    );

    try {
      var parserInput = trimmed;
      if (sourceUrl != null) {
        final existing = await ref.read(findRecipeByUrlProvider)(sourceUrl);
        if (!_isCurrent(generation)) return;
        if (existing != null) {
          state = state.copyWith(
            status: RecipeParserStatus.success,
            parsedRecipe: existing,
            reusedExistingRecipe: true,
          );
          return;
        }

        final extraction = await ref
            .read(webRecipeExtractorProvider)
            .extract(sourceUrl);
        if (!_isCurrent(generation)) return;

        if (extraction == null && _isLinkOnlyInput(trimmed, sourceUrl)) {
          state = state.copyWith(
            status: RecipeParserStatus.error,
            error:
                'BUMBU could not read recipe content from this page yet. Try a text-based recipe page like Cookpad, or paste the recipe text with the link.',
            clearRecipe: true,
          );
          return;
        }

        if (extraction != null) {
          parserInput = [
            extraction.toPromptEvidence(),
            if (!_isLinkOnlyInput(trimmed, sourceUrl)) ...[
              'USER PROVIDED EXTRA TEXT:',
              trimmed,
            ],
          ].join('\n');
        }

        state = state.copyWith(status: RecipeParserStatus.processing);
      }

      final parser = ref.read(aiServiceProvider);
      final result = await parser.process(parserInput, locale: locale);
      if (!_isCurrent(generation)) return;
      if (result['needsMoreContent'] == true) {
        state = state.copyWith(
          status: RecipeParserStatus.error,
          error:
              result['reason']?.toString() ??
              'Paste the caption, recipe text, or shared content from the source.',
          clearRecipe: true,
        );
        return;
      }

      final recipe = _recipeFromResult(
        result,
        input: trimmed,
        detectedSourceUrl: sourceUrl,
        fallbackLanguage: locale ?? 'en',
      );
      if (recipe.ingredients.isEmpty || recipe.steps.isEmpty) {
        state = state.copyWith(
          status: RecipeParserStatus.error,
          error:
              'The parser could not find enough real recipe content. Paste the caption, ingredients, or steps from the source.',
          clearRecipe: true,
        );
        return;
      }

      state = state.copyWith(
        status: RecipeParserStatus.success,
        parsedRecipe: recipe,
        reusedExistingRecipe: false,
      );
    } catch (e) {
      if (!_isCurrent(generation)) return;
      state = state.copyWith(
        status: RecipeParserStatus.error,
        error: e.toString(),
        clearRecipe: true,
      );
    }
  }

  void reset() {
    _parseGeneration++;
    state = const RecipeParserState();
  }

  bool _isCurrent(int generation) => generation == _parseGeneration;

  Recipe _recipeFromResult(
    Map<String, dynamic> result, {
    required String input,
    required String? detectedSourceUrl,
    required String fallbackLanguage,
  }) {
    final ingredients = <Ingredient>[];
    final parsedIngredients = result['ingredients'];
    if (parsedIngredients is List) {
      for (final item in parsedIngredients) {
        if (item is! Map) continue;
        final qty = double.tryParse(item['quantity']?.toString() ?? '1') ?? 1.0;
        final unit = item['unit']?.toString() ?? '';
        final name = item['name']?.toString() ?? '';
        if (name.trim().isEmpty) continue;

        ingredients.add(
          Ingredient(
            id:
                DateTime.now().microsecondsSinceEpoch.toString() +
                ingredients.length.toString(),
            name: name,
            displayName: '$qty $unit $name'.trim(),
            quantity: qty,
            unit: unit,
          ),
        );
      }
    }

    final steps = <Step>[];
    final parsedSteps = result['steps'];
    if (parsedSteps is List) {
      for (var i = 0; i < parsedSteps.length; i++) {
        final instruction = parsedSteps[i].toString().trim();
        if (instruction.isEmpty) continue;
        steps.add(Step(index: steps.length, instruction: instruction));
      }
    }

    final sourceUrl = detectedSourceUrl;
    final originalLanguage =
        result['originalLanguage']?.toString().trim().isNotEmpty == true
        ? result['originalLanguage'].toString().trim()
        : fallbackLanguage;

    return Recipe(
      id: '',
      title: result['title']?.toString() ?? 'Untitled Recipe',
      description: result['description']?.toString() ?? '',
      ingredients: ingredients,
      steps: steps,
      authorId: 'external_source',
      createdAt: DateTime.now(),
      servings: (result['servings'] as num?)?.toInt() ?? 1,
      sourceType: 'imported',
      sourceUrl: sourceUrl,
      sourceAuthor: _cleanNullableText(result['sourceAuthor']),
      originalLanguage: originalLanguage,
    );
  }

  String? _extractFirstUrl(String input) {
    final match = RegExp(r'https?:\/\/[^\s]+').firstMatch(input);
    return match?.group(0)?.replaceAll(RegExp(r'[),.]+$'), '');
  }

  bool _isLinkOnlyInput(String input, String sourceUrl) {
    final withoutUrl = input.replaceFirst(sourceUrl, '').trim();
    return withoutUrl.isEmpty;
  }

  String? _cleanNullableText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    final lower = text.toLowerCase();
    if (lower == 'null' ||
        lower == 'unknown' ||
        lower == 'original creator name' ||
        lower == 'creator' ||
        lower == 'source author') {
      return null;
    }
    return text;
  }
}
