import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/ai/zero_waste_expiry_service.dart';
import '../../domain/entities/pantry_line.dart';
import 'pantry_providers.dart';

final zeroWasteExpiryServiceProvider = Provider((ref) {
  return const ZeroWasteExpiryService();
});

final expiringPantryItemsProvider =
    FutureProvider.autoDispose<List<PantryLine>>((ref) async {
      final pantryLines = await ref.watch(pantryLinesProvider.future);
      final service = ref.read(zeroWasteExpiryServiceProvider);
      return service.getExpiringPantryItems(pantryLines, withinDays: 7);
    });
