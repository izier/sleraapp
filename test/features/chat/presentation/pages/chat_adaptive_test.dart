// ignore_for_file: subtype_of_sealed_class

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/chat/domain/entities/chat_message.dart';
import 'package:slera/features/chat/presentation/pages/chat_page.dart';
import 'package:slera/features/chat/presentation/pages/chat_room_page.dart';
import 'package:slera/features/chat/presentation/providers/chat_provider.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/ds/slera_page_header.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/navigation/slera_back_button.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncData(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeChatController extends Fake implements ChatController {
  @override
  Future<void> markAsRead(String roomId) async {}

  @override
  Future<void> setTypingStatus({
    required String roomId,
    required bool isTyping,
  }) async {}
}

const _sampleUser = AppUser(
  id: 'chef-1',
  email: 'chef@slera.app',
  displayName: 'Chef Slera',
  username: 'chefslera',
);

const _otherProfile = UserProfile(
  id: 'chef-2',
  username: 'budi',
  displayName: 'Chef Budi',
);

final _sampleRoom = ChatRoom(
  id: 'room-1',
  participantIds: const ['chef-1', 'chef-2'],
  participantNames: const {'chef-1': 'Chef Slera', 'chef-2': 'Chef Budi'},
  lastMessage: 'Try adding lemongrass!',
  lastMessageTime: DateTime(2026, 1, 1, 12, 0),
  lastMessageSenderId: 'chef-2',
  lastMessageSenderName: 'Chef Budi',
);

final _sampleMessages = [
  ChatMessage(
    id: 'msg-1',
    senderId: 'chef-2',
    text: 'Try adding lemongrass!',
    timestamp: DateTime(2026, 1, 1, 12, 0),
  ),
];

Widget _buildChatApp({
  required Locale locale,
  required ThemeData theme,
  Widget? home,
  List<ChatRoom>? rooms,
}) {
  final roomList = rooms ?? [_sampleRoom];
  return ProviderScope(
    overrides: [
      authStateProvider.overrideWith((ref) => _FakeAuthNotifier(_sampleUser)),
      chatControllerProvider.overrideWithValue(_FakeChatController()),
      chatRoomsProvider.overrideWith((ref) => Stream.value(roomList)),
      singleChatRoomStreamProvider('room-1').overrideWith(
        (ref) => Stream.value(roomList.isNotEmpty ? roomList.first : null),
      ),
      chatMessagesProvider('room-1').overrideWithValue(
        AsyncData(_sampleMessages),
      ),
      userProfileProvider('chef-2').overrideWith(
        (ref) async => _otherProfile,
      ),
      blockedUsersProvider.overrideWith((ref) => Stream.value(const <String>{})),
      isFollowingProvider((
        followerId: 'chef-2',
        followingId: 'chef-1',
      )).overrideWith((ref) => Stream.value(true)),
    ],
    child: MaterialApp(
      theme: theme,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home ?? const ChatPage(),
    ),
  );
}

void main() {
  group('chatUsesBoundedListForWidth', () {
    test('keeps compact phones unbounded and bounds medium widths up', () {
      expect(chatUsesBoundedListForWidth(390), isFalse);
      expect(chatUsesBoundedListForWidth(600), isTrue);
      expect(chatUsesBoundedListForWidth(1200), isTrue);
    });
  });

  group('chatBubbleMaxWidthForWidth', () {
    test('caps bubbles on wider screens while scaling compact widths', () {
      expect(chatBubbleMaxWidthForWidth(390), closeTo(304.2, 0.01));
      expect(chatBubbleMaxWidthForWidth(840), 560);
      expect(chatBubbleMaxWidthForWidth(1200), 680);
    });
  });

  group('ChatPage desktop split inbox (>= 960px) & mobile/tablet (< 960px)', () {
    final configs = [
      (
        locale: const Locale('en'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        label: 'EN-Light',
      ),
      (
        locale: const Locale('en'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        label: 'EN-Dark',
      ),
      (
        locale: const Locale('id'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        label: 'ID-Light',
      ),
      (
        locale: const Locale('id'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        label: 'ID-Dark',
      ),
    ];

    for (final vp in const [
      (size: Size(1024, 768), label: '1024x768'),
      (size: Size(1440, 900), label: '1440x900'),
    ]) {
      for (final cfg in configs) {
        testWidgets(
          'renders 340px split inbox + empty right pane and opens embedded ChatRoomPage on tap at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              _buildChatApp(locale: cfg.locale, theme: cfg.theme),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            final t = AppLocalizations.of(
              tester.element(find.byType(ChatPage)),
            )!;
            expect(tester.takeException(), isNull);

            // Split container bounded <= 1200
            final splitCard = find.byType(SleraCard).first;
            expect(
              tester.getSize(splitCard).width,
              lessThanOrEqualTo(SleraBreakpoints.workspaceMaxWidth),
            );

            // Empty right pane state
            expect(find.text(t.chatSelectConversationTitle), findsOneWidget);
            expect(find.text(t.chatSelectConversationBody), findsOneWidget);
            expect(find.byType(ChatRoomPage), findsNothing);

            // Tap conversation on left pane -> opens embedded ChatRoomPage on right pane
            await tester.tap(find.text('Chef Budi'));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(tester.takeException(), isNull);
            expect(find.byType(ChatRoomPage), findsOneWidget);
            final embeddedRoom = tester.widget<ChatRoomPage>(
              find.byType(ChatRoomPage),
            );
            expect(embeddedRoom.embedded, isTrue);
            expect(embeddedRoom.roomId, 'room-1');

            // Embedded ChatRoomPage hides back button in its AppBar
            final roomAppBar = find.descendant(
              of: find.byType(ChatRoomPage),
              matching: find.byType(SleraBackButton),
            );
            expect(roomAppBar, findsNothing);

            // Invoking onRoomClosed clears selection cleanly
            embeddedRoom.onRoomClosed?.call();
            await tester.pump();
            expect(find.byType(ChatRoomPage), findsNothing);
            expect(find.text(t.chatSelectConversationTitle), findsOneWidget);
          },
        );
      }
    }

    testWidgets('shows SleraBackButton in top AppBar when ChatPage canPop', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildChatApp(
          locale: const Locale('en'),
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
          home: Navigator(
            pages: const [
              MaterialPage(child: Scaffold(body: Text('Root'))),
              MaterialPage(child: ChatPage()),
            ],
            onDidRemovePage: (_) {},
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(find.byType(SleraBackButton), findsOneWidget);
    });

    testWidgets('preserves single-column list below 960px (390x844 and 840x768)', (
      tester,
    ) async {
      for (final size in const [Size(390, 844), Size(840, 768)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _buildChatApp(
            locale: const Locale('en'),
            theme: appLightTheme.copyWith(
              extensions: [AppThemeExtension.light],
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final t = AppLocalizations.of(
          tester.element(find.byType(ChatPage)),
        )!;
        expect(tester.takeException(), isNull);
        expect(find.text(t.chatSelectConversationTitle), findsNothing);
        expect(find.byType(SleraSliverAppBar), findsOneWidget);
      }
    });
  });
}
