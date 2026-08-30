import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/domain/entities/taste_rescue_item.dart';
import 'package:slera/features/cooking/domain/services/taste_rescue_catalog.dart';

void main() {
  group('TasteRescueCatalog Tests', () {
    test('English categories contains all 10 problem types with solutions', () {
      final categories = TasteRescueCatalog.getCategories(isIndonesian: false);
      expect(categories.length, equals(10));

      final problems = categories.map((c) => c.problem).toSet();
      expect(problems, containsAll(TasteRescueProblem.values));

      for (final cat in categories) {
        expect(cat.label.isNotEmpty, isTrue);
        expect(cat.subtitle.isNotEmpty, isTrue);
        expect(cat.emoji.isNotEmpty, isTrue);
        expect(cat.solutions.isNotEmpty, isTrue);
        for (final sol in cat.solutions) {
          expect(sol.id.isNotEmpty, isTrue);
          expect(sol.title.isNotEmpty, isTrue);
          expect(sol.mechanism.isNotEmpty, isTrue);
          expect(sol.actionInstruction.isNotEmpty, isTrue);
        }
      }
    });

    test('Indonesian categories contains all 10 problem types with localized text', () {
      final categories = TasteRescueCatalog.getCategories(isIndonesian: true);
      expect(categories.length, equals(10));

      for (final cat in categories) {
        expect(cat.label.isNotEmpty, isTrue);
        expect(cat.solutions.isNotEmpty, isTrue);
      }

      final salty = TasteRescueCatalog.getCategoryForProblem(
        TasteRescueProblem.tooSalty,
        isIndonesian: true,
      );
      expect(salty, isNotNull);
      expect(salty!.label, equals('Terlalu Asin'));
    });

    test('detectProblemFromVoiceQuery identifies English voice queries', () {
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('help it is too salty'),
        equals(TasteRescueProblem.tooSalty),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('this soup is too spicy'),
        equals(TasteRescueProblem.tooSpicy),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('sauce too runny and watery'),
        equals(TasteRescueProblem.sauceTooRunny),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('the pot is burnt on bottom'),
        equals(TasteRescueProblem.burntBottom),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('meat is dry and tough'),
        equals(TasteRescueProblem.dryMeat),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('soup is too oily and greasy'),
        equals(TasteRescueProblem.tooOily),
      );
    });

    test('detectProblemFromVoiceQuery identifies Indonesian voice queries', () {
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('kuahnya keasinan banget'),
        equals(TasteRescueProblem.tooSalty),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('masakannya kepedasan'),
        equals(TasteRescueProblem.tooSpicy),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('kuah soto terlalu encer'),
        equals(TasteRescueProblem.sauceTooRunny),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('panci gosong di bawah'),
        equals(TasteRescueProblem.burntBottom),
      );
      expect(
        TasteRescueCatalog.detectProblemFromVoiceQuery('gulai terlalu berminyak'),
        equals(TasteRescueProblem.tooOily),
      );
    });
  });
}
