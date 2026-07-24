import 'dart:async';

import 'package:slera/app/router/route_names.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../widgets/group_info_sheet.dart';

final chatSelectedMessageIdsProvider = StateProvider.autoDispose<Set<String>>(
  (ref) => {},
);

double chatBubbleMaxWidthForWidth(double width) {
  final normalized = width.isFinite && width > 0 ? width : 0.0;
  if (normalized >= SleraBreakpoints.expandedMax) return 680;
  if (normalized >= SleraBreakpoints.mediumMax) return 560;
  return normalized * 0.78;
}

class ChatRoomPage extends ConsumerStatefulWidget {
  const ChatRoomPage({
    super.key,
    required this.roomId,
    required this.otherParticipantName,
    this.otherParticipantId,
    this.targetMessageId,
  });
  final String roomId;
  final String otherParticipantName;
  final String? otherParticipantId;
  final String? targetMessageId;

  @override
  ConsumerState<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends ConsumerState<ChatRoomPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final Map<String, GlobalKey> _messageKeys = {};
  bool _targetMessageRevealed = false;
  bool _isUploadingAttachment = false;
  ChatMessage? _replyingTo;
  String? _highlightedMessageId;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _markRead();
    _messageController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final hasText = _messageController.text.trim().isNotEmpty;
    if (hasText) {
      ref.read(chatControllerProvider).setTypingStatus(roomId: widget.roomId, isTyping: true);
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          ref.read(chatControllerProvider).setTypingStatus(roomId: widget.roomId, isTyping: false);
        }
      });
    } else {
      ref.read(chatControllerProvider).setTypingStatus(roomId: widget.roomId, isTyping: false);
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _messageController.removeListener(_onTextChanged);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _markRead() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatControllerProvider).markAsRead(widget.roomId);
    });
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    ref.read(chatControllerProvider).setTypingStatus(roomId: widget.roomId, isTyping: false);

    ref
        .read(chatControllerProvider)
        .sendMessage(
          roomId: widget.roomId,
          text: text,
          replyToId: _replyingTo?.id,
          replyToText: _replyingTo?.text,
          replyToSenderName: _replyingTo == null
              ? null
              : (_replyingTo!.senderId == ref.read(authStateProvider).value?.id
                    ? AppLocalizations.of(context)!.you
                    : widget.otherParticipantName),
        );
    _messageController.clear();
    if (_replyingTo != null) {
      setState(() => _replyingTo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authStateProvider).value;
    final t = AppLocalizations.of(context)!;
    final messagesAsync = ref.watch(chatMessagesProvider(widget.roomId));

    final rooms = ref.watch(chatRoomsProvider).value ?? [];
    final currentRoom = rooms.firstWhere(
      (r) => r.id == widget.roomId,
      orElse: () => ChatRoom(
        id: widget.roomId,
        participantIds: const [],
        participantNames: const {},
      ),
    );

    final selectedIds = ref.watch(chatSelectedMessageIdsProvider);
    final isSelectionMode = selectedIds.isNotEmpty;

    final otherProfileAsync = widget.otherParticipantId != null
        ? ref.watch(userProfileProvider(widget.otherParticipantId!))
        : const AsyncValue.data(null);
    final otherProfile = otherProfileAsync.value;
    final resolvedParticipantName = currentRoom.isGroup
        ? (currentRoom.groupName ?? 'Group Chat')
        : (widget.otherParticipantName.isNotEmpty
            ? widget.otherParticipantName
            : (otherProfile?.displayName.isNotEmpty == true
                ? otherProfile!.displayName
                : otherProfile?.username ?? t.chat));

    final isOtherTyping = currentRoom.typingUserIds.any((id) => id != currentUser?.id);

    return Scaffold(
      appBar: AppBar(
        leading: isSelectionMode
            ? IconButton(
                icon: const Icon(CupertinoIcons.xmark),
                onPressed: () =>
                    ref.read(chatSelectedMessageIdsProvider.notifier).state =
                        {},
              )
            : IconButton(
                icon: const Icon(CupertinoIcons.back),
                onPressed: () => context.pop(),
              ),
        title: isSelectionMode
            ? Text(
                t.chatSelected(selectedIds.length),
                style: AppTypography.headline,
              )
            : InkWell(
                onTap: () {
                  if (currentRoom.isGroup) {
                    GroupInfoSheet.show(context, currentRoom);
                  } else if (widget.otherParticipantId != null) {
                    context.push(
                      RouteNames.userProfilePath(widget.otherParticipantId!),
                    );
                  }
                },
                child: Row(
                  children: [
                    if (currentRoom.isGroup)
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        child: Icon(
                          CupertinoIcons.group_solid,
                          size: 16,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      )
                    else
                      UserAvatar(
                        url: otherProfileAsync.value?.avatarUrl,
                        radius: 16,
                      ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            resolvedParticipantName,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.subheadline.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (isOtherTyping)
                            Text(
                              'typing...',
                              style: AppTypography.caption2.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else if (currentRoom.isGroup)
                            Text(
                              '${currentRoom.participantIds.length} members',
                              style: AppTypography.caption2.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        actions: [
          if (isSelectionMode)
            IconButton(
              icon: const Icon(CupertinoIcons.delete),
              onPressed: () => _deleteSelected(ref),
            ),
        ],
      ),
      body: Center(
        child: AdaptiveContentWidth(
          child: Column(
            children: [
              if (currentRoom.pinnedMessageText != null &&
                  currentRoom.pinnedMessageText!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 8,
                  ),
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.pin_fill,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pinned Message',
                              style: AppTypography.caption2.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            Text(
                              currentRoom.pinnedMessageText!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption1,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(CupertinoIcons.xmark, size: 16),
                        onPressed: () => ref
                            .read(chatControllerProvider)
                            .unpinMessage(roomId: widget.roomId),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: messagesAsync.when(
                  data: (messages) {
                    if (messages.isEmpty) {
                      return Center(child: Text(t.chatStartConversation));
                    }

                    _scheduleTargetReveal(messages);
                    final grouped = _groupMessages(messages);

                    return ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      padding: EdgeInsets.symmetric(
                        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                          MediaQuery.sizeOf(context).width,
                        ),
                        vertical: AppSpacing.md,
                      ),
                      itemCount: grouped.length,
                      itemBuilder: (context, index) {
                        final item = grouped[index];
                        if (item is String) {
                          return _DateSection(label: item);
                        }
                        final message = item as ChatMessage;
                        final isMe = message.senderId == currentUser?.id;
                        final showAvatar =
                            !isMe && _shouldShowAvatar(messages, message);
                        return _ChatBubble(
                          key: _keyForMessage(message.id),
                          message: message,
                          isMe: isMe,
                          roomId: widget.roomId,
                          showAvatar: showAvatar,
                          isHighlighted:
                              message.id == widget.targetMessageId ||
                              message.id == _highlightedMessageId,
                          isSelected: selectedIds.contains(message.id),
                          selectionMode: isSelectionMode,
                          avatarUrl: isMe
                              ? currentUser?.avatarUrl
                              : otherProfileAsync.value?.avatarUrl,
                          onReply: () {
                            setState(() => _replyingTo = message);
                          },
                          onReplyTap: (replyId) => _scrollToMessage(replyId),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: AppleLoadingIndicator()),
                  error: (e, _) => Center(child: Text(e.toString())),
                ),
              ),
              if (!isSelectionMode) ...[
                if (_replyingTo != null)
                  ReplyingPreview(
                    replyingTo: _replyingTo!,
                    onCancel: () => setState(() => _replyingTo = null),
                    otherParticipantName: resolvedParticipantName,
                    currentUserId: currentUser?.id,
                  ),
                _MessageInput(
                  controller: _messageController,
                  onSend: _sendMessage,
                  onAttach: _showAttachmentSheet,
                  isUploading: _isUploadingAttachment,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteSelected(WidgetRef ref) async {
    final ids = ref.read(chatSelectedMessageIdsProvider);
    final messagesAsync = ref.read(chatMessagesProvider(widget.roomId));

    final messages = messagesAsync.value ?? [];
    final controller = ref.read(chatControllerProvider);

    for (final id in ids) {
      final messageIndex = messages.indexWhere((m) => m.id == id);
      if (messageIndex == -1) continue;
      final msg = messages[messageIndex];
      await controller.deleteMessage(roomId: widget.roomId, message: msg);
    }

    ref.read(chatSelectedMessageIdsProvider.notifier).state = {};
  }

  GlobalKey _keyForMessage(String messageId) {
    return _messageKeys.putIfAbsent(messageId, GlobalKey.new);
  }

  bool _shouldShowAvatar(List<ChatMessage> messages, ChatMessage message) {
    final index = messages.indexWhere((m) => m.id == message.id);
    if (index <= 0) return true;

    final newerMessage = messages[index - 1];
    final messageDate = DateTime(
      message.timestamp.year,
      message.timestamp.month,
      message.timestamp.day,
    );
    final newerDate = DateTime(
      newerMessage.timestamp.year,
      newerMessage.timestamp.month,
      newerMessage.timestamp.day,
    );
    return newerMessage.senderId != message.senderId ||
        newerDate != messageDate;
  }

  void _scheduleTargetReveal(List<ChatMessage> messages) {
    final targetMessageId = widget.targetMessageId;
    if (_targetMessageRevealed || targetMessageId == null) return;
    if (!messages.any((message) => message.id == targetMessageId)) return;

    _targetMessageRevealed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _messageKeys[targetMessageId]?.currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.45,
      );
    });
  }

  void _scrollToMessage(String replyToId) {
    final key = _messageKeys[replyToId];
    if (key != null && key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: 0.5,
      );
      setState(() {
        _highlightedMessageId = replyToId;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _highlightedMessageId == replyToId) {
          setState(() {
            _highlightedMessageId = null;
          });
        }
      });
    } else {
      final t = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.chatMessageNotFound),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  List<dynamic> _groupMessages(List<ChatMessage> messages) {
    final List<dynamic> grouped = [];
    if (messages.isEmpty) return grouped;

    for (int i = 0; i < messages.length; i++) {
      final message = messages[i];
      grouped.add(message);

      final currentMsgDate = DateTime(
        message.timestamp.year,
        message.timestamp.month,
        message.timestamp.day,
      );

      if (i == messages.length - 1) {
        grouped.add(_formatDateLabel(currentMsgDate));
      } else {
        final nextMsg = messages[i + 1];
        final nextMsgDate = DateTime(
          nextMsg.timestamp.year,
          nextMsg.timestamp.month,
          nextMsg.timestamp.day,
        );

        if (currentMsgDate != nextMsgDate) {
          grouped.add(_formatDateLabel(currentMsgDate));
        }
      }
    }
    return grouped;
  }

  String _formatDateLabel(DateTime date) {
    final t = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (date == today) return t.today;
    if (date == yesterday) return t.yesterday;
    return DateFormat.yMMMMd().format(date);
  }

  void _showAttachmentSheet() {
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show<void>(
      context: context,
      title: t.chatAttach,
      scrollable: false,
      child: Builder(
        builder: (menuContext) => Column(
          children: [
            _ChatSheetAction(
              icon: CupertinoIcons.photo,
              title: t.chatAttachPhoto,
              onTap: () {
                Navigator.pop(menuContext);
                _pickAndSendImage(ImageSource.gallery);
              },
            ),
            _ChatSheetAction(
              icon: CupertinoIcons.camera,
              title: t.addPhoto,
              onTap: () {
                Navigator.pop(menuContext);
                _pickAndSendImage(ImageSource.camera);
              },
            ),
            _ChatSheetAction(
              icon: CupertinoIcons.book,
              title: t.chatAttachRecipe,
              onTap: () {
                Navigator.pop(menuContext);
                _showRecipePicker();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showRecipePicker() {
    AppBottomSheet.show<void>(
      context: context,
      title: AppLocalizations.of(context)!.chatChooseRecipeToSend,
      useNavbarPadding: true,
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Consumer(
          builder: (context, ref, child) {
            final user = ref.watch(authStateProvider).value;
            if (user == null) return const SizedBox.shrink();

            final recipesAsync = ref.watch(userRecipesProvider(user.id));

            return recipesAsync.when(
              data: (recipes) => ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: recipes.length,
                itemBuilder: (context, index) {
                  final recipe = recipes[index];
                  return ListTile(
                    leading: RecipeImage(
                      url: recipe.mainImageUrl,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                      width: 40,
                      height: 40,
                    ),
                    title: Text(recipe.title, style: AppTypography.labelMedium),
                    onTap: () {
                      Navigator.pop(context);
                      ref
                          .read(chatControllerProvider)
                          .sendRecipe(roomId: widget.roomId, recipe: recipe);
                    },
                  );
                },
              ),
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickAndSendImage(ImageSource source) async {
    final t = AppLocalizations.of(context)!;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null) return;

    setState(() => _isUploadingAttachment = true);
    try {
      final url = await ref
          .read(storageServiceProvider)
          .uploadChatImage(
            userId: user.id,
            roomId: widget.roomId,
            filePath: picked.path,
          );
      await ref
          .read(chatControllerProvider)
          .sendMessage(
            roomId: widget.roomId,
            text: t.chatPhotoMessage,
            type: 'image',
            imageUrl: url,
          );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.chatImageSendFailed)));
    } finally {
      if (mounted) setState(() => _isUploadingAttachment = false);
    }
  }
}

class _ChatSheetAction extends StatelessWidget {
  const _ChatSheetAction({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDestructive
        ? theme.colorScheme.error
        : theme.colorScheme.primary;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: color.withValues(alpha: 0.1),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        title,
        style: AppTypography.labelMedium.copyWith(
          color: isDestructive ? color : theme.colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _DateSection extends StatelessWidget {
  const _DateSection({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.5,
            ),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatBubble extends ConsumerStatefulWidget {
  const _ChatBubble({
    required this.message,
    required this.isMe,
    required this.roomId,
    required this.showAvatar,
    required this.isHighlighted,
    this.isSelected = false,
    this.selectionMode = false,
    this.avatarUrl,
    this.onReply,
    this.onReplyTap,
    super.key,
  });
  final ChatMessage message;
  final bool isMe;
  final String roomId;
  final bool showAvatar;
  final bool isHighlighted;
  final bool isSelected;
  final bool selectionMode;
  final String? avatarUrl;
  final VoidCallback? onReply;
  final void Function(String)? onReplyTap;

  @override
  ConsumerState<_ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends ConsumerState<_ChatBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _highlightController;

  @override
  void initState() {
    super.initState();
    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.isHighlighted) {
      _highlightController.forward().then((_) {
        if (mounted) {
          _highlightController.reverse();
        }
      });
    }
  }

  @override
  void didUpdateWidget(_ChatBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHighlighted && !oldWidget.isHighlighted) {
      _highlightController.forward().then((_) {
        if (mounted) {
          _highlightController.reverse();
        }
      });
    }
  }

  @override
  void dispose() {
    _highlightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.message.isSystemMessage || widget.message.type == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              widget.message.text,
              textAlign: TextAlign.center,
              style: AppTypography.caption1.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }

    final isSending = ref
        .watch(sendingMessageIdsProvider)
        .contains(widget.message.id);
    final isDark = theme.brightness == Brightness.dark;
    final isLongMessage =
        widget.message.text.length > 42 || widget.message.text.contains('\n');

    final isRecipe = widget.message.type == 'recipe';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: widget.selectionMode ? () => _toggleSelection(ref) : null,
        child: Row(
          mainAxisAlignment: widget.isMe
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (widget.selectionMode) ...[
              Checkbox(
                value: widget.isSelected,
                onChanged: (v) => _toggleSelection(ref),
              ),
              const SizedBox(width: 4),
            ],
            if (!widget.isMe) ...[
              SizedBox(
                width: 32,
                child: widget.showAvatar
                    ? UserAvatar(
                        url: widget.avatarUrl,
                        radius: 16,
                        onTap: () {
                          context.push(
                            RouteNames.userProfilePath(widget.message.senderId),
                          );
                        },
                      )
                    : null,
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: chatBubbleMaxWidthForWidth(
                    MediaQuery.sizeOf(context).width,
                  ),
                ),
                child: GestureDetector(
                  onLongPress: widget.selectionMode
                      ? null
                      : () => _showMessageActions(context, ref),
                  child: AnimatedBuilder(
                    animation: _highlightController,
                    builder: (context, child) {
                      return Container(
                        padding: isRecipe
                            ? EdgeInsets.zero
                            : const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                        decoration: BoxDecoration(
                          color: widget.isSelected
                              ? theme.colorScheme.primary.withValues(alpha: 0.1)
                              : (isRecipe
                                    ? Colors.transparent
                                    : (widget.isMe
                                          ? (isDark
                                                ? theme
                                                      .colorScheme
                                                      .primaryContainer
                                                      .withValues(alpha: 0.8)
                                                : theme
                                                      .colorScheme
                                                      .primaryContainer)
                                          : (isDark
                                                ? theme
                                                      .colorScheme
                                                      .surfaceContainerHighest
                                                      .withValues(alpha: 0.8)
                                                : theme
                                                      .colorScheme
                                                      .surfaceContainerHighest))),
                          borderRadius: isRecipe
                              ? BorderRadius.circular(AppRadius.md)
                              : BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: widget.isMe
                                      ? const Radius.circular(16)
                                      : const Radius.circular(4),
                                  bottomRight: widget.isMe
                                      ? const Radius.circular(4)
                                      : const Radius.circular(16),
                                ),
                          border: Border.all(
                            color: widget.isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.6 * _highlightController.value,
                                  ),
                            width: widget.isSelected ? 1.5 : (isRecipe ? 0 : 2),
                          ),
                        ),
                        child: child,
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.message.replyToId != null) ...[
                          QuoteBlock(
                            replyToSenderName: widget.message.replyToSenderName,
                            replyToText: widget.message.replyToText,
                            onTap: () {
                              if (widget.onReplyTap != null &&
                                  widget.message.replyToId != null) {
                                widget.onReplyTap!(widget.message.replyToId!);
                              }
                            },
                          ),
                          const SizedBox(height: 4),
                        ],
                        isRecipe
                            ? _MessageBody(message: widget.message)
                            : (isLongMessage || widget.message.replyToId != null
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _MessageBody(message: widget.message),
                                        const SizedBox(height: 3),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: _MessageMeta(
                                            time: _formatTime(
                                              widget.message.timestamp,
                                            ),
                                            isMe: widget.isMe,
                                            isRead: widget.message.isRead,
                                            isSending: isSending,
                                            isEdited: widget.message.isEdited,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Flexible(
                                          child: _MessageBody(
                                            message: widget.message,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        _MessageMeta(
                                          time: _formatTime(
                                            widget.message.timestamp,
                                          ),
                                          isMe: widget.isMe,
                                          isRead: widget.message.isRead,
                                          isSending: isSending,
                                          isEdited: widget.message.isEdited,
                                        ),
                                      ],
                                    )),
                        _buildReactionsBar(context, ref),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.isMe) const SizedBox(width: AppSpacing.xs),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionsBar(BuildContext context, WidgetRef ref) {
    if (widget.message.reactions.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final currentUserId = ref.watch(authStateProvider).value?.id;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: widget.message.reactions.entries.map((entry) {
          final emoji = entry.key;
          final userIds = entry.value;
          if (userIds.isEmpty) return const SizedBox.shrink();
          final hasReacted = currentUserId != null && userIds.contains(currentUserId);

          return GestureDetector(
            onTap: () {
              ref.read(chatControllerProvider).toggleReaction(
                roomId: widget.roomId,
                messageId: widget.message.id,
                emoji: emoji,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: hasReacted
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasReacted
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 2),
                  Text(
                    '${userIds.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: hasReacted
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _toggleSelection(WidgetRef ref) {
    final selected = ref.read(chatSelectedMessageIdsProvider);
    final next = Set<String>.from(selected);
    if (next.contains(widget.message.id)) {
      next.remove(widget.message.id);
    } else {
      next.add(widget.message.id);
    }
    ref.read(chatSelectedMessageIdsProvider.notifier).state = next;
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }

  void _showMessageActions(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final isPinned = widget.message.isPinned;

    AppBottomSheet.show<void>(
      context: context,
      title: t.menu,
      scrollable: false,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Emoji Quick Reaction Bar
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['👍', '❤️', '😂', '😮', '😢', '🔥'].map((emoji) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.pop(menuContext);
                      ref.read(chatControllerProvider).toggleReaction(
                            roomId: widget.roomId,
                            messageId: widget.message.id,
                            emoji: emoji,
                          );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.xs),

            _ChatSheetAction(
              icon: CupertinoIcons.reply,
              title: t.reply,
              onTap: () {
                Navigator.pop(menuContext);
                if (widget.onReply != null) {
                  widget.onReply!();
                }
              },
            ),
            if (widget.isMe && widget.message.type == 'text')
              _ChatSheetAction(
                icon: CupertinoIcons.pencil,
                title: 'Edit Message',
                onTap: () {
                  Navigator.pop(menuContext);
                  _showEditDialog(context, ref);
                },
              ),
            _ChatSheetAction(
              icon: isPinned ? CupertinoIcons.pin_slash : CupertinoIcons.pin,
              title: isPinned ? 'Unpin Message' : 'Pin Message',
              onTap: () {
                Navigator.pop(menuContext);
                if (isPinned) {
                  ref.read(chatControllerProvider).unpinMessage(roomId: widget.roomId);
                } else {
                  ref.read(chatControllerProvider).pinMessage(
                        roomId: widget.roomId,
                        messageId: widget.message.id,
                        text: widget.message.text,
                      );
                }
              },
            ),
            _ChatSheetAction(
              icon: CupertinoIcons.doc_on_doc,
              title: t.chatCopyMessage,
              onTap: () async {
                Navigator.pop(menuContext);
                await Clipboard.setData(
                  ClipboardData(text: widget.message.text),
                );
                messenger.showSnackBar(
                  SnackBar(content: Text(t.chatMessageCopied)),
                );
              },
            ),
            _ChatSheetAction(
              icon: CupertinoIcons.checkmark_circle,
              title: t.chatSelect,
              onTap: () {
                Navigator.pop(menuContext);
                _toggleSelection(ref);
              },
            ),
            if (widget.isMe) ...[
              const Divider(height: AppSpacing.md, indent: 56),
              _ChatSheetAction(
                icon: CupertinoIcons.trash,
                title: t.chatDeleteForEveryone,
                isDestructive: true,
                onTap: () async {
                  Navigator.pop(menuContext);
                  await ref
                      .read(chatControllerProvider)
                      .deleteMessage(
                        roomId: widget.roomId,
                        message: widget.message,
                      );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: widget.message.text);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Message'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Edit your message...'),
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: const Text('Save'),
            onPressed: () {
              final newText = controller.text.trim();
              if (newText.isNotEmpty && newText != widget.message.text) {
                ref.read(chatControllerProvider).editMessage(
                      roomId: widget.roomId,
                      messageId: widget.message.id,
                      newText: newText,
                    );
              }
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

class _MessageMeta extends StatelessWidget {
  const _MessageMeta({
    required this.time,
    required this.isMe,
    required this.isRead,
    required this.isSending,
    this.isEdited = false,
  });

  final String time;
  final bool isMe;
  final bool isRead;
  final bool isSending;
  final bool isEdited;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isEdited) ...[
          Text(
            'edited ',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontStyle: FontStyle.italic,
              color: muted,
            ),
          ),
        ],
        Text(
          time,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10,
            color: muted,
          ),
        ),
        if (isMe) ...[
          const SizedBox(width: 4),
          Icon(
            isSending
                ? CupertinoIcons.clock
                : (isRead
                      ? CupertinoIcons.check_mark_circled_solid
                      : CupertinoIcons.check_mark),
            size: 12,
            color: isRead ? theme.colorScheme.primary : muted,
          ),
        ],
      ],
    );
  }
}

class _MessageBody extends ConsumerWidget {
  const _MessageBody({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final imageUrl = message.imageUrl;

    if (message.type == 'recipe' && message.recipeId != null) {
      final recipeAsync = ref.watch(recipeStreamProvider(message.recipeId!));
      return recipeAsync.when(
        data: (recipe) {
          if (recipe == null) {
            return Text(
              message.recipeTitle ?? message.text,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 15,
              ),
            );
          }
          return _SharedRecipeCard(
            recipe: recipe,
            overrideImageUrl: message.imageUrl,
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: SizedBox(
            width: 220,
            height: 120,
            child: Center(child: AppleLoadingIndicator(size: 16)),
          ),
        ),
        error: (err, _) => Text(
          message.recipeTitle ?? message.text,
          style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15),
        ),
      );
    }

    if (message.type == 'image' && imageUrl != null && imageUrl.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              width: 220,
              fit: BoxFit.cover,
              placeholder: (context, url) => const SizedBox(
                width: 220,
                height: 160,
                child: Center(child: AppleLoadingIndicator(size: 18)),
              ),
              errorWidget: (context, url, error) => SizedBox(
                width: 220,
                height: 160,
                child: Center(
                  child: Icon(
                    CupertinoIcons.photo,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          if (message.text.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              message.text,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 15,
              ),
            ),
          ],
        ],
      );
    }

    return Text(
      message.text,
      style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15),
    );
  }
}

class _SharedRecipeCard extends StatelessWidget {
  const _SharedRecipeCard({required this.recipe, this.overrideImageUrl});

  final Recipe recipe;
  final String? overrideImageUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    final imageUrl =
        overrideImageUrl ??
        recipe.mainImageUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : '');
    final hasImage = imageUrl.isNotEmpty;

    return GestureDetector(
      onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: theme.colorScheme.outlineVariant, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasImage)
                CachedNetworkImage(
                  imageUrl: imageUrl,
                  width: 220,
                  height: 110,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => const SizedBox(
                    width: 220,
                    height: 110,
                    child: Center(child: AppleLoadingIndicator(size: 16)),
                  ),
                  errorWidget: (context, url, error) => Container(
                    width: 220,
                    height: 110,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      CupertinoIcons.photo,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (recipe.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        recipe.description,
                        style: AppTypography.footnote.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          recipe.servings == 1
                              ? t.servingCountOne
                              : t.servingCountOther(recipe.servings),
                          style: AppTypography.footnote.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              t.openRecipe,
                              style: AppTypography.footnote.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              CupertinoIcons.chevron_right,
                              size: 10,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageInput extends StatelessWidget {
  const _MessageInput({
    required this.controller,
    required this.onSend,
    required this.onAttach,
    required this.isUploading,
  });
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.md + MediaQuery.of(context).viewInsets.bottom,
      ),
      color: theme.scaffoldBackgroundColor,
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: SleraBreakpoints.contentMaxWidthForWidth(
              MediaQuery.sizeOf(context).width,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    CupertinoIcons.paperclip,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  onPressed: onAttach,
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: AppTypography.subheadline,
                    decoration: InputDecoration(
                      fillColor: Colors.transparent,
                      hintText: t.chatMessageHint,
                      hintStyle: AppTypography.subheadline.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    maxLines: 5,
                    minLines: 1,
                    textInputAction: TextInputAction.newline,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2, right: 2),
                  child: FloatingActionButton.small(
                    onPressed: isUploading ? null : onSend,
                    elevation: 0,
                    backgroundColor: theme.colorScheme.primary,
                    shape: const CircleBorder(),
                    child: isUploading
                        ? const AppleLoadingIndicator(size: 16)
                        : const Icon(
                            CupertinoIcons.paperplane_fill,
                            size: 18,
                            color: Colors.white,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class QuoteBlock extends StatelessWidget {
  const QuoteBlock({
    required this.replyToSenderName,
    required this.replyToText,
    required this.onTap,
    super.key,
  });

  final String? replyToSenderName;
  final String? replyToText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.xs)),
          border: Border(
            left: BorderSide(color: theme.colorScheme.primary, width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (replyToSenderName != null)
              Text(
                replyToSenderName!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (replyToText != null) ...[
              const SizedBox(height: 2),
              Text(
                replyToText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ReplyingPreview extends StatelessWidget {
  const ReplyingPreview({
    required this.replyingTo,
    required this.onCancel,
    required this.otherParticipantName,
    required this.currentUserId,
    super.key,
  });

  final ChatMessage replyingTo;
  final VoidCallback onCancel;
  final String otherParticipantName;
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final isMe = replyingTo.senderId == currentUserId;
    final senderName = isMe ? t.you : otherParticipantName;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.8),
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant, width: 0.5),
          left: BorderSide(color: theme.colorScheme.primary, width: 4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.reply,
            size: 16,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.replyingTo(senderName),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  replyingTo.text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.xmark, size: 18),
            onPressed: onCancel,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
