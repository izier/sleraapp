import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final selectedShoppingItemIdsProvider = StateProvider<Set<String>>((ref) => {});

final shoppingSelectionModeProvider = Provider<bool>((ref) {
  return ref.watch(selectedShoppingItemIdsProvider).isNotEmpty;
});
