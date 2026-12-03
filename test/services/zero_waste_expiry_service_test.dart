import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/services/ai/zero_waste_expiry_service.dart';

void main() {
  group('ZeroWasteExpiryService Unit Tests', () {
    late ZeroWasteExpiryService service;
    late DateTime now;

    setUp(() {
      service = const ZeroWasteExpiryService();
      now = DateTime(2026, 8, 1, 12, 0);
    });

    test('filters items expiring within specified days', () {
      final pantry = [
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
          expirationExpected: now.add(const Duration(days: 2)),
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: '2',
          householdId: 'h1',
          ingredientId: 'rice',
          displayName: 'Rice',
          quantityValue: 1,
          quantityUnit: 'kg',
          unitFamily: UnitFamily.mass,
          quantityConfidence: 1,
          identityConfidence: 1,
          expirationExpected: now.add(const Duration(days: 30)),
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ];

      final expiring = service.getExpiringPantryItems(pantry, withinDays: 7, now: now);
      expect(expiring.length, equals(1));
      expect(expiring.first.displayName, equals('Milk'));
    });

    test('calculates rescue points correctly', () {
      expect(service.calculateRescuePoints(0), equals(0));
      expect(service.calculateRescuePoints(1), equals(20));
      expect(service.calculateRescuePoints(3), equals(60));
    });

    test('formats badge labels by urgency', () {
      expect(
        service.getExpiryBadgeLabel(now.subtract(const Duration(days: 1)), now: now),
        contains('Expired'),
      );
      expect(
        service.getExpiryBadgeLabel(now, now: now),
        contains('Expires Today'),
      );
      expect(
        service.getExpiryBadgeLabel(now.add(const Duration(days: 1)), now: now),
        contains('Expires Tomorrow'),
      );
      expect(
        service.getExpiryBadgeLabel(now.add(const Duration(days: 3)), now: now),
        contains('Expires in 3 days'),
      );
    });
  });
}
