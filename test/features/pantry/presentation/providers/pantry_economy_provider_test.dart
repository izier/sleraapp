import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_economy_provider.dart';

void main() {
  group('HouseholdPantryEconomy Calculation Tests', () {
    final now = DateTime(2026, 9, 17, 12, 0);

    test('computes total inventory valuation from explicit purchase prices and category fallbacks', () {
      final lines = [
        PantryLine(
          id: 'p1',
          householdId: 'h1',
          ingredientId: 'chicken_breast',
          displayName: 'Dada Ayam',
          quantityValue: 500,
          quantityUnit: 'g',
          unitFamily: UnitFamily.mass,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          category: 'Meat',
          lastPurchasePrice: 42000.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p2',
          householdId: 'h1',
          ingredientId: 'spinach',
          displayName: 'Bayam',
          quantityValue: 1,
          quantityUnit: 'ikat',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.8,
          identityConfidence: 1.0,
          category: 'Produce',
          lastPurchasePrice: null, // Fallback produce: 8000
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p3',
          householdId: 'h1',
          ingredientId: 'fresh_milk',
          displayName: 'Susu Segar',
          quantityValue: 1,
          quantityUnit: 'l',
          unitFamily: UnitFamily.volume,
          quantityConfidence: 0.9,
          identityConfidence: 1.0,
          category: 'Dairy',
          lastPurchasePrice: null, // Fallback dairy: 20000
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ];

      final economy = computeHouseholdPantryEconomy(
        lines: lines,
        currency: 'IDR',
        now: now,
      );

      expect(economy.totalItemCount, 3);
      // 42000 + 8000 + 20000 = 70000
      expect(economy.totalEstimatedValue, 70000.0);
    });

    test('computes rescued food waste metrics from leftovers and expiring perishables', () {
      final lines = [
        PantryLine(
          id: 'p_leftover',
          householdId: 'h1',
          ingredientId: 'leftover_curry',
          displayName: 'Kari Ayam Semalam',
          quantityValue: 2,
          quantityUnit: 'porsi',
          unitFamily: UnitFamily.count,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          category: 'Leftovers',
          lastPurchasePrice: 30000.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p_expiring_soon',
          householdId: 'h1',
          ingredientId: 'tofu',
          displayName: 'Tahu Putih',
          quantityValue: 4,
          quantityUnit: 'pcs',
          unitFamily: UnitFamily.count,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          category: 'Produce',
          lastPurchasePrice: 6000.0,
          expirationExpected: now.add(const Duration(days: 1)), // Expiring in 1 day
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p_safe_produce',
          householdId: 'h1',
          ingredientId: 'carrot',
          displayName: 'Wortel',
          quantityValue: 3,
          quantityUnit: 'pcs',
          unitFamily: UnitFamily.count,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          category: 'Produce',
          expirationExpected: now.add(const Duration(days: 14)), // Not expiring soon
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ];

      final economy = computeHouseholdPantryEconomy(
        lines: lines,
        currency: 'IDR',
        now: now,
      );

      // Leftover servings (2) + Expiring soon tofu (1) = 3 rescued servings
      expect(economy.rescuedServingsCount, 3);
      // Leftover val (30000) + Tahu val (6000) = 36000
      expect(economy.rescuedValue, 36000.0);
    });

    test('classifies core 3 staples into Secure, Low, and Empty states', () {
      // 1. All empty
      final emptyEconomy = computeHouseholdPantryEconomy(
        lines: const [],
        currency: 'IDR',
        now: now,
      );
      expect(emptyEconomy.riceStaple.health, StapleHealth.empty);
      expect(emptyEconomy.eggStaple.health, StapleHealth.empty);
      expect(emptyEconomy.oilStaple.health, StapleHealth.empty);
      expect(emptyEconomy.hasAnyEmptyStaple, isTrue);
      expect(emptyEconomy.isAllSecure, isFalse);

      // 2. Rice secure, Eggs low confidence, Oil/Alliums low quantity
      final mixedLines = [
        PantryLine(
          id: 'p_rice',
          householdId: 'h1',
          ingredientId: 'beras_putih',
          displayName: 'Beras Pandan Wangi',
          quantityValue: 5,
          quantityUnit: 'kg',
          unitFamily: UnitFamily.mass,
          quantityConfidence: 0.95,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p_eggs',
          householdId: 'h1',
          ingredientId: 'telur_ayam',
          displayName: 'Telur Ayam',
          quantityValue: 6,
          quantityUnit: 'butir',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.25, // Decayed confidence -> Low
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p_oil',
          householdId: 'h1',
          ingredientId: 'cooking_oil',
          displayName: 'Minyak Goreng',
          quantityValue: 0.5, // <= 1.0 -> Low
          quantityUnit: 'liter',
          unitFamily: UnitFamily.volume,
          quantityConfidence: 0.8,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ];

      final mixedEconomy = computeHouseholdPantryEconomy(
        lines: mixedLines,
        currency: 'IDR',
        now: now,
      );

      expect(mixedEconomy.riceStaple.health, StapleHealth.secure);
      expect(mixedEconomy.eggStaple.health, StapleHealth.low);
      expect(mixedEconomy.oilStaple.health, StapleHealth.low);
      expect(mixedEconomy.hasAnyEmptyStaple, isFalse);
      expect(mixedEconomy.isAllSecure, isFalse);

      // 3. Fully secure staples
      final secureLines = [
        PantryLine(
          id: 'p_rice',
          householdId: 'h1',
          ingredientId: 'beras_putih',
          displayName: 'Beras',
          quantityValue: 5,
          quantityUnit: 'kg',
          unitFamily: UnitFamily.mass,
          quantityConfidence: 0.9,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p_eggs',
          householdId: 'h1',
          ingredientId: 'telur_ayam',
          displayName: 'Telur Ayam',
          quantityValue: 10,
          quantityUnit: 'butir',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.9,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
        PantryLine(
          id: 'p_oil',
          householdId: 'h1',
          ingredientId: 'bawang_putih',
          displayName: 'Bawang Putih',
          quantityValue: 5,
          quantityUnit: 'siung',
          unitFamily: UnitFamily.count,
          quantityConfidence: 0.8,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ];

      final secureEconomy = computeHouseholdPantryEconomy(
        lines: secureLines,
        currency: 'IDR',
        now: now,
      );

      expect(secureEconomy.riceStaple.health, StapleHealth.secure);
      expect(secureEconomy.eggStaple.health, StapleHealth.secure);
      expect(secureEconomy.oilStaple.health, StapleHealth.secure);
      expect(secureEconomy.hasAnyEmptyStaple, isFalse);
      expect(secureEconomy.isAllSecure, isTrue);
    });
  });
}
