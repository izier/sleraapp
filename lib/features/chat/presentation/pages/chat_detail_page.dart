import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';
import '../widgets/media_gallery_viewer.dart';
import '../widgets/voice_note_bubble.dart';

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
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showMuteDialog(BuildContext context, ChatRoom room) {
    final currentUser = ref.read(authStateProvider).value;
    final isMuted = room.mutedByUsers.contains(currentUser?.id);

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

    AppBottomSheet.show<void>(
      context: context,
      title: 'Mute Notifications',
      scrollable: false,
      child: Builder(
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                CupertinoIcons.time,
                color: Theme.of(sheetContext).colorScheme.primary,
              ),
              title: const Text('For 1 hour'),
              onTap: () {
                Navigator.pop(sheetContext);
                _setMuted(true);
              },
            ),
            ListTile(
              leading: Icon(
                CupertinoIcons.time,
                color: Theme.of(sheetContext).colorScheme.primary,
              ),
              title: const Text('For 8 hours'),
              onTap: () {
                Navigator.pop(sheetContext);
                _setMuted(true);
              },
            ),
            ListTile(
              leading: Icon(
                CupertinoIcons.calendar,
                color: Theme.of(sheetContext).colorScheme.primary,
              ),
              title: const Text('For 1 week'),
              onTap: () {
                Navigator.pop(sheetContext);
                _setMuted(true);
              },
            ),
            ListTile(
              leading: Icon(
                CupertinoIcons.bell_slash_fill,
                color: Theme.of(sheetContext).colorScheme.primary,
              ),
              title: const Text('Always'),
              onTap: () {
                Navigator.pop(sheetContext);
                _setMuted(true);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _setMuted(bool isMuted) {
    ref.read(chatControllerProvider).toggleMuteChat(
          roomId: widget.roomId,
          isMuted: isMuted,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isMuted ? 'Notifications muted' : 'Notifications unmuted'),
      ),
    );
  }

  void _confirmClearHistory(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(CupertinoIcons.trash, color: Colors.orangeAccent, size: 22),
            const SizedBox(width: 8),
            Text(t.chatClearHistory),
          ],
        ),
        content: Text(t.chatClearHistoryConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              final messenger = ScaffoldMessenger.of(context);
              await ref
                  .read(chatControllerProvider)
                  .clearChatHistory(roomId: widget.roomId);
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(content: Text(t.chatClearHistory)),
                );
              }
            },
            child: Text(t.chatClearHistory),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteChat(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(CupertinoIcons.delete_solid, color: Colors.redAccent, size: 22),
            const SizedBox(width: 8),
            Text(t.chatDeleteChat),
          ],
        ),
        content: Text(t.chatDeleteChatConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              final router = GoRouter.of(context);
              await ref
                  .read(chatControllerProvider)
                  .deleteChatForUser(roomId: widget.roomId);
              if (mounted) {
                router.pop(); // Pop detail page
                router.pop(); // Pop room page back to chat list
              }
            },
            child: Text(t.delete),
          ),
        ],
      ),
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
    final isMuted = currentRoom.mutedByUsers.contains(currentUser?.id);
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
    final starredMessages = messages
        .where((m) => currentUser != null && m.starredByUserIds.contains(currentUser.id))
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
            onSelected: (val) {
              if (val == 'clear') _confirmClearHistory(context);
              if (val == 'delete') _confirmDeleteChat(context);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.trash, size: 18),
                    const SizedBox(width: 8),
                    Text(t.chatClearHistory),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.delete_solid, size: 18, color: Colors.redAccent),
                    const SizedBox(width: 8),
                    Text(t.delete, style: const TextStyle(color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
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
                    if (widget.otherParticipantId != null) {
                      context.push(
                        RouteNames.userProfilePath(widget.otherParticipantId!),
                      );
                    }
                  },
                  child: Hero(
                    tag: 'chat_detail_avatar_${widget.roomId}',
                    child: isGroup
                        ? CircleAvatar(
                            radius: 46,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Icon(
                              CupertinoIcons.group_solid,
                              size: 44,
                              color: theme.colorScheme.primary,
                            ),
                          )
                        : UserAvatar(
                            radius: 46,
                            url: otherProfile?.avatarUrl,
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
                const Divider(),
              ],
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverAppBarDelegate(
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: theme.colorScheme.primary,
                labelColor: theme.colorScheme.primary,
                unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                tabs: [
                  Tab(text: t.chatTabMedia(mediaItems.length)),
                  Tab(text: t.chatTabRecipes(recipeMessages.length)),
                  Tab(text: t.chatTabAudio(voiceMessages.length)),
                  Tab(text: t.chatTabLinks(linkMessages.length)),
                  Tab(text: t.chatTabStarred(starredMessages.length)),
                ],
              ),
              backgroundColor: theme.scaffoldBackgroundColor,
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
                            imageUrls: mediaItems
                                .map((m) => m.url)
                                .toList(),
                            initialIndex: index,
                          );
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
                          trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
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
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Icon(
                              CupertinoIcons.link,
                              color: theme.colorScheme.primary,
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
                          trailing: const Icon(CupertinoIcons.arrow_up_right, size: 16),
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

            // Tab 5: Starred Messages
            starredMessages.isEmpty
                ? Center(child: Text(t.chatNoStarredMessages))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: starredMessages.length,
                    itemBuilder: (context, index) {
                      final item = starredMessages[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFFFF8E1),
                            child: Icon(
                              CupertinoIcons.star_fill,
                              color: Colors.amber,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            item.text.isNotEmpty
                                ? item.text
                                : (item.type == 'image'
                                    ? t.chatPhotoMessage
                                    : (item.type == 'voice'
                                        ? t.chatTabAudio(1)
                                        : (item.type == 'poll'
                                            ? '${t.chatPoll}: ${item.pollQuestion}'
                                            : (item.recipeTitle ?? t.recipe)))),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            DateFormat('MMM d, yyyy · HH:mm').format(item.timestamp),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: const Icon(CupertinoIcons.star_slash, size: 18),
                            tooltip: t.chatUnstar,
                            onPressed: () {
                              ref.read(chatControllerProvider).toggleStarMessage(
                                    roomId: widget.roomId,
                                    messageId: item.id,
                                    isStarred: false,
                                  );
                            },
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

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar, {required this.backgroundColor});

  final TabBar _tabBar;
  final Color backgroundColor;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: backgroundColor,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
