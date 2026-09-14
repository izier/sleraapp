import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';
import '../widgets/media_gallery_viewer.dart';
import '../widgets/voice_note_bubble.dart';
import '../widgets/chat_delete_modal.dart';
import '../widgets/chat_mute_modal.dart';
import 'profile_picture_viewer_page.dart';

class ChatDetailMediaItem {
  const ChatDetailMediaItem({
    required this.url,
    this.thumbnailUrl,
    this.isVideo = false,
    required this.message,
    required this.indexInGroup,
  });

  final String url;
  final String? thumbnailUrl;
  final bool isVideo;
  final ChatMessage message;
  final int indexInGroup;
}

class ChatDetailPage extends ConsumerStatefulWidget {
  const ChatDetailPage({
    super.key,
    required this.roomId,
    required this.otherParticipantName,
    this.otherParticipantId,
  });

  final String roomId;
  final String otherParticipantName;
  final String? otherParticipantId;

  @override
  ConsumerState<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends ConsumerState<ChatDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showMuteDialog(BuildContext context, ChatRoom room) {
    final currentUser = ref.read(authStateProvider).value;
    final isMuted = room.isMutedFor(currentUser?.id ?? '');

    if (isMuted) {
      ref.read(chatControllerProvider).toggleMuteChat(
            roomId: widget.roomId,
            isMuted: false,
          );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notifications unmuted')),
      );
      return;
    }

    ChatMuteModal.show(
      context,
      onMute: (duration) {
        ref.read(chatControllerProvider).toggleMuteChat(
              roomId: widget.roomId,
              isMuted: true,
              duration: duration,
            );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notifications muted')),
        );
      },
    );
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.chatClearHistory,
      message: t.chatClearHistoryConfirm,
      confirmText: t.chatClearHistory,
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      await ref
          .read(chatControllerProvider)
          .clearChatHistory(roomId: widget.roomId);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.chatClearHistory)),
        );
      }
    }
  }

  void _confirmDeleteChat(BuildContext context) {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);

    ChatDeleteModal.show(
      context,
      onDeleteForEveryone: () async {
        try {
          await ref
              .read(chatControllerProvider)
              .deleteChatForBoth(roomId: widget.roomId);
          if (mounted) {
            router.pop(); // Pop detail page
            router.pop(); // Pop room page back to chat list
          }
        } catch (e) {
          if (mounted) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Failed to delete chat')),
            );
          }
        }
      },
      onDeleteForMe: () async {
        try {
          await ref
              .read(chatControllerProvider)
              .deleteChatForMe(roomId: widget.roomId);
          if (mounted) {
            router.pop(); // Pop detail page
            router.pop(); // Pop room page back to chat list
          }
        } catch (e) {
          if (mounted) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Failed to delete chat')),
            );
          }
        }
      },
    );
  }

  void _startCall({required bool isVideo}) async {
    if (widget.otherParticipantId == null) return;
    try {
      final callId = await ref.read(chatControllerProvider).initiateCall(
            roomId: widget.roomId,
            receiverId: widget.otherParticipantId!,
            receiverName: widget.otherParticipantName,
            type: isVideo ? CallType.video : CallType.audio,
          );
      if (mounted) {
        context.push(
          RouteNames.callScreen,
          extra: {
            'callId': callId,
            'roomId': widget.roomId,
            'isCaller': true,
            'receiverName': widget.otherParticipantName,
            'receiverId': widget.otherParticipantId,
            'isVideo': isVideo,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start call: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.watch(authStateProvider).value;

    final rooms = ref.watch(chatRoomsProvider).value ?? [];
    final currentRoom = rooms.firstWhere(
      (r) => r.id == widget.roomId,
      orElse: () => ChatRoom(
        id: widget.roomId,
        participantIds: const [],
        participantNames: const {},
      ),
    );

    final otherProfileAsync = widget.otherParticipantId != null
        ? ref.watch(userProfileProvider(widget.otherParticipantId!))
        : const AsyncValue.data(null);
    final otherProfile = otherProfileAsync.value;

    final isPinned = currentRoom.pinnedByUsers.contains(currentUser?.id);
    final isMuted = currentRoom.isMutedFor(currentUser?.id ?? '');
    final isGroup = currentRoom.isGroup;

    final messages = ref.watch(chatMessagesProvider(widget.roomId)).value ?? [];

    // Filter and flatten shared media items (images, videos, and multi-image albums)
    final List<ChatDetailMediaItem> mediaItems = [];
    for (final m in messages) {
      if (m.mediaUrls.isNotEmpty) {
        for (var i = 0; i < m.mediaUrls.length; i++) {
          final u = m.mediaUrls[i];
          final isVid = i < m.mediaTypes.length
              ? m.mediaTypes[i] == 'video'
              : (m.type == 'video');
          mediaItems.add(
            ChatDetailMediaItem(
              url: u,
              thumbnailUrl: isVid ? m.videoThumbnailUrl : null,
              isVideo: isVid,
              message: m,
              indexInGroup: i,
            ),
          );
        }
      } else if (m.imageUrl != null && m.imageUrl!.isNotEmpty) {
        mediaItems.add(
          ChatDetailMediaItem(
            url: m.imageUrl!,
            isVideo: m.type == 'video',
            thumbnailUrl: m.videoThumbnailUrl,
            message: m,
            indexInGroup: 0,
          ),
        );
      } else if (m.videoUrl != null && m.videoUrl!.isNotEmpty) {
        mediaItems.add(
          ChatDetailMediaItem(
            url: m.videoUrl!,
            thumbnailUrl: m.videoThumbnailUrl,
            isVideo: true,
            message: m,
            indexInGroup: 0,
          ),
        );
      }
    }

    final recipeMessages = messages
        .where((m) => m.type == 'recipe' && m.recipeId != null)
        .toList();
    final voiceMessages = messages
        .where((m) => m.type == 'voice' || m.audioUrl != null)
        .toList();
    final linkMessages = messages
        .where((m) => m.text.contains('http://') || m.text.contains('https://'))
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.chatDetails),
        actions: [
          IconButton(
            icon: Icon(
              isPinned ? CupertinoIcons.pin_slash_fill : CupertinoIcons.pin_fill,
              color: isPinned ? theme.colorScheme.primary : null,
            ),
            tooltip: isPinned ? t.chatUnpin : t.chatPin,
            onPressed: () {
              ref.read(chatControllerProvider).togglePinChat(
                    roomId: widget.roomId,
                    isPinned: !isPinned,
                  );
            },
          ),
          PopupMenuButton<String>(
            onSelected: (val) async {
              switch (val) {
                case 'mute':
                  _showMuteDialog(context, currentRoom);
                  break;
                case 'sharing':
                  final messenger = ScaffoldMessenger.of(context);
                  final newRestricted = !currentRoom.isSharingRestricted;
                  await ref.read(chatControllerProvider).toggleSharingRestriction(
                        roomId: widget.roomId,
                        isSharingRestricted: newRestricted,
                      );
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          newRestricted
                              ? 'Sharing restricted in this chat'
                              : 'Sharing enabled for this chat',
                        ),
                      ),
                    );
                  }
                  break;
                case 'clear':
                  _confirmClearHistory(context);
                  break;
                case 'block':
                  if (widget.otherParticipantId != null) {
                    final messenger = ScaffoldMessenger.of(context);
                    await ref.read(socialActionsProvider.notifier).blockUser(widget.otherParticipantId!);
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(content: Text('User blocked')),
                      );
                    }
                  }
                  break;
                case 'unblock':
                  if (widget.otherParticipantId != null) {
                    final messenger = ScaffoldMessenger.of(context);
                    await ref.read(socialActionsProvider.notifier).unblockUser(widget.otherParticipantId!);
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(content: Text('User unblocked')),
                      );
                    }
                  }
                  break;
                case 'delete':
                  _confirmDeleteChat(context);
                  break;
              }
            },
            itemBuilder: (context) {
              final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};
              final isBlockedByMe = widget.otherParticipantId != null &&
                  blockedUsers.contains(widget.otherParticipantId);

              return [
                PopupMenuItem(
                  value: 'mute',
                  child: Row(
                    children: [
                      Icon(
                        isMuted ? CupertinoIcons.bell : CupertinoIcons.bell_slash,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isMuted ? t.chatUnmuteNotifications : t.chatMuteNotifications,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'sharing',
                  child: Row(
                    children: [
                      Icon(
                        currentRoom.isSharingRestricted
                            ? CupertinoIcons.share_solid
                            : CupertinoIcons.slash_circle,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        currentRoom.isSharingRestricted
                            ? 'Enable sharing'
                            : 'Disable sharing',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'clear',
                  child: Row(
                    children: [
                      const Icon(
                        CupertinoIcons.clear_thick,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        t.chatClearHistory,
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.otherParticipantId != null)
                  PopupMenuItem(
                    value: isBlockedByMe ? 'unblock' : 'block',
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.slash_circle,
                          size: 18,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isBlockedByMe ? 'Unblock user' : 'Block user',
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(
                        CupertinoIcons.trash,
                        size: 18,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        t.chatDeleteChat,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 16),
                // Avatar with Profile Tap
                GestureDetector(
                  onTap: () {
                    final avatarUrl = isGroup
                        ? currentRoom.groupAvatarUrl
                        : otherProfile?.avatarUrl;
                    if (avatarUrl != null && avatarUrl.isNotEmpty) {
                      ProfilePictureViewerPage.show(
                        context,
                        imageUrl: avatarUrl,
                        heroTag: 'chat_detail_avatar_${widget.roomId}',
                        title: isGroup
                            ? (currentRoom.groupName ?? t.chatGroupChat)
                            : (otherProfile?.displayName.isNotEmpty == true
                                ? otherProfile!.displayName
                                : widget.otherParticipantName),
                      );
                    } else if (!isGroup && widget.otherParticipantId != null) {
                      context.push(
                        RouteNames.userProfilePath(widget.otherParticipantId!),
                      );
                    }
                  },
                  child: Hero(
                    tag: 'chat_detail_avatar_${widget.roomId}',
                    child: UserAvatar(
                      radius: 46,
                      url: isGroup
                          ? currentRoom.groupAvatarUrl
                          : otherProfile?.avatarUrl,
                      isGroup: isGroup,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Name & Subtitle
                Text(
                  isGroup
                      ? (currentRoom.groupName ?? t.chatGroupChat)
                      : (otherProfile?.displayName.isNotEmpty == true
                          ? otherProfile!.displayName
                          : widget.otherParticipantName),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!isGroup && otherProfile?.username != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '@${otherProfile!.username}',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Quick Action Bar (Call, Video, Mute, Search, Profile)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (!isGroup) ...[
                        _buildQuickAction(
                          context,
                          icon: CupertinoIcons.phone_fill,
                          label: t.chatCall,
                          onTap: () => _startCall(isVideo: false),
                        ),
                        _buildQuickAction(
                          context,
                          icon: CupertinoIcons.videocam_fill,
                          label: t.chatVideo,
                          onTap: () => _startCall(isVideo: true),
                        ),
                      ],
                      _buildQuickAction(
                        context,
                        icon: isMuted
                            ? CupertinoIcons.bell_slash_fill
                            : CupertinoIcons.bell_fill,
                        label: isMuted ? t.chatMuted : t.chatMute,
                        isActive: isMuted,
                        onTap: () => _showMuteDialog(context, currentRoom),
                      ),
                      if (!isGroup && widget.otherParticipantId != null)
                        _buildQuickAction(
                          context,
                          icon: CupertinoIcons.person_crop_circle_fill,
                          label: t.profile,
                          onTap: () {
                            context.push(
                              RouteNames.userProfilePath(widget.otherParticipantId!),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverSubTabBarDelegate(
              backgroundColor: theme.scaffoldBackgroundColor,
              child: SleraSubTabBar<int>.controller(
                tabController: _tabController,
                items: [
                  SleraSubTabItem(
                    value: 0,
                    label: t.chatTabMedia(0).split(RegExp(r'\s*\(')).first,
                    badge: '${mediaItems.length}',
                  ),
                  SleraSubTabItem(
                    value: 1,
                    label: t.chatTabRecipes(0).split(RegExp(r'\s*\(')).first,
                    badge: '${recipeMessages.length}',
                  ),
                  SleraSubTabItem(
                    value: 2,
                    label: t.chatTabAudio(0).split(RegExp(r'\s*\(')).first,
                    badge: '${voiceMessages.length}',
                  ),
                  SleraSubTabItem(
                    value: 3,
                    label: t.chatTabLinks(0).split(RegExp(r'\s*\(')).first,
                    badge: '${linkMessages.length}',
                  ),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Photos & Videos
            mediaItems.isEmpty
                ? Center(child: Text(t.chatNoSharedMedia))
                : GridView.builder(
                    padding: const EdgeInsets.all(4),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 4,
                      mainAxisSpacing: 4,
                    ),
                    itemCount: mediaItems.length,
                    itemBuilder: (context, index) {
                      final item = mediaItems[index];
                      final displayUrl = item.thumbnailUrl ?? item.url;
                      return GestureDetector(
                        onTap: () {
                          MediaGalleryViewer.show(
                            context,
                            mediaItems: mediaItems.map((m) {
                              return ChatMediaItem(
                                url: m.url,
                                thumbnailUrl: m.thumbnailUrl,
                                isVideo: m.isVideo,
                                caption: m.message.text.isNotEmpty ? m.message.text : null,
                                senderName: currentRoom.participantNames[m.message.senderId] ??
                                    (m.message.senderId == currentUser?.id ? t.you : null),
                                timestamp: m.message.timestamp,
                                messageId: m.message.id,
                              );
                            }).toList(),
                            initialIndex: index,
                            onGoToMessage: (viewerIndex) {
                              Navigator.of(context, rootNavigator: true).pop();
                              Navigator.of(context).pop(mediaItems[viewerIndex].message.id);
                            },
                          );
                        },
                        onLongPress: () {
                          _showGoToMessageDialog(context, item.message.id);
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: displayUrl,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: isDark ? Colors.grey[900] : Colors.grey[200],
                                child: const Center(
                                  child: AppleLoadingIndicator(size: 16),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: isDark ? Colors.grey[900] : Colors.grey[200],
                                child: Icon(
                                  item.isVideo
                                      ? CupertinoIcons.film
                                      : CupertinoIcons.photo,
                                  color: Colors.white60,
                                ),
                              ),
                            ),
                            if (item.isVideo)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Colors.black45,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    CupertinoIcons.play_fill,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),

            // Tab 2: Shared Recipes
            recipeMessages.isEmpty
                ? Center(child: Text(t.chatNoSharedRecipes))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: recipeMessages.length,
                    itemBuilder: (context, index) {
                      final item = recipeMessages[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: item.imageUrl != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: item.imageUrl!,
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => const SizedBox(
                                      width: 50,
                                      height: 50,
                                      child: Center(child: AppleLoadingIndicator(size: 14)),
                                    ),
                                    errorWidget: (context, url, error) => const Icon(CupertinoIcons.book),
                                  ),
                                )
                              : const Icon(CupertinoIcons.book),
                          title: Text(item.recipeTitle ?? t.recipe),
                          subtitle: Text(
                            DateFormat('MMM d, yyyy').format(item.timestamp),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(CupertinoIcons.bubble_left, size: 18),
                                tooltip: 'Go to message',
                                onPressed: () => Navigator.of(context).pop(item.id),
                              ),
                              const Icon(CupertinoIcons.chevron_right, size: 16),
                            ],
                          ),
                          onTap: () {
                            if (item.recipeId != null) {
                              context.push(
                                RouteNames.recipeDetailPath(item.recipeId!),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),

            // Tab 3: Voice Notes
            voiceMessages.isEmpty
                ? Center(child: Text(t.chatNoSharedAudio))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: voiceMessages.length,
                    itemBuilder: (context, index) {
                      final item = voiceMessages[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? theme.colorScheme.surfaceContainerHigh
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark ? Colors.white10 : Colors.black12,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  CupertinoIcons.waveform,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  DateFormat('MMM d, yyyy · HH:mm').format(item.timestamp),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(CupertinoIcons.bubble_left, size: 18),
                                  tooltip: 'Go to message',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => Navigator.of(context).pop(item.id),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            VoiceNoteBubble(
                              audioUrl: item.audioUrl ?? '',
                              durationSeconds: item.audioDurationSeconds ?? 0,
                              isCurrentUser: item.senderId == currentUser?.id,
                            ),
                          ],
                        ),
                      );
                    },
                  ),

            // Tab 4: Links
            linkMessages.isEmpty
                ? Center(child: Text(t.chatNoSharedLinks))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: linkMessages.length,
                    itemBuilder: (context, index) {
                      final item = linkMessages[index];
                      // Extract first link
                      final urlMatch = RegExp(r'https?://[^\s]+').firstMatch(item.text);
                      final url = urlMatch?.group(0);

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            child: Icon(
                              CupertinoIcons.link,
                              color: theme.colorScheme.onSurfaceVariant,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            item.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            DateFormat('MMM d, yyyy · HH:mm').format(item.timestamp),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(CupertinoIcons.bubble_left, size: 18),
                                tooltip: 'Go to message',
                                onPressed: () => Navigator.of(context).pop(item.id),
                              ),
                              const Icon(CupertinoIcons.arrow_up_right, size: 16),
                            ],
                          ),
                          onTap: () async {
                            if (url != null) {
                              final uri = Uri.tryParse(url);
                              if (uri != null && await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            }
                          },
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }

  void _showGoToMessageDialog(BuildContext context, String messageId) {
    AppBottomSheet.show<void>(
      context: context,
      showDragHandle: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              CupertinoIcons.bubble_left,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Go to message'),
            onTap: () {
              Navigator.pop(context);
              Navigator.of(context).pop(messageId);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isActive
                  ? theme.colorScheme.primary
                  : theme.colorScheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive
                  ? Colors.white
                  : theme.colorScheme.onSurfaceVariant,
              size: 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _SliverSubTabBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverSubTabBarDelegate({required this.child, required this.backgroundColor});

  final Widget child;
  final Color backgroundColor;

  @override
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
      alignment: Alignment.center,
      child: child,
    );
  }

  @override
  bool shouldRebuild(_SliverSubTabBarDelegate oldDelegate) {
    return true;
  }
}
