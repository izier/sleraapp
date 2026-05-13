import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    // Mock chats
    final chats = [
      _ChatItem(
        name: 'Chef Gordon',
        lastMessage: 'Your risotto technique is improving!',
        time: '9:41 AM',
        unreadCount: 1,
      ),
      _ChatItem(
        name: 'Jamie Oliver',
        lastMessage: 'A lovely bit of olive oil will do.',
        time: 'Yesterday',
      ),
      _ChatItem(
        name: 'Nigella Lawson',
        lastMessage: 'The chocolate cake was divine.',
        time: 'Monday',
      ),
    ];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(t.chat),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            actions: [
              IconButton(
                icon: const Icon(CupertinoIcons.square_pencil),
                onPressed: () {},
              ),
            ],
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              FloatingNavBar.totalHeight(context),
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final chat = chats[index];
                return Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        child: Text(chat.name[0]),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            chat.time,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                chat.lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            if (chat.unreadCount > 0)
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${chat.unreadCount}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      onTap: () {},
                    ),
                    if (index < chats.length - 1)
                      Divider(
                        indent: 72,
                        color: theme.colorScheme.outlineVariant,
                      ),
                  ],
                );
              }, childCount: chats.length),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatItem {
  _ChatItem({
    required this.name,
    required this.lastMessage,
    required this.time,
    this.unreadCount = 0,
  });
  final String name;
  final String lastMessage;
  final String time;
  final int unreadCount;
}
