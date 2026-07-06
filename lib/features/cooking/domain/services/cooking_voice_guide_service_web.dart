import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;
import '../../../../core/utils/logger.dart';

class CookingVoiceGuideService {
  const CookingVoiceGuideService({
    MethodChannel channel = const MethodChannel('slera/cooking_voice_guide'),
  }) : _channel = channel;

  // ignore: unused_field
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
      final synth = web.window.speechSynthesis;
      if (interrupt) {
        synth.cancel();
      }
      final utterance = web.SpeechSynthesisUtterance(trimmed);
      // Map locale properly to Web SpeechSynthesis BCP47 tag
      utterance.lang = languageCode.replaceAll('_', '-');
      utterance.rate = speechRate.clamp(0.6, 1.4);
      synth.speak(utterance);
    } catch (e, st) {
      Logger.error('Web TTS speak failed', e, st);
    }
  }

  Future<void> stop() async {
    try {
      web.window.speechSynthesis.cancel();
    } catch (e, st) {
      Logger.error('Web TTS stop failed', e, st);
    }
  }
}
