import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/services/pantry_quick_parser.dart';
import '../../../recipe/domain/entities/recipe.dart';
import 'cooking_voice_inventory_matcher.dart';

class CookingVoiceShoppingPlan {
  const CookingVoiceShoppingPlan({
    required this.name,
    required this.confirmationName,
    required this.quantity,
    required this.ingredientId,
  });

  final String name;
  final String confirmationName;
  final String quantity;
  final String? ingredientId;
}

class CookingVoiceUsedIngredientPlan {
  const CookingVoiceUsedIngredientPlan({
    required this.ingredientId,
    required this.ingredientName,
    required this.alreadyChecked,
  });

  final String ingredientId;
  final String ingredientName;
  final bool alreadyChecked;
}

class CookingVoiceLeftoverPlan {
  const CookingVoiceLeftoverPlan({required this.subject, required this.draft});

  final String subject;
  final PantryQuickDraft draft;
}

CookingVoiceShoppingPlan? buildCookingVoiceShoppingPlan({
  required String? rawSubject,
  required Recipe recipe,
  required String languageCode,
}) {
  final match = matchingCookingVoiceIngredient(
    rawSubject: rawSubject,
    recipe: recipe,
    languageCode: languageCode,
  );
  final subject = cookingVoiceSubject(rawSubject);
  final itemName = subject ?? match?.name;
  if (itemName == null || itemName.trim().isEmpty) return null;

  return CookingVoiceShoppingPlan(
    name: match?.name ?? itemName,
    confirmationName: itemName,
    quantity: match == null
        ? ''
        : cookingVoiceIngredientQuantityLabel(match.quantity, match.unit),
    ingredientId: match?.ingredientId ?? match?.id,
  );
}

CookingVoiceUsedIngredientPlan? buildCookingVoiceUsedIngredientPlan({
  required String? rawSubject,
  required Recipe recipe,
  required String languageCode,
  required Set<String> checkedIngredientIds,
}) {
  final match = matchingCookingVoiceIngredient(
    rawSubject: rawSubject,
    recipe: recipe,
    languageCode: languageCode,
  );
  if (match == null) return null;

  return CookingVoiceUsedIngredientPlan(
    ingredientId: match.id,
    ingredientName: match.name,
    alreadyChecked: checkedIngredientIds.contains(match.id),
  );
}

CookingVoiceLeftoverPlan? buildCookingVoiceLeftoverPlan({
  required String? rawSubject,
  required String fallbackRecipeTitle,
}) {
  final subject = cookingVoiceSubject(rawSubject) ?? fallbackRecipeTitle.trim();
  if (subject.isEmpty) return null;
  return CookingVoiceLeftoverPlan(
    subject: subject,
    draft: (
      name: subject,
      amount: 1.0,
      unit: 'serving',
      confidence: ConfidenceLevel.medium,
    ),
  );
}
