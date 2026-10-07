import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/ai/ingredient_substitution_service.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../domain/entities/ingredient_substitution.dart';

final ingredientSubstitutionServiceProvider = Provider((ref) {
  return const IngredientSubstitutionService();
});

final ingredientSubstitutionsProvider =
    FutureProvider.family.autoDispose<List<IngredientSubstitution>, String>((
      ref,
      targetIngredient,
    ) async {
      if (targetIngredient.trim().isEmpty) return const [];
      final pantryLines = await ref.watch(pantryLinesProvider.future);
      final service = ref.read(ingredientSubstitutionServiceProvider);
      return service.fetchCommunitySubstitutions(targetIngredient, pantryLines);
    });
