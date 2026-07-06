import 'package:slera/shared/utils/allergen_dictionary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AllergenDictionary', () {
    test('does not match pork prohibition for lamb recipes', () {
      expect(
        AllergenDictionary.matchesProhibition(
          'Pork',
          'roasted lamb shoulder with rosemary',
        ),
        isFalse,
      );
      expect(
        AllergenDictionary.matchesProhibition(
          'Pork',
          'sate kambing with kecap and shallot',
        ),
        isFalse,
      );
    });

    test('matches explicit pork terms and pork-derived gelatin only', () {
      expect(
        AllergenDictionary.matchesProhibition('Pork', 'smoked bacon'),
        isTrue,
      );
      expect(
        AllergenDictionary.matchesProhibition('Pork', 'pork gelatin'),
        isTrue,
      );
      expect(
        AllergenDictionary.matchesProhibition('Pork', 'plain gelatin'),
        isFalse,
      );
    });

    test('does not treat free-from text as a violation', () {
      expect(
        AllergenDictionary.matchesProhibition('Pork', 'pork-free broth'),
        isFalse,
      );
      expect(
        AllergenDictionary.matchesAllergy('peanuts', 'peanut free snack'),
        isFalse,
      );
    });
  });
}
