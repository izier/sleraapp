import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/presentation/pages/profile_picture_viewer_page.dart';
import 'package:slera/features/chat/presentation/widgets/forward_chat_picker_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: Scaffold(body: child),
      ),
    );
  }

  group('ForwardingPayload Tests', () {
    test('creates payload correctly from text message', () {
      final msg = ChatMessage(
        id: 'msg-1',
        senderId: 'user-1',
        text: 'Hello world',
        timestamp: DateTime(2026, 1, 1),
      );

      final payload = ForwardingPayload.fromMessage(
        msg,
        resolvedSenderName: 'Alice',
      );

      expect(payload.originalMessageId, 'msg-1');
      expect(payload.text, 'Hello world');
      expect(payload.resolvedTitle, 'Alice');
      expect(payload.resolvedSubtitle, 'Hello world');
    });

    test('creates payload correctly from image message', () {
      final msg = ChatMessage(
        id: 'msg-2',
        senderId: 'user-2',
        text: 'A nice photo',
        imageUrl: 'https://example.com/photo.jpg',
        type: 'image',
        timestamp: DateTime(2026, 1, 1),
      );

      final payload = ForwardingPayload.fromMessage(
        msg,
        resolvedSenderName: 'Bob',
      );

      expect(payload.imageUrl, 'https://example.com/photo.jpg');
      expect(payload.resolvedImageUrl, 'https://example.com/photo.jpg');
      expect(payload.resolvedTitle, 'Photo');
      expect(payload.resolvedSubtitle, 'A nice photo');
    });

    test('creates payload from individual photo inside gallery', () {
      const payload = ForwardingPayload(
        imageUrl: 'https://example.com/single.jpg',
        type: 'image',
        previewTitle: 'Photo',
        previewSubtitle: 'Solo picture',
      );

      expect(payload.imageUrl, 'https://example.com/single.jpg');
      expect(payload.resolvedImageUrl, 'https://example.com/single.jpg');
      expect(payload.resolvedTitle, 'Photo');
      expect(payload.resolvedSubtitle, 'Solo picture');
    });
  });

  group('ProfilePictureViewerPage Tests', () {
    testWidgets('renders avatar title and placeholder when image fails to load', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const ProfilePictureViewerPage(
            title: 'John Doe',
            imageUrl: 'https://invalid-url.fake/image.png',
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('John Doe'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
    });
  });
}
