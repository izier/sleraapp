abstract class AIService {
  Future<Map<String, dynamic>> process(String input, {String? locale});
  Future<List<String>> generateTags(
    String recipeTitle,
    String recipeDescription,
  );
}
