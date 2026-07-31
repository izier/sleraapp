import 'package:slera/core/utils/logger.dart';

// Added missing relative imports so the compiler can resolve the classes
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

  Future<Map<String, dynamic>> parseFromUrl(
    String url, {
    String? locale,
  }) async {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty) return _notEnoughEvidence;

    try {
      final extraction = await _extractor.extract(trimmedUrl);
      final extractedContent = extraction?.toPromptEvidence();

      if (extractedContent != null && extractedContent.trim().isNotEmpty) {
        Logger.log('PARSER: Extracted local web evidence successfully.');
        return await _aiService.process(extractedContent, locale: locale);
      }

      Logger.log('PARSER: Falling back to direct URL grounding attempt.');
      return await _aiService.process(trimmedUrl, locale: locale);
    } catch (e, st) {
      Logger.error('PARSER: URL recipe processing failed', e, st);
      return _notEnoughEvidence;
    }
  }

  static const _notEnoughEvidence = {
    'needsMoreContent': true,
    'reason':
        'Slera could not read enough recipe evidence from this URL. Try another recipe link.',
  };
}
