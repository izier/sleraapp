import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../l10n/app_localizations.dart';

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

  String getExpiryBadgeLabel(
    DateTime expirationDate, {
    DateTime? now,
    AppLocalizations? l10n,
    String? localeCode,
  }) {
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
    final isId = localeCode?.toLowerCase() == 'id';

    if (diffDays < 0) {
      final label = l10n?.expiryExpired ?? (isId ? 'Kedaluwarsa' : 'Expired');
      return '🔴 $label';
    } else if (diffDays == 0) {
      final label = l10n?.expiryToday ??
          (isId ? 'Kedaluwarsa Hari Ini' : 'Expires Today');
      return '🔴 $label';
    } else if (diffDays == 1) {
      final label = l10n?.expiryTomorrow ??
          (isId ? 'Kedaluwarsa Besok' : 'Expires Tomorrow');
      return '🔴 $label';
    } else if (diffDays <= 3) {
      final label = l10n?.expiryInDays(diffDays) ??
          (isId ? 'Kedaluwarsa $diffDays hari lagi' : 'Expires in $diffDays days');
      return '🟠 $label';
    } else {
      final label = l10n?.expiryInDays(diffDays) ??
          (isId ? 'Kedaluwarsa $diffDays hari lagi' : 'Expires in $diffDays days');
      return '🟡 $label';
    }
  }
}
