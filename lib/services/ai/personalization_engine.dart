class PersonalizationEngine {
  /// Ranks [recipes] by how well they match [preferences].
  ///
  /// TODO: Implement local scoring using the structured tags already extracted
  /// by GeminiRecipeParser: skill, cost, cuisine, dietary, time.
  /// Do NOT call Gemini here — sending full recipe lists per user session is
  /// extremely expensive. All the signal needed for ranking is already in the
  /// tags; a simple weighted dot-product over tag matches is sufficient.
  List<Map<String, dynamic>> rankRecipes(
      List<Map<String, dynamic>> recipes,
      Map<String, dynamic> preferences,
      ) {
    return recipes;
  }
}