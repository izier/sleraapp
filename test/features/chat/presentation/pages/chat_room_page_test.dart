import 'package:slera/app/theme/tokens/app_radius.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/presentation/pages/chat_room_page.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: Scaffold(body: child),
    );
  }

  group('QuoteBlock Widget tests', () {
    testWidgets('renders sender name and text correctly', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        buildTestableWidget(
          QuoteBlock(
            replyToSenderName: 'Alice',
            replyToText: 'Hello Bob',
            onTap: () {
              tapped = true;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Hello Bob'), findsOneWidget);

      await tester.tap(find.text('Alice'));
      expect(tapped, isTrue);
    });

    testWidgets('handles null sender name or text gracefully', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          QuoteBlock(
            replyToSenderName: null,
            replyToText: 'No sender',
            onTap: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No sender'), findsOneWidget);
    });
  });

  group('ReplyingPreview Widget tests', () {
    final testMsg = ChatMessage(
      id: 'msg-1',
      senderId: 'user-2',
      text: 'Original message text',
      timestamp: DateTime.now(),
    );

    testWidgets('renders Replying to headers and original text correctly', (
      tester,
    ) async {
      bool cancelled = false;

      await tester.pumpWidget(
        buildTestableWidget(
          ReplyingPreview(
            replyingTo: testMsg,
            onCancel: () {
              cancelled = true;
            },
            otherParticipantName: 'Alice',
            currentUserId: 'user-1',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Replying to Alice'), findsOneWidget);
      expect(find.text('Original message text'), findsOneWidget);

      // Find the cancel button and tap it
      final closeButton = find.byType(SleraIconButton);
      expect(closeButton, findsOneWidget);
      await tester.tap(closeButton);
      expect(cancelled, isTrue);
    });

    testWidgets('renders "Replying to You" when message is from currentUser', (
      tester,
    ) async {
      final myMsg = ChatMessage(
        id: 'msg-2',
        senderId: 'user-1',
        text: 'My message text',
        timestamp: DateTime.now(),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          ReplyingPreview(
            replyingTo: myMsg,
            onCancel: () {},
            otherParticipantName: 'Alice',
            currentUserId: 'user-1',
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Replying to You'), findsOneWidget);
    });

    testWidgets(
      'handles very long sender names in ReplyingPreview without horizontal overflow',
      (tester) async {
        final longName = 'Chef ' * 20;

        await tester.pumpWidget(
          buildTestableWidget(
            SizedBox(
              width: 320,
              child: ReplyingPreview(
                replyingTo: testMsg,
                onCancel: () {},
                otherParticipantName: longName,
                currentUserId: 'user-1',
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Replying to Chef'), findsOneWidget);
      },
    );
  });

  group('chatInputBorderRadius', () {
    test('uses bounded radii and softens corners when header or media is active', () {
      final compact = chatInputBorderRadius(hasExpandedHeader: false);
      final expanded = chatInputBorderRadius(hasExpandedHeader: true);

      expect(compact, AppRadius.xlRadius);
      expect(expanded, AppRadius.cardRadius);
      expect(compact.topLeft.x, lessThan(AppRadius.full));
      expect(expanded.topLeft.x, lessThan(compact.topLeft.x));
    });
  });
}
