import 'package:slera/features/activity/presentation/providers/latest_recipe_note_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('latestRecipeNoteFromRatingDocs', () {
    test('returns the first non-empty trimmed note', () {
      final note = latestRecipeNoteFromRatingDocs([
        {'notes': '   '},
        {'notes': ' Loved this with extra sambal. '},
        {'notes': 'Older note'},
      ]);

      expect(note, 'Loved this with extra sambal.');
    });

    test('returns null when no notes are present', () {
      expect(
        latestRecipeNoteFromRatingDocs([
          {'rating': 5},
          {'notes': ''},
        ]),
        isNull,
      );
    });
  });
}
