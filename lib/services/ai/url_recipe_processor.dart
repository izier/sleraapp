import 'ai_service.dart';
import 'web_recipe_extractor.dart';

class UrlRecipeProcessor {
  UrlRecipeProcessor({
    required WebRecipeExtractor extractor,
    required AIService aiService,
  }) : _extractor = extractor,
       _aiService = aiService;
  final WebRecipeExtractor _extractor;
  final AIService _aiService;

  /// Takes a raw URL, extracts web/metadata evidence, and parses it using Gemini.
  Future<Map<String, dynamic>> parseFromUrl(
    String url, {
    String? locale,
  }) async {
    // 1. Scrape and extract raw text / schema data from the URL
    final extraction = await _extractor.extract(url);

    // 2. Handle cases where the website blocks scraping or contains absolutely no evidence
    if (extraction == null) {
      return {
        'needsMoreContent': true,
        'reason':
            'Bumbu could not read enough recipe evidence from this URL. Try another recipe link.',
      };
    }

    if (extraction.videoPlatform != null) {
      return extraction.recipeJson ??
          {
            'needsMoreContent': true,
            'reason':
                'Bumbu could not read enough recipe evidence from this URL. Try another recipe link.',
          };
    }

    // 3. Format the scraped results into the structured text evidence block the AI expects
    final promptEvidence = extraction.toPromptEvidence();

    // 4. Send the structured evidence text to the Gemini model
    return await _aiService.process(promptEvidence, locale: locale);
  }
}
