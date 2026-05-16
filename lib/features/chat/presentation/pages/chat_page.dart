import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/chat_provider.dart';

class ChatPage extends ConsumerWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.watch(authStateProvider).value;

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
                onPressed: () {
                  // TODO: New Chat
                },
              ),
            ],
          ),
          roomsAsync.when(
            data: (rooms) => SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                FloatingNavBar.totalHeight(context),
              ),
              sliver: rooms.isEmpty
                  ? const SliverFillRemaining(
                      child: Center(child: Text('No messages yet.')),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final room = rooms[index];
                        final otherParticipantId = room.participantIds.firstWhere(
                          (id) => id != currentUser?.id,
                          orElse: () => '',
                        );
                        final otherParticipantName = room.participantNames[otherParticipantId] ?? 'Unknown';

                        return Column(
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 28,
                                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                child: Text(otherParticipantName[0]),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      otherParticipantName,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (room.lastMessageTime != null)
                                    Text(
                                      _formatTime(room.lastMessageTime!),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  room.lastMessage ?? 'No messages yet',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              onTap: () {
                                context.push(RouteNames.chatRoom, extra: {
                                  'roomId': room.id,
                                  'otherParticipantName': otherParticipantName,
                                });
                              },
                            ),
                            if (index < rooms.length - 1)
                              Divider(
                                indent: 72,
                                color: theme.colorScheme.outlineVariant,
                              ),
                          ],
                        );
                      }, childCount: rooms.length),
                    ),
            ),
            loading: () => const SliverFillRemaining(
              child: Center(child: AppleLoadingIndicator()),
            ),
            error: (e, _) => SliverFillRemaining(
              child: Center(child: Text(e.toString())),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
