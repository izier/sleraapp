import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/confidence_level.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/domain/services/pantry_projection_service.dart';

void main() {
  group('PantryProjectionService', () {
    const service = PantryProjectionService();
    final now = DateTime(2026, 9, 16, 12, 0);

    test('creates new pantry line with storage-aware defaults', () {
      final line = service.mergeSmartParseAdd(
        householdId: 'house_1',
        draft: (
          name: 'Chicken Breast',
          amount: 500,
          unit: 'g',
          confidence: ConfidenceLevel.high,
        ),
        existing: null,
        now: now,
      );

      expect(line.displayName, 'chicken breast');
      expect(line.ingredientId, 'chicken_breast');
      expect(line.category, 'Protein');
      expect(line.storageType, 'Fridge');
      expect(line.shelfLifeDays, 3);
      expect(line.quantityValue, 500);
      expect(line.quantityUnit, 'g');
      expect(line.unitFamily, UnitFamily.mass);
    });

    test('preserves existing custom storageType and shelfLifeDays when merging updates', () {
      // Existing item set to Freezer with 120 days shelf life
      final existingFreezerBeef = PantryLine(
        id: 'beef',
        householdId: 'house_1',
        ingredientId: 'beef',
        displayName: 'daging sapi',
        quantityValue: 500,
        quantityUnit: 'g',
        unitFamily: UnitFamily.mass,
        category: 'Protein',
        storageType: 'Freezer',
        shelfLifeDays: 120,
        quantityConfidence: 0.9,
        identityConfidence: 0.95,
        lastEventAt: now.subtract(const Duration(days: 10)),
        lastUpdatedAt: now.subtract(const Duration(days: 10)),
      );

      final updated = service.mergeSmartParseAdd(
        householdId: 'house_1',
        draft: (
          name: 'daging sapi',
          amount: 500,
          unit: 'g',
          confidence: ConfidenceLevel.high,
        ),
        existing: existingFreezerBeef,
        now: now,
      );

      // Quantities merged (500g + 500g = 1000g or 1kg)
      expect(updated.quantityValue, 1.0);
      expect(updated.quantityUnit, 'kg');
      // Storage metadata preserved: NOT overwritten by Fridge / 3 days!
      expect(updated.storageType, 'Freezer');
      expect(updated.shelfLifeDays, 120);
      expect(updated.category, 'Protein');
    });

    test('findPulseCandidates ranks decayed items by category perishability and respects limit and dismissals', () {
      final chickenLine = PantryLine(
        id: 'chicken_1',
        householdId: 'h1',
        ingredientId: 'chicken',
        displayName: 'Ayam',
        category: 'Protein',
        quantityValue: 500,
        quantityUnit: 'g',
        unitFamily: UnitFamily.mass,
        quantityConfidence: 0.5,
        identityConfidence: 0.9,
        shelfLifeDays: 2,
        lastEventAt: now.subtract(const Duration(days: 3)),
        lastUpdatedAt: now.subtract(const Duration(days: 3)),
      );

      final tomatoLine = PantryLine(
        id: 'tomato_1',
        householdId: 'h1',
        ingredientId: 'tomato',
        displayName: 'Tomat',
        category: 'Produce',
        quantityValue: 3,
        quantityUnit: 'pcs',
        unitFamily: UnitFamily.count,
        quantityConfidence: 0.6,
        identityConfidence: 0.9,
        shelfLifeDays: 4,
        lastEventAt: now.subtract(const Duration(days: 5)),
        lastUpdatedAt: now.subtract(const Duration(days: 5)),
      );

      final saltLine = PantryLine(
        id: 'salt_1',
        householdId: 'h1',
        ingredientId: 'salt',
        displayName: 'Garam',
        category: 'Spices',
        quantityValue: 200,
        quantityUnit: 'g',
        unitFamily: UnitFamily.mass,
        quantityConfidence: 0.4,
        identityConfidence: 0.9,
        shelfLifeDays: 30,
        lastEventAt: now.subtract(const Duration(days: 40)),
        lastUpdatedAt: now.subtract(const Duration(days: 40)),
      );

      final allLines = [saltLine, tomatoLine, chickenLine];

      final candidates = service.findPulseCandidates(allLines, limit: 2);
      expect(candidates.length, 2);
      // Protein (weight 3) ranked first, Produce (weight 2) ranked second
      expect(candidates[0].id, 'chicken_1');
      expect(candidates[1].id, 'tomato_1');

      // Test dismissedLineIds
      final candidatesWithDismissed = service.findPulseCandidates(
        allLines,
        limit: 2,
        dismissedLineIds: {'chicken_1'},
      );
      expect(candidatesWithDismissed.length, 2);
      expect(candidatesWithDismissed[0].id, 'tomato_1');
      expect(candidatesWithDismissed[1].id, 'salt_1');
    });
  });
}
