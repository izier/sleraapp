import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/legal/legal_documents.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/services/media/voice_recording_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Chat Image Editor, Ephemeral Media & Legal Tests', () {
    test('ChatMessage entity supports view-once and timed ephemeral media fields', () {
      final viewOnceMsg = ChatMessage(
        id: 'msg-view-once',
        senderId: 'user-1',
        text: '',
        type: 'image',
        imageUrl: 'https://example.com/photo.png',
        timestamp: DateTime(2026, 8, 24),
        isViewOnce: true,
        isOpened: false,
        openedByUserIds: [],
      );

      expect(viewOnceMsg.isViewOnce, isTrue);
      expect(viewOnceMsg.ephemeralSeconds, isNull);
      expect(viewOnceMsg.isOpened, isFalse);

      final timedMsg = ChatMessage(
        id: 'msg-timed',
        senderId: 'user-2',
        text: 'Voice note',
        type: 'voice',
        audioUrl: 'https://example.com/voice.m4a',
        timestamp: DateTime(2026, 8, 24),
        ephemeralSeconds: 10,
        isOpened: true,
        openedByUserIds: ['user-1'],
      );

      expect(timedMsg.isViewOnce, isFalse);
      expect(timedMsg.ephemeralSeconds, 10);
      expect(timedMsg.isOpened, isTrue);
      expect(timedMsg.openedByUserIds, contains('user-1'));
    });

    test('VoiceRecordingResult encapsulates recorded waveform and ephemeral properties', () {
      final result = VoiceRecordingResult(
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        path: '/tmp/test_voice.m4a',
        durationSeconds: 8,
        waveform: [0.1, 0.4, 0.9, 0.6, 0.2],
        isViewOnce: true,
      );

      expect(result.durationSeconds, 8);
      expect(result.waveform.length, 5);
      expect(result.isViewOnce, isTrue);
      expect(result.ephemeralSeconds, isNull);
    });

    test('LegalDocuments provide bilingual content for Privacy Policy and Terms of Service', () {
      const enLocale = Locale('en');
      const idLocale = Locale('id');

      final enPrivacy = LegalDocuments.getPrivacyPolicy(enLocale);
      final enTerms = LegalDocuments.getTermsOfService(enLocale);
      final idPrivacy = LegalDocuments.getPrivacyPolicy(idLocale);
      final idTerms = LegalDocuments.getTermsOfService(idLocale);

      expect(enPrivacy, contains('Privacy Policy'));
      expect(enTerms, contains('Terms of Service'));
      expect(idPrivacy, contains('Kebijakan Privasi'));
      expect(idTerms, contains('Ketentuan Layanan'));
    });
  });
}
