import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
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

final RegExp _chatUrlRegex = RegExp(r'https?://[^\s]+');
final Map<String, DateFormat> _chatDetailDateTimeFormatCache = {};
final Map<String, DateFormat> _chatDetailDateFormatCache = {};

DateFormat _chatDetailDateTimeFormat() {
  final locale = Intl.defaultLocale ?? '';
  return _chatDetailDateTimeFormatCache.putIfAbsent(
    locale,
    () => DateFormat('MMM d, yyyy · HH:mm'),
  );
}

DateFormat _chatDetailDateFormat() {
  final locale = Intl.defaultLocale ?? '';
  return _chatDetailDateFormatCache.putIfAbsent(
    locale,
    () => DateFormat('MMM d, yyyy'),
  );
}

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

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final currentUserId = ref.watch(currentUserIdProvider);

    final roomStreamAsync = ref.watch(
      singleChatRoomStreamProvider(widget.roomId),
    );
    final fallbackRoom = roomStreamAsync.value != null
        ? null
        : ref.watch(
            chatRoomsProvider.select((roomsAsync) {
              final list = roomsAsync.value;
              if (list == null) return null;
              for (final room in list) {
                if (room.id == widget.roomId) return room;
              }
              return null;
            }),
          );
    final currentRoom =
        roomStreamAsync.value ??
        fallbackRoom ??
        ChatRoom(
          id: widget.roomId,
          participantIds: const [],
          participantNames: const {},
        );

    final otherProfileAsync = widget.otherParticipantId != null
        ? ref.watch(userProfileProvider(widget.otherParticipantId!))
        : const AsyncValue.data(null);
    final otherProfile = otherProfileAsync.value;

    final isPinned = currentRoom.pinnedByUsers.contains(currentUserId);
    final isMuted = currentRoom.isMutedFor(currentUserId ?? '');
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

    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenClass = SleraBreakpoints.classifyWidth(screenWidth);
    final bottomSafePadding = MediaQuery.paddingOf(context).bottom;
    final tabBarHorizontalPadding = math.max(
      AppSpacing.screenPadding,
      (screenWidth - 760) / 2,
    );
    final mediaGridColumns = switch (screenClass) {
      SleraScreenClass.mini => 2,
      SleraScreenClass.compact => 3,
      SleraScreenClass.medium => 4,
      SleraScreenClass.expanded || SleraScreenClass.large => 5,
    };

    return Scaffold(
      body: SleraFloatingAppBarShell(
        appBar: SleraFloatingPillBar(
          leading: const SleraBackButton(),
          title: t.chatDetails,
          actions: [
            SleraIconButton.tonal(
              appIcon: isPinned ? AppIcons.pinSlash : AppIcons.pin,
              selected: true,
              iconColor: isPinned ? ext.primaryText : null,
              tooltip: isPinned ? t.chatUnpin : t.chatPin,
              onPressed: () {
                ref
                    .read(chatControllerProvider)
                    .togglePinChat(roomId: widget.roomId, isPinned: !isPinned);
              },
            ),
            SleraIconButton.tonal(
              appIcon: AppIcons.more,
              tooltip: t.chatOptions,
              onPressed: () {
                final blockedUsers =
                    ref.read(blockedUsersProvider).value ?? {};
                final isBlockedByMe =
                    widget.otherParticipantId != null &&
                    blockedUsers.contains(widget.otherParticipantId);
                AppBottomSheet.showActionMenu(
                  context: context,
                  items: [
                    SleraActionSheetItem(
                      title: isMuted
                          ? t.chatUnmuteNotifications
                          : t.chatMuteNotifications,
                      appIcon: isMuted ? AppIcons.bell : AppIcons.bellSlash,
                      onTap: () => _showMuteDialog(context, currentRoom),
                    ),
                    SleraActionSheetItem(
                      title: currentRoom.isSharingRestricted
                          ? t.enableSharing
                          : t.disableSharing,
                      appIcon: currentRoom.isSharingRestricted
                          ? AppIcons.share
                          : AppIcons.block,
                      onTap: () async {
                        final newRestricted =
                            !currentRoom.isSharingRestricted;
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
                      },
                    ),
                    SleraActionSheetItem(
                      title: t.chatClearHistory,
                      appIcon: AppIcons.undo,
                      iconColor: ext.warningText,
                      showDividerBefore: true,
                      onTap: () => _confirmClearHistory(context),
                    ),
                    if (widget.otherParticipantId != null)
                      SleraActionSheetItem(
                        title: isBlockedByMe ? t.unblockUser : t.blockUser,
                        appIcon: AppIcons.block,
                        destructive: !isBlockedByMe,
                        onTap: () async {
                          if (isBlockedByMe) {
                            await ref
                                .read(socialActionsProvider.notifier)
                                .unblockUser(widget.otherParticipantId!);
                            if (context.mounted) {
                              SleraToast.success(context, t.userUnblocked);
                            }
                          } else {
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
                        },
                      ),
                    SleraActionSheetItem(
                      title: t.chatDeleteChat,
                      appIcon: AppIcons.delete,
                      destructive: true,
                      onTap: () => _confirmDeleteChat(context),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        builder: (context, topClearanceSliver) => NestedScrollView(
          floatHeaderSlivers: false,
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            topClearanceSliver,
          SliverToBoxAdapter(
            child: AdaptiveContentWidth(
              maxWidth: 760,
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.md),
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
                  const SizedBox(height: AppSpacing.base),

                  // Name & Subtitle
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Text(
                      isGroup
                          ? (currentRoom.groupName ?? t.chatGroupChat)
                          : (otherProfile?.displayName.isNotEmpty == true
                                ? otherProfile!.displayName
                                : widget.otherParticipantName),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title2Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                  if (!isGroup && otherProfile?.username != null) ...[
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ),
                      child: Text(
                        '@${otherProfile!.username}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadline.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),

                  // Quick Action Bar (Mute, Search, Profile)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: Wrap(
                      alignment: WrapAlignment.spaceEvenly,
                      spacing: AppSpacing.xl,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _buildQuickAction(
                          context,
                          icon: isMuted ? AppIcons.bellSlash : AppIcons.bell,
                          label: isMuted ? t.chatMuted : t.chatMute,
                          isActive: isMuted,
                          onTap: () => _showMuteDialog(context, currentRoom),
                        ),
                        if (!isGroup && widget.otherParticipantId != null)
                          _buildQuickAction(
                            context,
                            icon: AppIcons.personCircle,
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
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: SliverSleraTabBarDelegate(
              tabController: _tabController,
              isScrollable: false,
              collapseInactive: true,
              padding: EdgeInsets.symmetric(
                horizontal: tabBarHorizontalPadding,
              ),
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
            AdaptiveContentWidth(
              maxWidth: 760,
              child: mediaItems.isEmpty
                  ? AppEmptyState.empty(
                      iconPair: AppIcons.gallery,
                      title: t.chatNoSharedMedia,
                      compact: true,
                    )
                  : GridView.builder(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.xs,
                        AppSpacing.xs,
                        AppSpacing.xs,
                        AppSpacing.xs + bottomSafePadding,
                      ),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: mediaGridColumns,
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
                                      (m.message.senderId == currentUserId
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
                          child: RepaintBoundary(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CachedNetworkImage(
                                  imageUrl: displayUrl,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 320,
                                  memCacheHeight: 320,
                                  placeholder: (context, url) => Container(
                                    color: ext.surfaceAltColor,
                                    child: const Center(
                                      child: AppleLoadingIndicator.small(),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: ext.surfaceAltColor,
                                    child: AppIcon(
                                      item.isVideo
                                          ? AppIcons.video
                                          : AppIcons.gallery,
                                      selected: item.isVideo,
                                      color: ext.textTertiary,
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
                                        size: AppIconSize.inline,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Tab 2: Documents
            AdaptiveContentWidth(
              maxWidth: 760,
              child: docMessages.isEmpty
                  ? AppEmptyState.empty(
                      iconPair: AppIcons.docText,
                      title: t.noSharedDocuments,
                      compact: true,
                    )
                  : ListView.separated(
                      padding: EdgeInsets.only(bottom: bottomSafePadding),
                      itemCount: docMessages.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: ext.dividerColor),
                      itemBuilder: (context, idx) {
                        final m = docMessages[idx];
                        return SleraListTile(
                          leadingIcon: AppIcons.docText,
                          leadingTone: ext.primaryText,
                          title: m.text,
                          subtitle: _chatDetailDateTimeFormat().format(
                            m.timestamp,
                          ),
                        );
                      },
                    ),
            ),

            // Tab 3: Links
            AdaptiveContentWidth(
              maxWidth: 760,
              child: linkMessages.isEmpty
                  ? AppEmptyState.empty(
                      iconPair: AppIcons.link,
                      title: t.chatNoSharedLinks,
                      compact: true,
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.sm,
                        AppSpacing.sm,
                        AppSpacing.sm + bottomSafePadding,
                      ),
                      itemCount: linkMessages.length,
                      itemBuilder: (context, index) {
                        final item = linkMessages[index];
                        final urlMatch = _chatUrlRegex.firstMatch(item.text);
                        final url = urlMatch?.group(0);

                        return SleraCard.outlined(
                          margin: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: ext.surfaceAltColor,
                              child: AppIcon(
                                AppIcons.link,
                                color: ext.textSecondary,
                                size: AppIconSize.inline,
                              ),
                            ),
                            title: Text(
                              item.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.subheadlineEmphasized.copyWith(
                                color: ext.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              _chatDetailDateTimeFormat().format(item.timestamp),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption1.copyWith(
                                color: ext.textSecondary,
                              ),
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
                                AppIcon(
                                  AppIcons.externalLink,
                                  size: AppIconSize.inline,
                                  color: ext.textTertiary,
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
            ),

            // Tab 4: Audio
            AdaptiveContentWidth(
              maxWidth: 760,
              child: voiceMessages.isEmpty
                  ? AppEmptyState.empty(
                      iconPair: AppIcons.mic,
                      title: t.chatNoSharedAudio,
                      compact: true,
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.base,
                        AppSpacing.md,
                        AppSpacing.base + bottomSafePadding,
                      ),
                      itemCount: voiceMessages.length,
                      itemBuilder: (context, index) {
                        final item = voiceMessages[index];
                        return SleraCard.outlined(
                          margin: const EdgeInsets.only(bottom: AppSpacing.base),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _chatDetailDateTimeFormat().format(
                                        item.timestamp,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption2.copyWith(
                                        color: ext.textSecondary,
                                      ),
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
                                isCurrentUser: item.senderId == currentUserId,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),

            // Tab 5: Recipes & Bites
            AdaptiveContentWidth(
              maxWidth: 760,
              child: recipeMessages.isEmpty
                  ? AppEmptyState.empty(
                      iconPair: AppIcons.recipes,
                      title: t.chatNoSharedRecipes,
                      compact: true,
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.sm,
                        AppSpacing.sm,
                        AppSpacing.sm + bottomSafePadding,
                      ),
                      itemCount: recipeMessages.length,
                      itemBuilder: (context, index) {
                        final item = recipeMessages[index];
                        final isRecipe =
                            item.recipeId != null && item.recipeId!.isNotEmpty;
                        return SleraCard.outlined(
                          margin: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            leading: item.imageUrl != null
                                ? RecipeImage(
                                    url: item.imageUrl,
                                    width: 50,
                                    height: 50,
                                    borderRadius: AppRadius.xsRadius,
                                  )
                                : Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: ext.surfaceAltColor,
                                      borderRadius: AppRadius.xsRadius,
                                    ),
                                    child: AppIcon(
                                      isRecipe
                                          ? AppIcons.recipes
                                          : AppIcons.video,
                                      color: ext.primaryText,
                                    ),
                                  ),
                            title: Text(
                              item.recipeTitle ??
                                  item.videoPostTitle ??
                                  item.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.subheadlineEmphasized.copyWith(
                                color: ext.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              _chatDetailDateFormat().format(item.timestamp),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption1.copyWith(
                                color: ext.textSecondary,
                              ),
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
                                AppIcon(
                                  AppIcons.forward,
                                  size: AppIconSize.inline,
                                  color: ext.textTertiary,
                                ),
                              ],
                            ),
                            onTap: () {
                              if (isRecipe && item.recipeId != null) {
                                context.push(
                                  RouteNames.recipeDetailPath(item.recipeId!),
                                );
                              } else if (item.videoPostId != null) {
                                SleraToast.info(context, t.featureComingSoon);
                              }
                            },
                          ),
                        );
                      },
                    ),
            ),

            // Tab 6: Misc (Interactive items)
            AdaptiveContentWidth(
              maxWidth: 760,
              child: miscMessages.isEmpty
                  ? AppEmptyState.empty(
                      iconPair: AppIcons.grid,
                      title: t.noInteractiveItems,
                      compact: true,
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm + bottomSafePadding,
                      ),
                      itemCount: miscMessages.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, idx) {
                        final m = miscMessages[idx];
                        AppIconPair icon = AppIcons.grid;
                        String title = 'Interactive item';
                        String subtitle = '';

                        if (m.pollQuestion != null) {
                          icon = AppIcons.chartBar;
                          title = m.pollQuestion!;
                          subtitle = '${m.pollOptions.length} options';
                        } else if (m.shoppingListItems.isNotEmpty ||
                            m.shoppingListTitle != null) {
                          icon = AppIcons.shopping;
                          title = m.shoppingListTitle ?? 'Shopping List';
                          subtitle = '${m.shoppingListItems.length} items';
                        } else if (m.checklistItems.isNotEmpty ||
                            m.checklistTitle != null) {
                          icon = AppIcons.checkSquare;
                          title = m.checklistTitle ?? 'Checklist';
                          subtitle = '${m.checklistItems.length} tasks';
                        } else if (m.pantryItemName != null) {
                          icon = AppIcons.pantry;
                          title = m.pantryItemName!;
                          subtitle = 'Pantry item';
                        } else if (m.cookingSessionId != null) {
                          icon = AppIcons.cook;
                          title = m.cookingRecipeTitle ?? 'Cooking Session';
                          subtitle = 'Live session';
                        }

                        return SleraListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: ext.surfaceAltColor,
                              borderRadius: AppRadius.xsRadius,
                            ),
                            child: AppIcon(
                              icon,
                              selected: true,
                              color: ext.primaryText,
                              size: AppIconSize.control,
                            ),
                          ),
                          title: title,
                          subtitle: subtitle,
                        );
                      },
                    ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  void _showGoToMessageDialog(BuildContext context, String messageId) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    AppBottomSheet.show<void>(
      context: context,
      showDragHandle: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SleraListTile(
            leadingIcon: AppIcons.chat,
            leadingTone: ext.primaryText,
            title: t.goToMessage,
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
    required AppIconPair icon,
    required String label,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    final ext = AppThemeExtension.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : ext.surfaceAltColor,
              shape: BoxShape.circle,
            ),
            child: AppIcon(
              icon,
              selected: true,
              color: isActive ? AppColors.textOnPrimary : ext.textSecondary,
              size: 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption1Emphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
