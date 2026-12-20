import 'package:flutter_test/flutter_test.dart';
import 'package:slera/shared/utils/allergen_dictionary.dart';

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
      expect(
        AllergenDictionary.matchesAllergy('gluten', 'gluten-free flour blend'),
        isFalse,
      );
    });

    test('accurately verifies all 14 BPOM and global regulatory allergens', () {
      expect(AllergenDictionary.all14MajorAllergens.length, 14);

      // 1. Gluten
      expect(AllergenDictionary.matchesAllergy('gluten', 'Tepung terigu protein tinggi'), isTrue);
      expect(AllergenDictionary.matchesAllergy('gandum', 'Whole wheat pasta'), isTrue);

      // 2. Crustaceans
      expect(AllergenDictionary.matchesAllergy('crustaceans', 'Tumis udang windu pedas'), isTrue);
      expect(AllergenDictionary.matchesAllergy('krustasea', 'Kepiting saus padang'), isTrue);

      // 3. Eggs
      expect(AllergenDictionary.matchesAllergy('egg', 'Omelet telur bebek'), isTrue);
      expect(AllergenDictionary.matchesAllergy('telur', 'Japanese egg mayo sandwich'), isTrue);

      // 4. Fish
      expect(AllergenDictionary.matchesAllergy('fish', 'Ikan salmon panggang'), isTrue);
      expect(AllergenDictionary.matchesAllergy('ikan', 'Grilled mackerel'), isTrue);

      // 5. Peanuts
      expect(AllergenDictionary.matchesAllergy('peanuts', 'Sate ayam bumbu kacang'), isTrue);
      expect(AllergenDictionary.matchesAllergy('kacang tanah', 'Peanut butter cookies'), isTrue);

      // 6. Soybeans
      expect(AllergenDictionary.matchesAllergy('soy', 'Tahu bacem dan tempe goreng'), isTrue);
      expect(AllergenDictionary.matchesAllergy('kedelai', 'Organic edamame bowl'), isTrue);

      // 7. Milk
      expect(AllergenDictionary.matchesAllergy('milk', 'Susu kental manis'), isTrue);
      expect(AllergenDictionary.matchesAllergy('susu', 'Cheddar cheese sauce'), isTrue);

      // 8. Tree nuts
      expect(AllergenDictionary.matchesAllergy('tree nuts', 'Kacang mete oven'), isTrue);
      expect(AllergenDictionary.matchesAllergy('kacang pohon', 'Almond milk smoothie'), isTrue);

      // 9. Celery
      expect(AllergenDictionary.matchesAllergy('celery', 'Sup ayam dengan seledri'), isTrue);
      expect(AllergenDictionary.matchesAllergy('seledri', 'Crunchy celery stalks'), isTrue);

      // 10. Mustard
      expect(AllergenDictionary.matchesAllergy('mustard', 'Saus mustar dijon'), isTrue);
      expect(AllergenDictionary.matchesAllergy('mustar', 'Biji sesawi kuning'), isTrue);

      // 11. Sesame
      expect(AllergenDictionary.matchesAllergy('sesame', 'Taburan biji wijen sangrai'), isTrue);
      expect(AllergenDictionary.matchesAllergy('wijen', 'Pure sesame oil'), isTrue);

      // 12. Sulphites
      expect(AllergenDictionary.matchesAllergy('sulphites', 'Pengawet sulfit'), isTrue);
      expect(AllergenDictionary.matchesAllergy('sulfit', 'Wine with sulphur dioxide'), isTrue);

      // 13. Lupin
      expect(AllergenDictionary.matchesAllergy('lupin', 'Tepung lupin panggang'), isTrue);

      // 14. Molluscs
      expect(AllergenDictionary.matchesAllergy('molluscs', 'Cumi saus tiram'), isTrue);
      expect(AllergenDictionary.matchesAllergy('moluska', 'Kerang hijau rebus'), isTrue);

      // Seafood prohibition covers fish, shellfish, and sauces for vegan/vegetarian filtering
      expect(AllergenDictionary.matchesProhibition('seafood', 'Grilled salmon fillet'), isTrue);
      expect(AllergenDictionary.matchesProhibition('seafood', 'Ikan bakar kecap'), isTrue);
      expect(AllergenDictionary.matchesProhibition('seafood', 'Nasi goreng terasi'), isTrue);
      expect(AllergenDictionary.matchesProhibition('seafood', 'Tofu stir fry with garlic'), isFalse);
    });

    test('matchDietaryRisks matches single-argument calls with one normalization pass', () {
      const haystack = 'Sup udang cream dengan smoked bacon dan peanut free snack';
      const allergies = ['crustaceans', 'milk', 'peanuts', 'sesame'];
      const prohibitions = ['Pork', 'vegan'];

      final risks = AllergenDictionary.matchDietaryRisks(
        haystack: haystack,
        allergies: allergies,
        prohibitions: prohibitions,
      );

      expect(
        risks.allergies,
        allergies.where((a) => AllergenDictionary.matchesAllergy(a, haystack)).toList(),
      );
      expect(
        risks.prohibitions,
        prohibitions
            .where((p) => AllergenDictionary.matchesProhibition(p, haystack))
            .toList(),
      );
      expect(risks.allergies, containsAll(['crustaceans', 'milk']));
      expect(risks.allergies, isNot(contains('peanuts')));
      expect(risks.prohibitions, contains('Pork'));
    });
  });
}
