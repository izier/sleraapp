import 'dart:typed_data';

class RecipeMediaPart {
  const RecipeMediaPart({
    required this.bytes,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String mimeType;
}

abstract class AIService {
  Future<Map<String, dynamic>> process(
    String input, {
    String? locale,
    bool allowSearchGrounding = true,
  });

  Future<Map<String, dynamic>> processMedia({
    required List<RecipeMediaPart> mediaParts,
    String? additionalContext,
    String? sourceUrl,
    String? locale,
  }) async {
    return const {
      'needsMoreContent': true,
      'reason': 'Media parsing is not supported by this AI service.',
    };
  }

  Future<List<String>> generateTags(
    String recipeTitle,
    String recipeDescription,
  );
}
