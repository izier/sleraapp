import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final selectedPantryItemIdsProvider = StateProvider<Set<String>>((ref) => {});

final pantrySelectionModeProvider = Provider<bool>((ref) {
  return ref.watch(selectedPantryItemIdsProvider).isNotEmpty;
});
