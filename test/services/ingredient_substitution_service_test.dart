import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/services/ai/ingredient_substitution_service.dart';

void main() {
  group('IngredientSubstitutionService Unit Tests', () {
    late IngredientSubstitutionService service;

    setUp(() {
      service = const IngredientSubstitutionService();
    });

    test('returns pre-computed substitutions for heavy cream', () {
      final subs = service.getSubstitutions('Heavy Cream', const []);
      expect(subs, isNotEmpty);
      expect(subs.any((s) => s.substitutedName.contains('Milk')), isTrue);
    });

    test('returns pre-computed substitutions for soy sauce', () {
      final subs = service.getSubstitutions('Soy Sauce', const []);
      expect(subs, isNotEmpty);
      expect(subs.any((s) => s.substitutedName.contains('Tamari')), isTrue);
    });

    test('identifies pantry available substitutes', () {
      final pantry = <PantryLine>[
        PantryLine(
          id: '1',
          householdId: 'h1',
          ingredientId: 'milk',
          displayName: 'Milk',
          quantityValue: 1,
          quantityUnit: 'l',
          unitFamily: UnitFamily.volume,
          quantityConfidence: 1,
          identityConfidence: 1,
          lastEventAt: DateTime.now(),
          lastUpdatedAt: DateTime.now(),
        ),
      ];

      final subs = service.getSubstitutions('Heavy Cream', pantry);
      expect(subs, isNotEmpty);
      expect(subs.first.isAvailableInPantry, isTrue);
    });

    test('returns cost-optimized substitutions for beef with estimated savings', () {
      final subs = service.getSubstitutions('daging sapi', const []);
      expect(subs, isNotEmpty);
      expect(subs.first.estimatedSavingsPercent, isNotNull);
      expect(subs.any((s) => s.substitutedName.contains('Ayam')), isTrue);
      expect(subs.any((s) => s.estimatedSavingsPercent == 60.0), isTrue);
    });

    test('returns cost-optimized substitutions for shallots / bawang merah', () {
      final subs = service.getSubstitutions('Bawang Merah', const []);
      expect(subs, isNotEmpty);
      expect(subs.any((s) => s.substitutedName.contains('Bombay')), isTrue);
      expect(subs.first.estimatedSavingsPercent, 40.0);
    });

    test('filters only cost-saving substitutions in getCostOptimizedSubstitutions', () {
      final costSubs = service.getCostOptimizedSubstitutions('mentega', const []);
      expect(costSubs, isNotEmpty);
      for (final sub in costSubs) {
        expect(sub.estimatedSavingsPercent, isNotNull);
        expect(sub.estimatedSavingsPercent!, greaterThan(0));
      }
    });
  });
}
