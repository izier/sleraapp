import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../domain/entities/pantry_line.dart';
import 'pantry_providers.dart';

enum StapleHealth {
  secure,
  low,
  empty,
}

class StapleStockStatus {
  const StapleStockStatus({
    required this.name,
    required this.slug,
    required this.health,
    this.matchedLine,
    required this.suggestedName,
    required this.suggestedUnit,
  });

  final String name;
  final String slug;
  final StapleHealth health;
  final PantryLine? matchedLine;
  final String suggestedName;
  final String suggestedUnit;
}

class HouseholdPantryEconomy {
  const HouseholdPantryEconomy({
    required this.totalEstimatedValue,
    required this.totalItemCount,
    required this.rescuedValue,
    required this.rescuedServingsCount,
    required this.currency,
    required this.riceStaple,
    required this.eggStaple,
    required this.oilStaple,
  });

  factory HouseholdPantryEconomy.empty({String currency = 'IDR'}) {
    return HouseholdPantryEconomy(
      totalEstimatedValue: 0.0,
      totalItemCount: 0,
      rescuedValue: 0.0,
      rescuedServingsCount: 0,
      currency: currency,
      riceStaple: const StapleStockStatus(
        name: 'Rice',
        slug: 'rice',
        health: StapleHealth.empty,
        suggestedName: 'Beras',
        suggestedUnit: 'kg',
      ),
      eggStaple: const StapleStockStatus(
        name: 'Eggs',
        slug: 'eggs',
        health: StapleHealth.empty,
        suggestedName: 'Telur Ayam',
        suggestedUnit: 'butir',
      ),
      oilStaple: const StapleStockStatus(
        name: 'Oil & Alliums',
        slug: 'cooking_base',
        health: StapleHealth.empty,
        suggestedName: 'Minyak Goreng',
        suggestedUnit: 'liter',
      ),
    );
  }

  final double totalEstimatedValue;
  final int totalItemCount;
  final double rescuedValue;
  final int rescuedServingsCount;
  final String currency;
  final StapleStockStatus riceStaple;
  final StapleStockStatus eggStaple;
  final StapleStockStatus oilStaple;

  List<StapleStockStatus> get staples => [riceStaple, eggStaple, oilStaple];

  bool get hasAnyEmptyStaple => staples.any((s) => s.health == StapleHealth.empty);
  bool get isAllSecure => staples.every((s) => s.health == StapleHealth.secure);
}

double _baselineCategoryValue(String category, String currency) {
  final isUsd = currency == 'USD' || currency == 'EUR' || currency == 'GBP';
  final cat = category.toLowerCase();

  if (cat.contains('meat') ||
      cat.contains('poultry') ||
      cat.contains('seafood') ||
      cat.contains('protein') ||
      cat.contains('ikan') ||
      cat.contains('daging') ||
      cat.contains('ayam') ||
      cat.contains('sapi')) {
    return isUsd ? 6.0 : 35000.0;
  }
  if (cat.contains('produce') ||
      cat.contains('vegetable') ||
      cat.contains('fruit') ||
      cat.contains('sayur') ||
      cat.contains('buah')) {
    return isUsd ? 2.0 : 8000.0;
  }
  if (cat.contains('dairy') || cat.contains('susu') || cat.contains('keju')) {
    return isUsd ? 3.5 : 20000.0;
  }
  if (cat.contains('dry') ||
      cat.contains('staple') ||
      cat.contains('grain') ||
      cat.contains('beras') ||
      cat.contains('pantry')) {
    return isUsd ? 2.5 : 12000.0;
  }
  if (cat.contains('condiment') ||
      cat.contains('spice') ||
      cat.contains('seasoning') ||
      cat.contains('bumbu')) {
    return isUsd ? 1.5 : 6000.0;
  }
  if (cat.contains('bakery') || cat.contains('roti')) {
    return isUsd ? 3.0 : 15000.0;
  }
  if (cat.contains('beverage') || cat.contains('minuman')) {
    return isUsd ? 2.0 : 10000.0;
  }
  return isUsd ? 2.0 : 10000.0;
}

PantryLine? _findMatchingLine(List<PantryLine> lines, List<String> keywords) {
  for (final line in lines) {
    if (line.quantityValue <= 0) continue;
    final nameLower = line.displayName.toLowerCase();
    final idLower = line.ingredientId.toLowerCase();
    for (final kw in keywords) {
      if (idLower == kw || idLower.contains(kw) || nameLower.contains(kw)) {
        return line;
      }
    }
  }
  return null;
}

StapleHealth _evaluateHealth(PantryLine? line) {
  if (line == null || line.quantityValue <= 0) {
    return StapleHealth.empty;
  }
  if (line.quantityConfidence < 0.4 || line.quantityValue <= 1.0) {
    return StapleHealth.low;
  }
  return StapleHealth.secure;
}

HouseholdPantryEconomy computeHouseholdPantryEconomy({
  required List<PantryLine> lines,
  String currency = 'IDR',
  DateTime? now,
}) {
  final currentTime = now ?? DateTime.now();
  final activeCurrency = currency.isEmpty ? 'IDR' : currency;

  double totalEstimatedValue = 0.0;
  double rescuedValue = 0.0;
  int rescuedServings = 0;

  for (final line in lines) {
    if (line.quantityValue <= 0) continue;

    final lineValuation = (line.lastPurchasePrice != null && line.lastPurchasePrice! > 0)
        ? line.lastPurchasePrice!
        : _baselineCategoryValue(line.category, activeCurrency);

    totalEstimatedValue += lineValuation;

    final isLeftover = line.category == 'Leftovers' || line.ingredientId.startsWith('leftover_');
    if (isLeftover) {
      final servings = line.quantityValue > 0 ? line.quantityValue : 1.0;
      rescuedServings += servings.round();
      final leftoverVal = (line.lastPurchasePrice != null && line.lastPurchasePrice! > 0)
          ? line.lastPurchasePrice!
          : (activeCurrency == 'USD' ? 4.0 * servings : 25000.0 * servings);
      rescuedValue += leftoverVal;
    } else if (line.expirationExpected != null) {
      final diffDays = line.expirationExpected!.difference(currentTime).inDays;
      // Perishable item with valid expected expiration within 3 days
      if (diffDays >= 0 && diffDays <= 3) {
        rescuedServings += 1;
        rescuedValue += lineValuation;
      }
    }
  }

  // Evaluate Staples
  final riceLine = _findMatchingLine(lines, const ['rice', 'beras', 'nasi']);
  final eggLine = _findMatchingLine(lines, const ['egg', 'eggs', 'telur']);
  final oilLine = _findMatchingLine(lines, const [
    'cooking_oil',
    'minyak',
    'minyak_goreng',
    'shallot',
    'bawang_merah',
    'garlic',
    'bawang_putih',
    'onion',
    'bawang_bombay',
  ]);

  final riceStatus = StapleStockStatus(
    name: 'Rice',
    slug: 'rice',
    health: _evaluateHealth(riceLine),
    matchedLine: riceLine,
    suggestedName: 'Beras',
    suggestedUnit: 'kg',
  );

  final eggStatus = StapleStockStatus(
    name: 'Eggs',
    slug: 'eggs',
    health: _evaluateHealth(eggLine),
    matchedLine: eggLine,
    suggestedName: 'Telur Ayam',
    suggestedUnit: 'butir',
  );

  final oilStatus = StapleStockStatus(
    name: 'Oil & Alliums',
    slug: 'cooking_base',
    health: _evaluateHealth(oilLine),
    matchedLine: oilLine,
    suggestedName: 'Minyak Goreng',
    suggestedUnit: 'liter',
  );

  return HouseholdPantryEconomy(
    totalEstimatedValue: totalEstimatedValue,
    totalItemCount: lines.where((l) => l.quantityValue > 0).length,
    rescuedValue: rescuedValue,
    rescuedServingsCount: rescuedServings,
    currency: activeCurrency,
    riceStaple: riceStatus,
    eggStaple: eggStatus,
    oilStaple: oilStatus,
  );
}

final pantryEconomyProvider = Provider<HouseholdPantryEconomy>((ref) {
  final lines = ref.watch(pantryLinesProvider).asData?.value ?? const <PantryLine>[];
  final personalization = ref.watch(personalizationProvider).asData?.value ?? UserPersonalization.empty();
  return computeHouseholdPantryEconomy(
    lines: lines,
    currency: personalization.currency,
  );
});
