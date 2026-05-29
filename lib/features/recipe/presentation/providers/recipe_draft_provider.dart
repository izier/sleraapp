import 'package:flutter_riverpod/legacy.dart';
import '../../domain/entities/recipe.dart';

class RecipeDraftNotifier extends StateNotifier<Recipe?> {
  RecipeDraftNotifier() : super(null);

  void updateDraft(Recipe recipe) {
    state = recipe;
  }

  void clearDraft() {
    state = null;
  }
}

final recipeDraftProvider = StateNotifierProvider<RecipeDraftNotifier, Recipe?>(
  (ref) {
    return RecipeDraftNotifier();
  },
);
