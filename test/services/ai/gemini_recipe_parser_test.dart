import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/ai/gemini_recipe_parser.dart';

void main() {
  group('GeminiRecipeParser URL detection', () {
    test('detects valid single http/https URLs', () {
      expect(
        GeminiRecipeParser.isSingleUrlForTesting(
          'https://cookpad.com/id/resep/26312856',
        ),
        isTrue,
      );
      expect(
        GeminiRecipeParser.isSingleUrlForTesting(
          'http://example.com/recipes/ayam-goreng',
        ),
        isTrue,
      );
    });

    test('rejects multiline strings and text with spaces', () {
      expect(
        GeminiRecipeParser.isSingleUrlForTesting(
          'https://cookpad.com/id/resep/26312856 with extra text',
        ),
        isFalse,
      );
      expect(
        GeminiRecipeParser.isSingleUrlForTesting(
          'https://cookpad.com\nhttps://other.com',
        ),
        isFalse,
      );
      expect(
        GeminiRecipeParser.isSingleUrlForTesting(
          '1 kg ayam\n2 siung bawang putih',
        ),
        isFalse,
      );
    });

    test('rejects non-http/https schemes and plain text', () {
      expect(
        GeminiRecipeParser.isSingleUrlForTesting('ftp://cookpad.com/recipe'),
        isFalse,
      );
      expect(
        GeminiRecipeParser.isSingleUrlForTesting('just a recipe title'),
        isFalse,
      );
    });
  });

  group('GeminiRecipeParser JSON decoding', () {
    test('decodes direct JSON object correctly', () {
      final jsonMap = {
        'needsMoreContent': false,
        'title': 'Ayam Goreng Lengkuas',
        'description': 'Ayam goreng gurih khas Minang',
        'originalLanguage': 'id',
        'servings': 4,
        'ingredients': [
          {
            'name': 'Ayam',
            'quantity': 1.0,
            'unit': 'ekor',
            'ingredientId': 'ayam',
          },
          {
            'name': 'Garam',
            'quantity': 0.0,
            'unit': 'secukupnya',
            'ingredientId': 'garam',
          },
        ],
        'steps': [
          {
            'instruction': 'Ungkep ayam selama 30 menit.',
            'timers': [1800],
            'imageUrls': [],
          },
        ],
      };

      final result = GeminiRecipeParser.decodeJsonObjectForTesting(
        jsonEncode(jsonMap),
      );

      expect(result['needsMoreContent'], isFalse);
      expect(result['title'], 'Ayam Goreng Lengkuas');
      expect(result['ingredients'], hasLength(2));
      expect(result['ingredients'][1]['quantity'], 0.0);
      expect(result['ingredients'][1]['unit'], 'secukupnya');
      expect(result['steps'][0]['timers'], [1800]);
    });

    test('extracts JSON from markdown code fence', () {
      const fenced = '''
Here is the extracted recipe:
```json
{
  "needsMoreContent": false,
  "title": "Sambal Matah",
  "ingredients": [
    {"name": "Cabai rawit", "quantity": 10.0, "unit": "buah", "ingredientId": "cabai_rawit"}
  ],
  "steps": [
    {"instruction": "Iris semua bahan halus.", "timers": []}
  ]
}
```
Hope you enjoy!
''';

      final result = GeminiRecipeParser.decodeJsonObjectForTesting(fenced);
      expect(result['title'], 'Sambal Matah');
      expect(result['ingredients'], hasLength(1));
      expect(result['ingredients'][0]['ingredientId'], 'cabai_rawit');
    });

    test('extracts JSON embedded in conversational text without fence', () {
      const embedded = '''
Sure! The recipe details are:
{"needsMoreContent": false, "title": "Es Teh Manis", "ingredients": [], "steps": []}
Let me know if you need more recipes!
''';

      final result = GeminiRecipeParser.decodeJsonObjectForTesting(embedded);
      expect(result['title'], 'Es Teh Manis');
      expect(result['needsMoreContent'], isFalse);
    });

    test('throws FormatException when input has no JSON object', () {
      expect(
        () => GeminiRecipeParser.decodeJsonObjectForTesting('No JSON here'),
        throwsFormatException,
      );
      expect(
        () => GeminiRecipeParser.decodeJsonObjectForTesting('["item1", "item2"]'),
        throwsFormatException,
      );
    });
  });
}
