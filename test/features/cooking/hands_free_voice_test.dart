import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/domain/services/cooking_voice_command_parser.dart';

void main() {
  group('Hands-Free Voice Command Parser Tests', () {
    test('parses next step command in English and Indonesian', () {
      final cmdEn = parseCookingVoiceCommand('next step', languageCode: 'en');
      expect(cmdEn?.action, equals(VoiceCommandAction.nextStep));

      final cmdId = parseCookingVoiceCommand('langkah selanjutnya', languageCode: 'id');
      expect(cmdId?.action, equals(VoiceCommandAction.nextStep));
    });

    test('parses previous step command', () {
      final cmdEn = parseCookingVoiceCommand('previous step', languageCode: 'en');
      expect(cmdEn?.action, equals(VoiceCommandAction.previousStep));

      final cmdId = parseCookingVoiceCommand('langkah sebelumnya', languageCode: 'id');
      expect(cmdId?.action, equals(VoiceCommandAction.previousStep));
    });

    test('parses timer commands with duration', () {
      final cmdTimer = parseCookingVoiceCommand('start timer for 5 minutes', languageCode: 'en');
      expect(cmdTimer?.action, equals(VoiceCommandAction.startTimer));
      expect(cmdTimer?.seconds, equals(300));

      final cmdTimerId = parseCookingVoiceCommand('mulai timer 10 menit', languageCode: 'id');
      expect(cmdTimerId?.action, equals(VoiceCommandAction.startTimer));
      expect(cmdTimerId?.seconds, equals(600));
    });

    test('parses read step command', () {
      final cmdRead = parseCookingVoiceCommand('read step', languageCode: 'en');
      expect(cmdRead?.action, equals(VoiceCommandAction.readCurrentStep));
    });

    test('parses help command', () {
      final cmdHelp = parseCookingVoiceCommand('voice help', languageCode: 'en');
      expect(cmdHelp?.action, equals(VoiceCommandAction.voiceHelp));
    });
  });
}
