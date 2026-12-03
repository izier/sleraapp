import '../../features/pantry/domain/entities/pantry_line.dart';

class ZeroWasteExpiryService {
  const ZeroWasteExpiryService();

  List<PantryLine> getExpiringPantryItems(
    List<PantryLine> pantryLines, {
    int withinDays = 7,
    DateTime? now,
  }) {
    final referenceDate = now ?? DateTime.now();
    final cutoffDate = referenceDate.add(Duration(days: withinDays));

    final expiring = pantryLines.where((line) {
      if (line.expirationExpected == null) return false;
      return line.expirationExpected!.isBefore(cutoffDate);
    }).toList();

    expiring.sort((a, b) {
      if (a.expirationExpected == null) return 1;
      if (b.expirationExpected == null) return -1;
      return a.expirationExpected!.compareTo(b.expirationExpected!);
    });

    return expiring;
  }

  int calculateRescuePoints(int itemCount) {
    if (itemCount <= 0) return 0;
    return itemCount * 20;
  }

  String getExpiryBadgeLabel(DateTime expirationDate, {DateTime? now}) {
    final referenceDate = now ?? DateTime.now();
    final today = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final expiryDay = DateTime(
      expirationDate.year,
      expirationDate.month,
      expirationDate.day,
    );
    final diffDays = expiryDay.difference(today).inDays;

    if (diffDays < 0) {
      return '🔴 Expired';
    } else if (diffDays == 0) {
      return '🔴 Expires Today';
    } else if (diffDays == 1) {
      return '🔴 Expires Tomorrow';
    } else if (diffDays <= 3) {
      return '🟠 Expires in $diffDays days';
    } else {
      return '🟡 Expires in $diffDays days';
    }
  }
}
