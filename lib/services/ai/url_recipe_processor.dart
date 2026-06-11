import 'package:bumbu/core/utils/logger.dart';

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

    Logger.log('PARSER: URL-only mode. Sending raw URL to Gemini.');

    try {
      // 1. Try passing the raw URL directly to take advantage of your console's Google Search grounding
      return await _aiService.process(trimmedUrl, locale: locale);
    } catch (e, st) {
      Logger.error('PARSER: Primary Gemini grounding parse failed', e, st);

      // 2. Fallback: Local content scrape via WebRecipeExtractor before trying AI process again
      try {
        Logger.log(
          'PARSER: Falling back to local text extraction via WebRecipeExtractor.',
        );
        final extraction = await _extractor.extract(trimmedUrl);
        final extractedContent = extraction?.toPromptEvidence();

        if (extractedContent != null && extractedContent.trim().isNotEmpty) {
          final enrichedEvidence =
              'URL: $trimmedUrl\n\nEXTRACTED EVIDENCE CONTENT:\n$extractedContent';
          return await _aiService.process(enrichedEvidence, locale: locale);
        }
      } catch (extractorError, extractorStackTrace) {
        Logger.error(
          'PARSER: Local fallback extraction failed',
          extractorError,
          extractorStackTrace,
        );
      }

      return _notEnoughEvidence;
    }
  }

  static const _notEnoughEvidence = {
    'needsMoreContent': true,
    'reason':
        'Bumbu could not read enough recipe evidence from this URL. Try another recipe link.',
  };
}
