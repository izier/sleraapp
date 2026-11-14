import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

class ForwardingPayload {
  const ForwardingPayload({
    this.text = '',
    this.type = 'text',
    this.imageUrl,
    this.videoUrl,
    this.mediaUrls = const [],
    this.mediaTypes = const [],
    this.senderName,
    this.originalMessageId,
    this.previewTitle,
    this.previewSubtitle,
    this.previewImageUrl,
  });

  factory ForwardingPayload.fromMessage(
    ChatMessage message, {
    String? resolvedSenderName,
  }) {
    return ForwardingPayload(
      originalMessageId: message.id,
      text: message.text,
      type: message.type,
      imageUrl: message.imageUrl,
      videoUrl: message.videoUrl,
      mediaUrls: message.mediaUrls,
      mediaTypes: message.mediaTypes,
      senderName: resolvedSenderName,
      previewImageUrl: message.imageUrl ?? (message.mediaUrls.isNotEmpty ? message.mediaUrls.first : null),
      previewSubtitle: message.text.isNotEmpty ? message.text : null,
    );
  }

  final String text;
  final String type;
  final String? imageUrl;
  final String? videoUrl;
  final List<String> mediaUrls;
  final List<String> mediaTypes;
  final String? senderName;
  final String? originalMessageId;
  final String? previewTitle;
  final String? previewSubtitle;
  final String? previewImageUrl;

  String get resolvedTitle {
    if (previewTitle != null && previewTitle!.isNotEmpty) return previewTitle!;
    if (type == 'image' ||
        (mediaUrls.isNotEmpty &&
            mediaTypes.isNotEmpty &&
            mediaTypes.first == 'image')) {
      return 'Photo';
    }
    if (type == 'video' ||
        (mediaUrls.isNotEmpty &&
            mediaTypes.isNotEmpty &&
            mediaTypes.first == 'video')) {
      return 'Video';
    }
    if (type == 'voice') {
      return 'Voice message';
    }
    return senderName ?? 'Message';
  }

  String get resolvedSubtitle {
    if (previewSubtitle != null && previewSubtitle!.isNotEmpty) {
      return previewSubtitle!;
    }
    if (text.isNotEmpty) return text;
    if (type == 'image') return 'Photo';
    if (type == 'video') return 'Video';
    if (mediaUrls.length > 1) return 'Album (${mediaUrls.length} items)';
    return '';
  }

  String? get resolvedImageUrl {
    if (previewImageUrl != null && previewImageUrl!.isNotEmpty) {
      return previewImageUrl;
    }
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl;
    if (mediaUrls.isNotEmpty) return mediaUrls.first;
    return null;
  }
}

class ForwardChatPickerSheet extends ConsumerStatefulWidget {
  const ForwardChatPickerSheet({
    super.key,
    required this.payload,
    this.currentRoomId,
    this.onForwardToCurrentRoom,
  });

  final ForwardingPayload payload;
  final String? currentRoomId;
  final void Function(ForwardingPayload payload)? onForwardToCurrentRoom;

  static Future<void> show(
    BuildContext context, {
    required ForwardingPayload payload,
    String? currentRoomId,
    void Function(ForwardingPayload payload)? onForwardToCurrentRoom,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      maxHeightFactor: 0.75,
      child: ForwardChatPickerSheet(
        payload: payload,
        currentRoomId: currentRoomId,
        onForwardToCurrentRoom: onForwardToCurrentRoom,
      ),
    );
  }

  @override
  ConsumerState<ForwardChatPickerSheet> createState() =>
      _ForwardChatPickerSheetState();
}

class _ForwardChatPickerSheetState
    extends ConsumerState<ForwardChatPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSelectRoom({
    required String roomId,
    required String targetName,
    required String? targetAvatarUrl,
    required String? otherUserId,
  }) {
    Navigator.of(context).pop(); // Close picker

    if (roomId == widget.currentRoomId &&
        widget.onForwardToCurrentRoom != null) {
      widget.onForwardToCurrentRoom!(widget.payload);
      return;
    }

    context.push(
      RouteNames.chatRoom,
      extra: {
        'roomId': roomId,
        'otherParticipantName': targetName,
        'otherParticipantId': otherUserId,
        'forwardingPayload': widget.payload,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';

    final roomsAsync = ref.watch(chatRoomsProvider);
    final followingAsync = currentUserId.isNotEmpty
        ? ref.watch(followingProvider(currentUserId))
        : const AsyncValue.data(<UserProfile>[]);

    final t = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        leading: SleraIconButton.ghost(
          appIcon: AppIcons.close,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(t.forwardToTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: AppSearchBar(
              controller: _searchController,
              hintText: t.searchChatsPeople,
              onChanged: (val) =>
                  setState(() => _query = val.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: roomsAsync.when(
              data: (rooms) {
                final filteredRooms = rooms.where((r) {
                  if (_query.isEmpty) return true;
                  final name = r.isGroup
                      ? (r.groupName ?? '')
                      : (r.participantNames.entries
                            .firstWhere(
                              (e) => e.key != currentUserId,
                              orElse: () => const MapEntry('', ''),
                            )
                            .value);
                  return name.toLowerCase().contains(_query);
                }).toList();

                return ListView(
                  children: [
                    if (filteredRooms.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.xs,
                        ),
                        child: Text(
                          t.recentChats,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      ...filteredRooms.map((room) {
                        final isGroup = room.isGroup;
                        final otherId = room.participantIds.firstWhere(
                          (id) => id != currentUserId,
                          orElse: () => '',
                        );
                        final targetName = isGroup
                            ? (room.groupName ?? 'Group')
                            : (room.participantNames[otherId] ?? 'Chat');
                        final avatarUrl = isGroup ? room.groupAvatarUrl : null;

                        return ListTile(
                          leading: isGroup
                              ? UserAvatar(
                                  url: avatarUrl,
                                  isGroup: true,
                                  radius: 22,
                                )
                              : UserAvatar(
                                  url: ref
                                      .watch(userProfileProvider(otherId))
                                      .value
                                      ?.avatarUrl,
                                  radius: 22,
                                ),
                          title: Text(
                            targetName,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            isGroup
                                ? '${room.participantIds.length} members'
                                : (room.lastMessage ?? 'Direct message'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          trailing: AppIcon(
                            AppIcons.forward,
                            size: AppIconSize.inline,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          onTap: () => _onSelectRoom(
                            roomId: room.id,
                            targetName: targetName,
                            targetAvatarUrl: avatarUrl,
                            otherUserId: isGroup ? null : otherId,
                          ),
                        );
                      }),
                    ],
                    followingAsync.when(
                      data: (following) {
                        final filteredFollowing = following.where((u) {
                          if (_query.isEmpty) return true;
                          return u.displayName.toLowerCase().contains(_query) ||
                              u.username.toLowerCase().contains(_query);
                        }).toList();

                        if (filteredFollowing.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.md,
                                AppSpacing.md,
                                AppSpacing.xs,
                              ),
                              child: Text(
                                t.contactsAndFollowing,
                                style: AppTypography.caption1.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            ...filteredFollowing.map((user) {
                              return ListTile(
                                leading: UserAvatar(
                                  url: user.avatarUrl,
                                  radius: 22,
                                ),
                                title: Text(
                                  user.displayName,
                                  style: AppTypography.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '@${user.username}',
                                  style: AppTypography.caption2.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: AppIcon(
                                  AppIcons.forward,
                                  size: AppIconSize.inline,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                onTap: () async {
                                  Navigator.of(context).pop();
                                  final roomId = await ref
                                      .read(chatControllerProvider)
                                      .getOrCreateRoom(
                                        user.id,
                                        user.displayName,
                                      );
                                  if (context.mounted) {
                                    context.push(
                                      RouteNames.chatRoom,
                                      extra: {
                                        'roomId': roomId,
                                        'otherParticipantName':
                                            user.displayName,
                                        'otherParticipantId': user.id,
                                        'forwardingPayload': widget.payload,
                                      },
                                    );
                                  }
                                },
                              );
                            }),
                          ],
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (err, stack) => const SizedBox.shrink(),
                    ),
                  ],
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
