import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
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
                onPressed: () => _showUserSearch(context, ref),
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
                        final otherAvatarAsync = ref.watch(userProfileProvider(otherParticipantId));

                        return Column(
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: otherAvatarAsync.when(
                                data: (p) => UserAvatar(url: p?.avatarUrl, radius: 28),
                                loading: () => CircleAvatar(
                                  radius: 28,
                                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                  child: const AppleLoadingIndicator(size: 16),
                                ),
                                error: (_, _) => CircleAvatar(
                                  radius: 28,
                                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                  child: Text(otherParticipantName.isNotEmpty ? otherParticipantName[0] : '?'),
                                ),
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
                                  'otherParticipantId': otherParticipantId,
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final date = DateTime(dt.year, dt.month, dt.day);

    if (date == today) {
      return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
    if (date == yesterday) {
      return 'Yesterday';
    }
    if (now.difference(dt).inDays < 7) {
      return DateFormat('EEEE').format(dt); // e.g. "Monday"
    }
    return '${dt.day}/${dt.month}/${dt.year.toString().substring(2)}';
  }

  void _showUserSearch(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => const _UserSearchSheet(),
    );
  }
}

class _UserSearchSheet extends ConsumerStatefulWidget {
  const _UserSearchSheet();

  @override
  ConsumerState<_UserSearchSheet> createState() => _UserSearchSheetState();
}

class _UserSearchSheetState extends ConsumerState<_UserSearchSheet> {
  final _searchController = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final profilesAsync = ref.watch(userProfilesProvider);
    final currentUser = ref.watch(authStateProvider).value;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: SearchBar(
              controller: _searchController,
              hintText: t.searchForRecipe.contains('resep') ? 'Cari pengguna...' : 'Search for users...',
              leading: const Icon(CupertinoIcons.search),
              onChanged: (value) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  setState(() => _query = value);
                });
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: profilesAsync.when(
              data: (profiles) {
                final filtered = profiles.where((p) {
                  if (p.id == currentUser?.id) return false;
                  final match = '${p.username} ${p.displayName}'.toLowerCase().contains(_query.toLowerCase());
                  return match;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(child: Text(_query.isEmpty ? 'Start typing to find users' : 'No users found'));
                }

                return ListView.builder(
                  controller: scrollController,
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final profile = filtered[index];
                    return _UserTile(profile: profile);
                  },
                );
              },
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserTile extends ConsumerWidget {
  const _UserTile({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: UserAvatar(url: profile.avatarUrl, radius: 20),
      title: Text(profile.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('@${profile.username}'),
      onTap: () async {
        final controller = ref.read(chatControllerProvider);
        final roomId = await controller.getOrCreateRoom(profile.id, profile.displayName);
        if (context.mounted) {
          Navigator.pop(context);
          context.push(RouteNames.chatRoom, extra: {
            'roomId': roomId,
            'otherParticipantName': profile.displayName,
            'otherParticipantId': profile.id,
          });
        }
      },
    );
  }
}
