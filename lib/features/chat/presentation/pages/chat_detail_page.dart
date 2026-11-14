import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../utils/call_permission_helper.dart';
import '../providers/chat_provider.dart';
import '../providers/call_overlay_provider.dart';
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
    _tabController = TabController(length: 6, vsync: this);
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
      ref
          .read(chatControllerProvider)
          .toggleMuteChat(roomId: widget.roomId, isMuted: false);
      SleraToast.info(
        context,
        AppLocalizations.of(context)!.notificationsUnmuted,
      );
      return;
    }

    ChatMuteModal.show(
      context,
      onMute: (duration) {
        ref
            .read(chatControllerProvider)
            .toggleMuteChat(
              roomId: widget.roomId,
              isMuted: true,
              duration: duration,
            );
        SleraToast.info(
          context,
          AppLocalizations.of(context)!.notificationsMuted,
        );
      },
    );
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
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
      if (context.mounted) {
        SleraToast.info(context, t.chatClearHistory);
      }
    }
  }

  void _confirmDeleteChat(BuildContext context) {
    final router = GoRouter.of(context);
    final t = AppLocalizations.of(context)!;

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
          if (context.mounted) {
            SleraToast.error(context, t.failedToDeleteChat);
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
          if (context.mounted) {
            SleraToast.error(context, t.failedToDeleteChat);
          }
        }
      },
    );
  }

  void _startCall({required bool isVideo}) async {
    if (widget.otherParticipantId == null) return;

    final t = AppLocalizations.of(context)!;
    if (ref.read(callOverlayProvider).hasActiveCall) {
      SleraToast.warning(context, t.callAlreadyActive);
      return;
    }

    final hasPermission = await CallPermissionHelper.requestCallPermissions(
      context: context,
      isVideo: isVideo,
    );
    if (!hasPermission || !mounted) return;

    try {
      final callId = await ref
          .read(chatControllerProvider)
          .initiateCall(
            roomId: widget.roomId,
            receiverId: widget.otherParticipantId!,
            receiverName: widget.otherParticipantName,
            type: isVideo ? CallType.video : CallType.audio,
          );

      ref
          .read(callOverlayProvider.notifier)
          .initCall(
            callId: callId,
            roomId: widget.roomId,
            isCaller: true,
            receiverName: widget.otherParticipantName,
            isVideo: isVideo,
            isGroupCall: false,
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
        SleraToast.error(
          context,
          AppLocalizations.of(context)!.failedToStartCall(e.toString()),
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
        .where(
          (m) =>
              (m.recipeId != null && m.recipeId!.isNotEmpty) ||
              (m.videoPostId != null && m.videoPostId!.isNotEmpty),
        )
        .toList();
    final voiceMessages = messages
        .where((m) => m.type == 'voice' || m.audioUrl != null)
        .toList();
    final linkMessages = messages
        .where((m) => m.text.contains('http://') || m.text.contains('https://'))
        .toList();
    final docMessages = messages
        .where(
          (m) =>
              m.type == 'document' ||
              m.type == 'file' ||
              m.text.toLowerCase().endsWith('.pdf') ||
              m.text.toLowerCase().endsWith('.docx'),
        )
        .toList();
    final miscMessages = messages
        .where(
          (m) =>
              m.pollQuestion != null ||
              m.shoppingListItems.isNotEmpty ||
              m.checklistItems.isNotEmpty ||
              m.pantryItemName != null ||
              m.cookingSessionId != null,
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: SleraIconButton.ghost(
          appIcon: AppIcons.back,
          onPressed: () => context.pop(),
        ),
        title: Text(t.chatDetails),
        actions: [
          SleraIconButton.ghost(
            appIcon: isPinned ? AppIcons.pinSlash : AppIcons.pin,
            selected: true,
            iconColor: isPinned ? theme.colorScheme.primary : null,
            tooltip: isPinned ? t.chatUnpin : t.chatPin,
            onPressed: () {
              ref
                  .read(chatControllerProvider)
                  .togglePinChat(roomId: widget.roomId, isPinned: !isPinned);
            },
          ),
          PopupMenuButton<String>(
            onSelected: (val) async {
              switch (val) {
                case 'mute':
                  _showMuteDialog(context, currentRoom);
                  break;
                case 'sharing':
                  final newRestricted = !currentRoom.isSharingRestricted;
                  await ref
                      .read(chatControllerProvider)
                      .toggleSharingRestriction(
                        roomId: widget.roomId,
                        isSharingRestricted: newRestricted,
                      );
                  if (context.mounted) {
                    SleraToast.info(
                      context,
                      newRestricted
                          ? t.sharingRestrictedToast
                          : t.sharingEnabledToast,
                    );
                  }
                  break;
                case 'clear':
                  _confirmClearHistory(context);
                  break;
                case 'block':
                  if (widget.otherParticipantId != null) {
                    await ref
                        .read(socialActionsProvider.notifier)
                        .blockUser(widget.otherParticipantId!);
                    if (context.mounted) {
                      SleraToast.info(
                        context,
                        t.userBlocked,
                        openRoute: RouteNames.blockedUsers,
                      );
                    }
                  }
                  break;
                case 'unblock':
                  if (widget.otherParticipantId != null) {
                    await ref
                        .read(socialActionsProvider.notifier)
                        .unblockUser(widget.otherParticipantId!);
                    if (context.mounted) {
                      SleraToast.success(context, t.userUnblocked);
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
              final isBlockedByMe =
                  widget.otherParticipantId != null &&
                  blockedUsers.contains(widget.otherParticipantId);

              return [
                PopupMenuItem(
                  value: 'mute',
                  child: Row(
                    children: [
                      Icon(
                        isMuted
                            ? AppIcons.bell.outline
                            : Icons.notifications_off_outlined,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        isMuted
                            ? t.chatUnmuteNotifications
                            : t.chatMuteNotifications,
                        style: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurface,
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
                            ? AppIcons.share.fill
                            : Icons.block_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        currentRoom.isSharingRestricted
                            ? 'Enable sharing'
                            : 'Disable sharing',
                        style: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurface,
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
                        Icons.cleaning_services_outlined,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        t.chatClearHistory,
                        style: AppTypography.subheadline.copyWith(
                          color: AppColors.warning,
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
                          Icons.block_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          isBlockedByMe ? 'Unblock user' : 'Block user',
                          style: AppTypography.subheadline.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const AppIcon(
                        AppIcons.delete,
                        size: 18,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        t.chatDeleteChat,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: AppColors.error,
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
                          icon: AppIcons.phone.fill,
                          label: t.chatCall,
                          onTap: () => _startCall(isVideo: false),
                        ),
                        _buildQuickAction(
                          context,
                          icon: AppIcons.videocam.fill,
                          label: t.chatVideo,
                          onTap: () => _startCall(isVideo: true),
                        ),
                      ],
                      _buildQuickAction(
                        context,
                        icon: isMuted
                            ? Icons.notifications_off_rounded
                            : AppIcons.bell.fill,
                        label: isMuted ? t.chatMuted : t.chatMute,
                        isActive: isMuted,
                        onTap: () => _showMuteDialog(context, currentRoom),
                      ),
                      if (!isGroup && widget.otherParticipantId != null)
                        _buildQuickAction(
                          context,
                          icon: Icons.account_circle_rounded,
                          label: t.profile,
                          onTap: () {
                            context.push(
                              RouteNames.userProfilePath(
                                widget.otherParticipantId!,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: SliverSleraTabBarDelegate(
              tabController: _tabController,
              isScrollable: false,
              collapseInactive: true,
              items: [
                SleraTabItem(
                  value: 0,
                  label: t.tabMedia,
                  iconPair: AppIcons.gallery,
                ),
                SleraTabItem(
                  value: 1,
                  label: t.tabDocs,
                  iconPair: AppIcons.docText,
                ),
                SleraTabItem(
                  value: 2,
                  label: t.tabLinks,
                  iconPair: AppIcons.link,
                ),
                SleraTabItem(
                  value: 3,
                  label: t.tabAudio,
                  iconPair: AppIcons.mic,
                ),
                SleraTabItem(
                  value: 4,
                  label: t.tabRecipes,
                  iconPair: AppIcons.recipes,
                ),
                SleraTabItem(
                  value: 5,
                  label: t.tabMisc,
                  iconPair: AppIcons.grid,
                ),
              ],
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
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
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
                                caption: m.message.text.isNotEmpty
                                    ? m.message.text
                                    : null,
                                senderName:
                                    currentRoom.participantNames[m
                                        .message
                                        .senderId] ??
                                    (m.message.senderId == currentUser?.id
                                        ? t.you
                                        : null),
                                timestamp: m.message.timestamp,
                                messageId: m.message.id,
                              );
                            }).toList(),
                            initialIndex: index,
                            onGoToMessage: (viewerIndex) {
                              Navigator.of(context, rootNavigator: true).pop();
                              Navigator.of(
                                context,
                              ).pop(mediaItems[viewerIndex].message.id);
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
                                color: isDark
                                    ? AppColors.surfaceAltDark
                                    : AppColors.surfaceAlt,
                                child: const Center(
                                  child: AppleLoadingIndicator(size: 16),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: isDark
                                    ? AppColors.surfaceAltDark
                                    : AppColors.surfaceAlt,
                                child: Icon(
                                  item.isVideo
                                      ? Icons.movie_rounded
                                      : AppIcons.gallery.outline,
                                  color: isDark
                                      ? AppColors.textTertiaryDark
                                      : AppColors.textTertiary,
                                ),
                              ),
                            ),
                            if (item.isVideo)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: AppColors.overlayMid,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const AppIcon(
                                    AppIcons.play,
                                    selected: true,
                                    color: AppColors.textOnDark,
                                    size: 16,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),

            // Tab 2: Documents
            docMessages.isEmpty
                ? Center(
                    child: Text(
                      t.noSharedDocuments,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: docMessages.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final m = docMessages[idx];
                      return ListTile(
                        leading: const AppIcon(AppIcons.docText, selected: true),
                        title: Text(
                          m.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          DateFormat('MMM d, yyyy · HH:mm').format(m.timestamp),
                          style: AppTypography.caption1,
                        ),
                      );
                    },
                  ),

            // Tab 3: Links
            linkMessages.isEmpty
                ? Center(child: Text(t.chatNoSharedLinks))
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    itemCount: linkMessages.length,
                    itemBuilder: (context, index) {
                      final item = linkMessages[index];
                      final urlMatch = RegExp(
                        r'https?://[^\s]+',
                      ).firstMatch(item.text);
                      final url = urlMatch?.group(0);

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            child: AppIcon(
                              AppIcons.link,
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
                            DateFormat(
                              'MMM d, yyyy · HH:mm',
                            ).format(item.timestamp),
                            style: AppTypography.caption1,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SleraIconButton.ghost(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.chat,
                                tooltip: t.goToMessage,
                                onPressed: () =>
                                    Navigator.of(context).pop(item.id),
                              ),
                              const AppIcon(
                                AppIcons.externalLink,
                                size: 16,
                              ),
                            ],
                          ),
                          onTap: () async {
                            if (url != null) {
                              final uri = Uri.tryParse(url);
                              if (uri != null && await canLaunchUrl(uri)) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            }
                          },
                        ),
                      );
                    },
                  ),

            // Tab 4: Audio
            voiceMessages.isEmpty
                ? Center(child: Text(t.chatNoSharedAudio))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: voiceMessages.length,
                    itemBuilder: (context, index) {
                      final item = voiceMessages[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? theme.colorScheme.surfaceContainerHigh
                              : AppColors.bgLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? AppColors.dividerDark
                                : AppColors.dividerLight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  DateFormat(
                                    'MMM d, yyyy · HH:mm',
                                  ).format(item.timestamp),
                                  style: AppTypography.caption2.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                SleraIconButton.ghost(
                                  size: SleraIconButtonSize.small,
                                  appIcon: AppIcons.chat,
                                  tooltip: t.goToMessage,
                                  onPressed: () =>
                                      Navigator.of(context).pop(item.id),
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

            // Tab 5: Recipes & Bites
            recipeMessages.isEmpty
                ? Center(child: Text(t.chatNoSharedRecipes))
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    itemCount: recipeMessages.length,
                    itemBuilder: (context, index) {
                      final item = recipeMessages[index];
                      final isRecipe =
                          item.recipeId != null && item.recipeId!.isNotEmpty;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                        child: ListTile(
                          leading: item.imageUrl != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(AppRadius.xs),
                                  child: CachedNetworkImage(
                                    imageUrl: item.imageUrl!,
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) =>
                                        const SizedBox(
                                          width: 50,
                                          height: 50,
                                          child: Center(
                                            child: AppleLoadingIndicator(
                                              size: 14,
                                            ),
                                          ),
                                        ),
                                    errorWidget: (context, url, error) =>
                                        const AppIcon(AppIcons.recipes),
                                  ),
                                )
                              : AppIcon(
                                  isRecipe
                                      ? AppIcons.recipes
                                      : AppIcons.video,
                                ),
                          title: Text(
                            item.recipeTitle ??
                                item.videoPostTitle ??
                                item.text,
                          ),
                          subtitle: Text(
                            DateFormat('MMM d, yyyy').format(item.timestamp),
                            style: AppTypography.caption1,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SleraIconButton.ghost(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.chat,
                                tooltip: t.goToMessage,
                                onPressed: () =>
                                    Navigator.of(context).pop(item.id),
                              ),
                              const AppIcon(
                                AppIcons.forward,
                                size: 16,
                              ),
                            ],
                          ),
                          onTap: () {
                            if (isRecipe && item.recipeId != null) {
                              context.push(
                                RouteNames.recipeDetailPath(item.recipeId!),
                              );
                            } else if (item.videoPostId != null) {
                              context.push(
                                RouteNames.videoFeed,
                                extra: {'biteId': item.videoPostId!},
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),

            // Tab 6: Misc (Interactive items)
            miscMessages.isEmpty
                ? Center(
                    child: Text(
                      t.noInteractiveItems,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: miscMessages.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, idx) {
                      final m = miscMessages[idx];
                      IconData icon = AppIcons.grid.fill;
                      String title = 'Interactive item';
                      String subtitle = '';

                      if (m.pollQuestion != null) {
                        icon = AppIcons.chartBar.fill;
                        title = m.pollQuestion!;
                        subtitle = '${m.pollOptions.length} options';
                      } else if (m.shoppingListItems.isNotEmpty ||
                          m.shoppingListTitle != null) {
                        icon = AppIcons.shopping.fill;
                        title = m.shoppingListTitle ?? 'Shopping List';
                        subtitle = '${m.shoppingListItems.length} items';
                      } else if (m.checklistItems.isNotEmpty ||
                          m.checklistTitle != null) {
                        icon = AppIcons.checkSquare.fill;
                        title = m.checklistTitle ?? 'Checklist';
                        subtitle = '${m.checklistItems.length} tasks';
                      } else if (m.pantryItemName != null) {
                        icon = AppIcons.pantry.fill;
                        title = m.pantryItemName!;
                        subtitle = 'Pantry item';
                      } else if (m.cookingSessionId != null) {
                        icon = AppIcons.cook.fill;
                        title = m.cookingRecipeTitle ?? 'Cooking Session';
                        subtitle = 'Live session';
                      }

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                          child: Container(
                            width: 40,
                            height: 40,
                            color: isDark
                                ? AppColors.surfaceAltDark
                                : AppColors.surfaceAlt,
                            child: Icon(
                              icon,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                        title: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.subheadlineEmphasized,
                        ),
                        subtitle: Text(
                          subtitle,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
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
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show<void>(
      context: context,
      showDragHandle: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: AppIcon(
              AppIcons.chat,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(t.goToMessage),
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
                  ? AppColors.textOnPrimary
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
