import 'package:bumbu/features/cooking/presentation/widgets/voice_control.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('cookingVoiceLocaleId', () {
    test('uses robust speech locale ids for supported languages', () {
      expect(cookingVoiceLocaleId('id'), 'id_ID');
      expect(cookingVoiceLocaleId('id-ID'), 'id_ID');
      expect(cookingVoiceLocaleId('en'), 'en_US');
      expect(cookingVoiceLocaleId('en-US'), 'en_US');
    });

    test('falls back to English for unknown app locales', () {
      expect(cookingVoiceLocaleId('fr'), 'en_US');
      expect(cookingVoiceLocaleId(''), 'en_US');
    });
  });

  group('cookingVoiceCommandForWords', () {
    test('maps Indonesian kitchen commands', () {
      expect(
        cookingVoiceCommandForWords('lanjut', languageCode: 'id'),
        VoiceCommandAction.nextStep,
      );
      expect(
        cookingVoiceCommandForWords('sebelumnya', languageCode: 'id'),
        VoiceCommandAction.previousStep,
      );
      expect(
        cookingVoiceCommandForWords('lihat bahan', languageCode: 'id'),
        VoiceCommandAction.openIngredients,
      );
      expect(
        cookingVoiceCommandForWords('tutup bahan', languageCode: 'id'),
        VoiceCommandAction.closeIngredients,
      );
      expect(
        cookingVoiceCommandForWords('geser bahan', languageCode: 'id'),
        VoiceCommandAction.scrollIngredientsDown,
      );
      expect(
        cookingVoiceCommandForWords('geser bahan ke atas', languageCode: 'id'),
        VoiceCommandAction.scrollIngredientsUp,
      );
      expect(
        cookingVoiceCommandForWords('geser ke bawah', languageCode: 'id'),
        VoiceCommandAction.scrollStepDown,
      );
      expect(
        cookingVoiceCommandForWords('naik', languageCode: 'id'),
        VoiceCommandAction.scrollStepUp,
      );
      expect(
        cookingVoiceCommandForWords('media berikutnya', languageCode: 'id'),
        VoiceCommandAction.nextMedia,
      );
      expect(
        cookingVoiceCommandForWords('media sebelumnya', languageCode: 'id'),
        VoiceCommandAction.previousMedia,
      );
      expect(
        cookingVoiceCommandForWords('putar video', languageCode: 'id'),
        VoiceCommandAction.playVideo,
      );
      expect(
        cookingVoiceCommandForWords('jeda video', languageCode: 'id'),
        VoiceCommandAction.pauseVideo,
      );
      expect(
        cookingVoiceCommandForWords('mulai timer', languageCode: 'id'),
        VoiceCommandAction.startTimer,
      );
      expect(
        cookingVoiceCommandForWords('jeda timer', languageCode: 'id'),
        VoiceCommandAction.pauseTimer,
      );
      expect(
        cookingVoiceCommandForWords('lanjutkan timer', languageCode: 'id'),
        VoiceCommandAction.resumeTimer,
      );
      expect(
        cookingVoiceCommandForWords('ulang timer', languageCode: 'id'),
        VoiceCommandAction.restartTimer,
      );
      expect(
        cookingVoiceCommandForWords('bacakan langkah', languageCode: 'id'),
        VoiceCommandAction.readCurrentStep,
      );
      expect(
        cookingVoiceCommandForWords('bacakan bahan', languageCode: 'id'),
        VoiceCommandAction.readIngredients,
      );
      expect(
        cookingVoiceCommandForWords('sisa waktu', languageCode: 'id'),
        VoiceCommandAction.timerRemaining,
      );
      expect(
        cookingVoiceCommandForWords(
          'berhenti mendengarkan',
          languageCode: 'id',
        ),
        VoiceCommandAction.stopListening,
      );
    });

    test('maps English kitchen commands', () {
      expect(
        cookingVoiceCommandForWords('next step', languageCode: 'en'),
        VoiceCommandAction.nextStep,
      );
      expect(
        cookingVoiceCommandForWords('go back', languageCode: 'en'),
        VoiceCommandAction.previousStep,
      );
      expect(
        cookingVoiceCommandForWords('show ingredients', languageCode: 'en'),
        VoiceCommandAction.openIngredients,
      );
      expect(
        cookingVoiceCommandForWords('close list', languageCode: 'en'),
        VoiceCommandAction.closeIngredients,
      );
      expect(
        cookingVoiceCommandForWords('scroll list down', languageCode: 'en'),
        VoiceCommandAction.scrollIngredientsDown,
      );
      expect(
        cookingVoiceCommandForWords('scroll list up', languageCode: 'en'),
        VoiceCommandAction.scrollIngredientsUp,
      );
      expect(
        cookingVoiceCommandForWords('scroll step down', languageCode: 'en'),
        VoiceCommandAction.scrollStepDown,
      );
      expect(
        cookingVoiceCommandForWords(
          'scroll instruction up',
          languageCode: 'en',
        ),
        VoiceCommandAction.scrollStepUp,
      );
      expect(
        cookingVoiceCommandForWords('next media', languageCode: 'en'),
        VoiceCommandAction.nextMedia,
      );
      expect(
        cookingVoiceCommandForWords('previous image', languageCode: 'en'),
        VoiceCommandAction.previousMedia,
      );
      expect(
        cookingVoiceCommandForWords('play video', languageCode: 'en'),
        VoiceCommandAction.playVideo,
      );
      expect(
        cookingVoiceCommandForWords('pause video', languageCode: 'en'),
        VoiceCommandAction.pauseVideo,
      );
      expect(
        cookingVoiceCommandForWords('start timer', languageCode: 'en'),
        VoiceCommandAction.startTimer,
      );
      expect(
        cookingVoiceCommandForWords('pause timer', languageCode: 'en'),
        VoiceCommandAction.pauseTimer,
      );
      expect(
        cookingVoiceCommandForWords('resume timer', languageCode: 'en'),
        VoiceCommandAction.resumeTimer,
      );
      expect(
        cookingVoiceCommandForWords('restart timer', languageCode: 'en'),
        VoiceCommandAction.restartTimer,
      );
      expect(
        cookingVoiceCommandForWords('read current step', languageCode: 'en'),
        VoiceCommandAction.readCurrentStep,
      );
      expect(
        cookingVoiceCommandForWords('read ingredients', languageCode: 'en'),
        VoiceCommandAction.readIngredients,
      );
      expect(
        cookingVoiceCommandForWords('time left', languageCode: 'en'),
        VoiceCommandAction.timerRemaining,
      );
      expect(
        cookingVoiceCommandForWords('stop listening', languageCode: 'en'),
        VoiceCommandAction.stopListening,
      );
    });

    test('parses structured English command details', () {
      final step = parseCookingVoiceCommand('go to step 4', languageCode: 'en');
      expect(step?.action, VoiceCommandAction.goToStep);
      expect(step?.stepNumber, 4);

      final timer = parseCookingVoiceCommand(
        'add 5 minutes to timer',
        languageCode: 'en',
      );
      expect(timer?.action, VoiceCommandAction.addTimerTime);
      expect(timer?.seconds, 300);

      final shopping = parseCookingVoiceCommand(
        'add garlic to shopping',
        languageCode: 'en',
      );
      expect(shopping?.action, VoiceCommandAction.addToShopping);
      expect(shopping?.subject, 'garlic');

      final used = parseCookingVoiceCommand(
        'mark eggs as used',
        languageCode: 'en',
      );
      expect(used?.action, VoiceCommandAction.markIngredientUsed);
      expect(used?.subject, 'eggs');

      final leftover = parseCookingVoiceCommand(
        'save leftover rice',
        languageCode: 'en',
      );
      expect(leftover?.action, VoiceCommandAction.saveLeftovers);
      expect(leftover?.subject, 'rice');
    });

    test('parses structured Indonesian command details', () {
      final step = parseCookingVoiceCommand(
        'ke langkah tiga',
        languageCode: 'id',
      );
      expect(step?.action, VoiceCommandAction.goToStep);
      expect(step?.stepNumber, 3);

      final timer = parseCookingVoiceCommand(
        'tambah 2 menit ke timer',
        languageCode: 'id',
      );
      expect(timer?.action, VoiceCommandAction.addTimerTime);
      expect(timer?.seconds, 120);

      final shopping = parseCookingVoiceCommand(
        'tambahkan bawang putih ke belanja',
        languageCode: 'id',
      );
      expect(shopping?.action, VoiceCommandAction.addToShopping);
      expect(shopping?.subject, 'bawang putih');

      final used = parseCookingVoiceCommand(
        'tandai telur sudah dipakai',
        languageCode: 'id',
      );
      expect(used?.action, VoiceCommandAction.markIngredientUsed);
      expect(used?.subject, 'telur');

      final leftover = parseCookingVoiceCommand(
        'simpan sisa nasi',
        languageCode: 'id',
      );
      expect(leftover?.action, VoiceCommandAction.saveLeftovers);
      expect(leftover?.subject, 'nasi');
    });

    test('ignores unrecognized speech', () {
      expect(
        cookingVoiceCommandForWords('that smells good', languageCode: 'en'),
        isNull,
      );
    });
  });

  group('isRepeatedCookingVoiceCommand', () {
    test('suppresses the same command inside the cooldown window', () {
      final now = DateTime.utc(2026, 6, 4, 10);

      expect(
        isRepeatedCookingVoiceCommand(
          words: 'next step',
          action: VoiceCommandAction.nextStep,
          lastWords: 'next step',
          lastAction: VoiceCommandAction.nextStep,
          lastTriggeredAt: now.subtract(const Duration(milliseconds: 500)),
          now: now,
        ),
        isTrue,
      );
    });

    test('allows different commands and commands after cooldown', () {
      final now = DateTime.utc(2026, 6, 4, 10);

      expect(
        isRepeatedCookingVoiceCommand(
          words: 'show ingredients',
          action: VoiceCommandAction.openIngredients,
          lastWords: 'next step',
          lastAction: VoiceCommandAction.nextStep,
          lastTriggeredAt: now.subtract(const Duration(milliseconds: 500)),
          now: now,
        ),
        isFalse,
      );
      expect(
        isRepeatedCookingVoiceCommand(
          words: 'next step',
          action: VoiceCommandAction.nextStep,
          lastWords: 'next step',
          lastAction: VoiceCommandAction.nextStep,
          lastTriggeredAt: now.subtract(const Duration(seconds: 2)),
          now: now,
        ),
        isFalse,
      );
    });
  });
}
