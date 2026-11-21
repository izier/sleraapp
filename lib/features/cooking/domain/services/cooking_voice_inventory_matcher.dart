import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import 'cooking_voice_recipe_text.dart';

Ingredient? matchingCookingVoiceIngredient({
  required String? rawSubject,
  required Recipe recipe,
  required String languageCode,
}) {
  final subject = normalizeCookingVoiceIngredientMatch(rawSubject ?? '');
  if (subject.isEmpty) return null;
  final translatedRecipe = cookingVoiceRecipeForLanguage(recipe, languageCode);
  final candidates = <Ingredient>[
    ...recipe.ingredients,
    ...translatedRecipe.ingredients,
  ];

  Ingredient? best;
  var bestScore = 0;
  for (final ingredient in candidates) {
    final names =
        [
              ingredient.name,
              ingredient.displayName,
              ingredient.formattedDisplayName,
            ]
            .map(normalizeCookingVoiceIngredientMatch)
            .where((value) => value.isNotEmpty);
    for (final name in names) {
      final score = _matchScore(name, subject);
      if (score > bestScore) {
        best = ingredient;
        bestScore = score;
      }
    }
  }
  if (best == null || bestScore < 3) return null;
  return recipe.ingredients.firstWhere(
    (ingredient) => ingredient.id == best!.id,
    orElse: () => best!,
  );
}

final RegExp _voiceStopWordsRegex = RegExp(
  r'\b(the|a|an|ini|itu)\b',
  caseSensitive: false,
);
final RegExp _voicePunctuationRegex = RegExp(r'[?.!,;:]+');
final RegExp _voiceWhitespaceRegex = RegExp(r'\s+');
final RegExp _voiceNonWordMatchRegex = RegExp(r'[^a-z0-9\u00c0-\u024f]+');
final RegExp _voiceLowerStopWordsRegex = RegExp(r'\b(the|a|an|ini|itu)\b');

String? cookingVoiceSubject(String? rawSubject) {
  final subject = rawSubject
      ?.replaceAll(_voiceStopWordsRegex, ' ')
      .replaceAll(_voicePunctuationRegex, ' ')
      .replaceAll(_voiceWhitespaceRegex, ' ')
      .trim();
  if (subject == null || subject.isEmpty) return null;
  return subject;
}

String normalizeCookingVoiceIngredientMatch(String value) {
  return value
      .toLowerCase()
      .replaceAll(_voiceNonWordMatchRegex, ' ')
      .replaceAll(_voiceLowerStopWordsRegex, ' ')
      .replaceAll(_voiceWhitespaceRegex, ' ')
      .trim();
}

String cookingVoiceIngredientQuantityLabel(double quantity, String unit) {
  if (quantity <= 0) return '';
  final formatted = Ingredient.formatQuantity(quantity, unit);
  return formatted.trim();
}

int _matchScore(String name, String subject) {
  if (name == subject) return 100;
  if (name.contains(subject) || subject.contains(name)) {
    return name.length < subject.length ? name.length : subject.length;
  }
  return 0;
}
