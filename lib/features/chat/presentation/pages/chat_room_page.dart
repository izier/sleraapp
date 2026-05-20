import 'package:bumbu/app/router/route_names.dart';
import 'package:bumbu/app/theme/tokens/app_typography.dart';
import 'package:bumbu/features/profile/presentation/providers/social_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../../domain/entities/chat_message.dart';

final chatSelectedMessageIdsProvider =
    StateProvider.autoDispose<Set<String>>((ref) => {});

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

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _markRead();
  }

  void _markRead() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatControllerProvider).markAsRead(widget.roomId);
    });
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    ref
        .read(chatControllerProvider)
        .sendMessage(roomId: widget.roomId, text: text);
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authStateProvider).value;
    final t = AppLocalizations.of(context)!;
    final messagesAsync = ref.watch(chatMessagesProvider(widget.roomId));

    final selectedIds = ref.watch(chatSelectedMessageIdsProvider);
    final isSelectionMode = selectedIds.isNotEmpty;

    final otherProfileAsync = widget.otherParticipantId != null
        ? ref.watch(userProfileProvider(widget.otherParticipantId!))
        : const AsyncValue.data(null);

    return Scaffold(
      appBar: AppBar(
        leading: isSelectionMode
            ? IconButton(
                icon: const Icon(CupertinoIcons.xmark),
                onPressed: () => ref
                    .read(chatSelectedMessageIdsProvider.notifier)
                    .state = {},
              )
            : IconButton(
                icon: const Icon(CupertinoIcons.back),
                onPressed: () => context.pop(),
              ),
        title: isSelectionMode
            ? Text(t.chatSelected(selectedIds.length),
                style: AppTypography.headline,)
            : InkWell(
                onTap: () {
                  if (widget.otherParticipantId != null) {
                    context.push(
                      RouteNames.userProfilePath(widget.otherParticipantId!),
                    );
                  }
                },
                child: Row(
                  children: [
                    UserAvatar(
                        url: otherProfileAsync.value?.avatarUrl, radius: 16,),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        widget.otherParticipantName,
                        overflow: TextOverflow.ellipsis,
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
      body: Column(
        children: [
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
                  padding: const EdgeInsets.all(AppSpacing.md),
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
                      isHighlighted: message.id == widget.targetMessageId,
                      isSelected: selectedIds.contains(message.id),
                      selectionMode: isSelectionMode,
                      avatarUrl: isMe
                          ? currentUser?.avatarUrl
                          : otherProfileAsync.value?.avatarUrl,
                    );
                  },
                );
              },
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
            ),
          ),
          if (!isSelectionMode)
            _MessageInput(
              controller: _messageController,
              onSend: _sendMessage,
              onAttach: _showAttachmentSheet,
              isUploading: _isUploadingAttachment,
            ),
        ],
      ),
    );
  }

  Future<void> _deleteSelected(WidgetRef ref) async {
    final ids = ref.read(chatSelectedMessageIdsProvider);
    final messagesAsync = ref.read(chatMessagesProvider(widget.roomId));

    final messages = messagesAsync.value ?? [];
    final controller = ref.read(chatControllerProvider);

    for (final id in ids) {
      final msg = messages.firstWhere((m) => m.id == id);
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
      child: Column(
        children: [
          _ChatSheetAction(
            icon: CupertinoIcons.photo,
            title: t.chatAttachPhoto,
            onTap: () {
              Navigator.pop(context);
              _pickAndSendImage(ImageSource.gallery);
            },
          ),
          _ChatSheetAction(
            icon: CupertinoIcons.camera,
            title: t.addPhoto,
            onTap: () {
              Navigator.pop(context);
              _pickAndSendImage(ImageSource.camera);
            },
          ),
        ],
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
      final url = await ref.read(storageServiceProvider).uploadChatImage(
            userId: user.id,
            roomId: widget.roomId,
            filePath: picked.path,
          );
      await ref.read(chatControllerProvider).sendMessage(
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
    final color =
        isDestructive ? theme.colorScheme.error : theme.colorScheme.primary;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),),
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
    final isSending =
        ref.watch(sendingMessageIdsProvider).contains(widget.message.id);
    final isDark = theme.brightness == Brightness.dark;
    final isLongMessage =
        widget.message.text.length > 42 || widget.message.text.contains('\n');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: widget.selectionMode ? () => _toggleSelection(ref) : null,
        child: Row(
          mainAxisAlignment:
              widget.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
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
              child: GestureDetector(
                onLongPress: widget.selectionMode
                    ? null
                    : () => _showMessageActions(context, ref),
                child: AnimatedBuilder(
                  animation: _highlightController,
                  builder: (context, child) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: widget.isSelected
                            ? theme.colorScheme.primary.withValues(alpha: 0.1)
                            : (widget.isMe
                                ? (isDark
                                    ? theme.colorScheme.primaryContainer
                                        .withValues(
                                        alpha: 0.8,
                                      )
                                    : theme.colorScheme.primaryContainer)
                                : (isDark
                                    ? theme.colorScheme.surfaceContainerHighest
                                        .withValues(alpha: 0.8)
                                    : theme
                                        .colorScheme.surfaceContainerHighest)),
                        borderRadius: BorderRadius.only(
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
                          width: widget.isSelected ? 1.5 : 2,
                        ),
                      ),
                      child: child,
                    );
                  },
                  child: isLongMessage
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _MessageBody(message: widget.message),
                            const SizedBox(height: 3),
                            Align(
                              alignment: Alignment.centerRight,
                              child: _MessageMeta(
                                time: _formatTime(widget.message.timestamp),
                                isMe: widget.isMe,
                                isRead: widget.message.isRead,
                                isSending: isSending,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Flexible(
                                child: _MessageBody(message: widget.message),),
                            const SizedBox(width: 8),
                            _MessageMeta(
                              time: _formatTime(widget.message.timestamp),
                              isMe: widget.isMe,
                              isRead: widget.message.isRead,
                              isSending: isSending,
                            ),
                          ],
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

    AppBottomSheet.show<void>(
      context: context,
      title: t.menu,
      scrollable: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ChatSheetAction(
            icon: CupertinoIcons.reply,
            title: t.reply,
            onTap: () {
              Navigator.pop(context);
              // TODO: Implement reply logic (store target message in state)
            },
          ),
          _ChatSheetAction(
            icon: CupertinoIcons.doc_on_doc,
            title: t.chatCopyMessage,
            onTap: () async {
              Navigator.pop(context);
              await Clipboard.setData(ClipboardData(text: widget.message.text));
              messenger.showSnackBar(
                SnackBar(content: Text(t.chatMessageCopied)),
              );
            },
          ),
          _ChatSheetAction(
            icon: CupertinoIcons.forward,
            title: t.chatForward,
            onTap: () {
              Navigator.pop(context);
              // TODO: Implement forward logic
            },
          ),
          _ChatSheetAction(
            icon: CupertinoIcons.checkmark_circle,
            title: t.chatSelect,
            onTap: () {
              Navigator.pop(context);
              _toggleSelection(ref);
            },
          ),
          const Divider(height: AppSpacing.md, indent: 56),
          _ChatSheetAction(
            icon: CupertinoIcons.delete,
            title: t.chatDeleteForMe,
            isDestructive: true,
            onTap: () async {
              Navigator.pop(context);
              await ref.read(chatControllerProvider).deleteMessage(
                  roomId: widget.roomId, message: widget.message,);
            },
          ),
          if (widget.isMe)
            _ChatSheetAction(
              icon: CupertinoIcons.trash,
              title: t.chatDeleteForEveryone,
              isDestructive: true,
              onTap: () async {
                Navigator.pop(context);
                // For "Everyone", we delete it for real from Firestore.
                // "Delete for Me" would usually just hide it locally (needs schema update).
                // For now, Bumbu's current delete logic is "Everyone" if sent by me.
                await ref.read(chatControllerProvider).deleteMessage(
                    roomId: widget.roomId, message: widget.message,);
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
  });

  final String time;
  final bool isMe;
  final bool isRead;
  final bool isSending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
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

class _MessageBody extends StatelessWidget {
  const _MessageBody({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageUrl = message.imageUrl;

    if (message.type == 'image' && imageUrl != null && imageUrl.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Image.network(
              imageUrl,
              width: 220,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const SizedBox(
                  width: 220,
                  height: 160,
                  child: Center(child: AppleLoadingIndicator(size: 18)),
                );
              },
              errorBuilder: (context, error, stackTrace) => SizedBox(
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
                  hintStyle: AppTypography.subheadline
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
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
    );
  }
}
