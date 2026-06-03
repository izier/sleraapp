import 'package:bumbu/features/recipe_parser/domain/services/recipe_import_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('recipeImportUrlFromInput', () {
    test('accepts exactly one http or https URL', () {
      expect(
        recipeImportUrlFromInput(' https://example.com/recipe '),
        'https://example.com/recipe',
      );
      expect(
        recipeImportUrlFromInput('http://example.com/recipe.'),
        'http://example.com/recipe',
      );
    });

    test('rejects text-only and mixed text plus URL input', () {
      expect(recipeImportUrlFromInput('2 eggs and flour'), isNull);
      expect(
        recipeImportUrlFromInput('Recipe: https://example.com/recipe'),
        isNull,
      );
      expect(
        recipeImportUrlFromInput('https://example.com/recipe ingredients'),
        isNull,
      );
    });

    test('rejects unsupported URL schemes', () {
      expect(recipeImportUrlFromInput('ftp://example.com/recipe'), isNull);
      expect(recipeImportUrlFromInput('example.com/recipe'), isNull);
    });
  });
}
