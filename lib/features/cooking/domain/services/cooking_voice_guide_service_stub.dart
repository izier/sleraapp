import 'package:flutter/services.dart';
import '../../../../core/utils/logger.dart';

class CookingVoiceGuideService {
  const CookingVoiceGuideService({
    MethodChannel channel = const MethodChannel('slera/cooking_voice_guide'),
  }) : _channel = channel;

  final MethodChannel _channel;

  Future<void> speak(
    String text, {
    required String languageCode,
    double speechRate = 1.0,
    bool interrupt = true,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    try {
      await _channel.invokeMethod<void>('speak', {
        'text': trimmed,
        'languageCode': languageCode,
        'speechRate': speechRate.clamp(0.6, 1.4),
        'interrupt': interrupt,
      });
    } on MissingPluginException {
      Logger.log('Cooking TTS unavailable on this platform.');
    } catch (e, st) {
      Logger.error('Cooking TTS speak failed', e, st);
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      Logger.log('Cooking TTS stop unavailable on this platform.');
    } catch (e, st) {
      Logger.error('Cooking TTS stop failed', e, st);
    }
  }
}
