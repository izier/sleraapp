import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/pantry/presentation/providers/pantry_providers.dart';
import '../../features/shopping/presentation/providers/shopping_list_provider.dart';
import 'kitchen_home_widget_service.dart';

final kitchenHomeWidgetSyncProvider = Provider<void>((ref) {
  // Listen to Shopping List state changes
  ref.listen(shoppingListProvider, (previous, next) {
    next.whenData((items) {
      KitchenHomeWidgetService.updateShoppingWidget(items);
    });
  });

  // Listen to Pantry state changes
  ref.listen(pantryLinesProvider, (previous, next) {
    next.whenData((lines) {
      KitchenHomeWidgetService.updatePantryWidget(lines);
    });
  });
});
