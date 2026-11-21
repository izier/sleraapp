import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/config/feature_flags.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../domain/entities/chat_sticker.dart';
import '../../domain/entities/chat_gif.dart';
import '../widgets/chat_media_emoji_panel.dart';
import '../providers/chat_media_assets_provider.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../services/media/voice_recording_service.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/menus/slera_menu_item.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../../services/audio/sound_service.dart';
import '../utils/call_permission_helper.dart';
import '../providers/chat_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import 'dart:ui' as ui;

import '../widgets/voice_note_recorder_widget.dart';
import '../widgets/voice_note_bubble.dart';
import '../widgets/media_gallery_viewer.dart';
import '../widgets/chat_delete_modal.dart';
import '../widgets/chat_mute_modal.dart';
import '../widgets/chat_emoji_picker_sheet.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../widgets/chat_media_picker_sheet.dart';
import '../widgets/create_poll_sheet.dart';
import '../widgets/poll_bubble.dart';
import '../widgets/cooking_session_bubble.dart';
import '../widgets/call_bubble.dart';
import '../providers/call_overlay_provider.dart';
import '../widgets/location_bubble.dart';
import '../widgets/pantry_item_bubble.dart';
import '../widgets/shopping_list_bubble.dart';
import '../widgets/checklist_bubble.dart';
import '../widgets/create_checklist_sheet.dart';
import '../widgets/bite_bubble.dart';
import '../widgets/history_item_bubble.dart';
import '../widgets/forward_chat_picker_sheet.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/pending_chat_media.dart';
import 'chat_image_editor_page.dart';
import 'chat_video_editor_page.dart';
import 'ephemeral_media_viewer_page.dart';

double chatBubbleMaxWidthForWidth(double width) {
  final normalized = width.isFinite && width > 0 ? width : 0.0;
  if (normalized >= SleraBreakpoints.expandedMax) return 680;
  if (normalized >= SleraBreakpoints.mediumMax) return 560;
  return normalized * 0.78;
}

Widget _buildMediaPlaceholder({
  double? width,
  double? height,
  required ThemeData theme,
}) {
  final isDark = theme.brightness == Brightness.dark;
  return Container(
    width: width ?? 240,
    height: height ?? 160,
    decoration: BoxDecoration(
      color: isDark ? AppColors.surfaceDark : AppColors.surfaceAlt,
      borderRadius: AppRadius.lgRadius,
      border: Border.all(
        color: isDark ? AppColors.borderDark : AppColors.borderLight,
        width: 1,
      ),
    ),
    child: const Center(child: AppleLoadingIndicator(size: 20)),
  );
}

Widget _buildMediaError({
  double? width,
  double? height,
  required ThemeData theme,
  BuildContext? context,
}) {
  final isDark = theme.brightness == Brightness.dark;
  final label = context != null
      ? AppLocalizations.of(context)?.photoUnavailable
      : lookupAppLocalizations(
          PlatformDispatcher.instance.locale,
        ).photoUnavailable;
  return Container(
    width: width ?? 240,
    height: height ?? 160,
    decoration: BoxDecoration(
      color: isDark ? AppColors.surfaceDark : AppColors.surfaceAlt,
      borderRadius: AppRadius.lgRadius,
      border: Border.all(
        color: isDark ? AppColors.borderDark : AppColors.borderLight,
        width: 1,
      ),
    ),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            AppIcons.gallery,
            size: 26,
            color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiary,
          ),
          const SizedBox(height: 6),
          Text(
            label ?? 'Photo unavailable',
            style: AppTypography.caption2.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildChatMediaImage({
  required String imageUrl,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  required ThemeData theme,
}) {
  if (imageUrl.startsWith('data:')) {
    try {
      final uri = Uri.parse(imageUrl);
      return ClipRRect(
        borderRadius: AppRadius.lgRadius,
        child: Image.memory(
          uri.data!.contentAsBytes(),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) =>
              _buildMediaError(width: width, height: height, theme: theme),
        ),
      );
    } catch (_) {}
  }

  final decodeWidth = (width != null && width.isFinite)
      ? (width * 2.5).round().clamp(160, 1080)
      : 720;

  final isWebOrBlob = kIsWeb || imageUrl.startsWith('blob:');
  final isLocalFile =
      !kIsWeb &&
      (imageUrl.startsWith('/') ||
          imageUrl.contains(r':\') ||
          imageUrl.startsWith('file://'));

  if (isLocalFile) {
    final filePath = imageUrl.replaceFirst('file://', '');
    return ClipRRect(
      borderRadius: AppRadius.lgRadius,
      child: Image.file(
        File(filePath),
        width: width,
        height: height,
        fit: fit,
        cacheWidth: decodeWidth,
        errorBuilder: (context, error, stackTrace) =>
            _buildMediaError(width: width, height: height, theme: theme),
      ),
    );
  }

  if (isWebOrBlob) {
    return ClipRRect(
      borderRadius: AppRadius.lgRadius,
      child: Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: decodeWidth,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _buildMediaPlaceholder(
            width: width,
            height: height,
            theme: theme,
          );
        },
        errorBuilder: (context, error, stackTrace) =>
            _buildMediaError(width: width, height: height, theme: theme),
      ),
    );
  }

  return ClipRRect(
    borderRadius: AppRadius.lgRadius,
    child: CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: decodeWidth,
      placeholder: (context, url) =>
          _buildMediaPlaceholder(width: width, height: height, theme: theme),
      errorWidget: (context, url, error) =>
          _buildMediaError(width: width, height: height, theme: theme),
    ),
  );
}

class ChatRoomPage extends ConsumerStatefulWidget {
  const ChatRoomPage({
    super.key,
    required this.roomId,
    required this.otherParticipantName,
    this.otherParticipantId,
    this.targetMessageId,
    this.initialForwardingPayload,
  });
  final String roomId;
  final String otherParticipantName;
  final String? otherParticipantId;
  final String? targetMessageId;
  final ForwardingPayload? initialForwardingPayload;

  @override
  ConsumerState<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends ConsumerState<ChatRoomPage> {
  final _messageController = TextEditingController();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final Map<String, GlobalKey> _messageKeys = {};
  bool _targetMessageRevealed = false;
  bool _isUploadingAttachment = false;
  bool _isTyping = false;
  bool _isSearching = false;
  bool _isRecordingVoice = false;
  bool _isEmojiPanelOpen = false;
  final List<PendingChatMedia> _pendingMedia = [];
  int _currentPinnedIndex = 0;
  ChatMessage? _replyingTo;
  ChatMessage? _editingMessage;
  ForwardingPayload? _forwardingPayload;
  String? _highlightedMessageId;
  Timer? _typingTimer;
  late final ChatController _chatController;
  late final dynamic _activeRoomNotifier;
  List<ChatMessage> _cachedGroupedSource = const [];
  String? _cachedGroupedLocale;
  int? _cachedGroupedDayKey;
  List<dynamic> _cachedGroupedMessages = const [];

  @override
  void initState() {
    super.initState();
    _chatController = ref.read(chatControllerProvider);
    _activeRoomNotifier = ref.read(activeChatRoomIdProvider.notifier);
    if (widget.initialForwardingPayload != null) {
      _forwardingPayload = widget.initialForwardingPayload;
    }
    _markRead();
    _messageController.addListener(_onTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _activeRoomNotifier.state = widget.roomId;
      }
    });
  }

  void _onTextChanged() async {
    final rawText = _messageController.text;
    final trimmed = rawText.trim();

    // Check if pasted content is an image path, image URL, or matches copied image provider
    final copiedPath = ref.read(copiedChatImageProvider);
    final lower = trimmed.toLowerCase();
    final isImageExtension =
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif');

    final matchesCopied =
        copiedPath != null &&
        copiedPath.trim().isNotEmpty &&
        trimmed == copiedPath.trim();
    final isLocalImagePath =
        (trimmed.startsWith('/') ||
            trimmed.startsWith('file://') ||
            (trimmed.length > 2 && trimmed[1] == ':')) &&
        isImageExtension;

    if (matchesCopied || isLocalImagePath) {
      final pathToCheck = matchesCopied
          ? copiedPath
          : trimmed.replaceFirst('file://', '');
      File? candidateFile;
      if (pathToCheck.startsWith('http')) {
        try {
          final fileInfo = await DefaultCacheManager().getFileFromCache(
            pathToCheck,
          );
          candidateFile =
              fileInfo?.file ??
              await DefaultCacheManager().getSingleFile(pathToCheck);
        } catch (_) {}
      } else {
        final f = File(pathToCheck);
        if (await f.exists()) candidateFile = f;
      }

      if (candidateFile != null && await candidateFile.exists()) {
        _messageController.clear();
        setState(() {
          if (!_pendingMedia.any(
            (p) => (p.file?.path ?? p.fileName) == candidateFile!.path,
          )) {
            _pendingMedia.add(
              PendingChatMedia(file: candidateFile!, isVideo: false),
            );
          }
        });
        if (mounted) {
          SleraToast.info(
            context,
            AppLocalizations.of(context)!.imageAttachedFromClipboard,
          );
        }
        return;
      }
    }

    final hasText = trimmed.isNotEmpty;
    if (hasText) {
      if (!_isTyping) {
        _isTyping = true;
        ref
            .read(chatControllerProvider)
            .setTypingStatus(roomId: widget.roomId, isTyping: true);
      }
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        if (mounted && _isTyping) {
          _isTyping = false;
          ref
              .read(chatControllerProvider)
              .setTypingStatus(roomId: widget.roomId, isTyping: false);
        }
      });
    } else if (_isTyping) {
      _isTyping = false;
      _typingTimer?.cancel();
      ref
          .read(chatControllerProvider)
          .setTypingStatus(roomId: widget.roomId, isTyping: false);
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    final wasTyping = _isTyping;
    final chatController = _chatController;
    final activeRoomNotifier = _activeRoomNotifier;
    final roomId = widget.roomId;

    // Defer provider state mutations outside widget tree unmount lifecycle
    Future.microtask(() {
      if (wasTyping) {
        chatController.setTypingStatus(roomId: roomId, isTyping: false);
      }
      activeRoomNotifier.state = null;
    });

    _messageController.removeListener(_onTextChanged);
    _messageController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _markRead() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatControllerProvider).markAsRead(widget.roomId);
    });
  }

  void _startEditingMessage(ChatMessage message) {
    setState(() {
      _editingMessage = message;
      _replyingTo = null;
      _messageController.text = message.text;
      _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: message.text.length),
      );
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingMessage = null;
      _messageController.clear();
    });
  }

  void _startCall({required bool isVideo}) async {
    if (widget.otherParticipantId == null) return;

    final requiredFeature = isVideo
        ? AppFeature.liveVideoCalling
        : AppFeature.liveAudioCalling;
    if (!FeatureGate.checkOrPrompt(context, ref, requiredFeature)) {
      return;
    }

    final overlayState = ref.read(callOverlayProvider);
    if (overlayState.hasActiveCall) {
      if (overlayState.roomId == widget.roomId) {
        ref.read(callOverlayProvider.notifier).expand(context);
        return;
      }
      final t = AppLocalizations.of(context)!;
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

  void _startGroupCall({required bool isVideo}) async {
    final requiredFeature = isVideo
        ? AppFeature.liveVideoCalling
        : AppFeature.liveAudioCalling;
    if (!FeatureGate.checkOrPrompt(context, ref, requiredFeature)) {
      return;
    }

    final overlayState = ref.read(callOverlayProvider);
    if (overlayState.hasActiveCall) {
      if (overlayState.roomId == widget.roomId) {
        ref.read(callOverlayProvider.notifier).expand(context);
        return;
      }
      final t = AppLocalizations.of(context)!;
      SleraToast.warning(context, t.callAlreadyActive);
      return;
    }

    final hasPermission = await CallPermissionHelper.requestCallPermissions(
      context: context,
      isVideo: isVideo,
    );
    if (!hasPermission || !mounted) return;

    try {
      final roomStreamAsync = ref.read(
        singleChatRoomStreamProvider(widget.roomId),
      );
      final room = roomStreamAsync.value;
      final groupName = room?.groupName ?? widget.otherParticipantName;

      final callId = await ref
          .read(chatControllerProvider)
          .initiateGroupCall(
            roomId: widget.roomId,
            type: isVideo ? CallType.video : CallType.audio,
          );

      ref
          .read(callOverlayProvider.notifier)
          .initCall(
            callId: callId,
            roomId: widget.roomId,
            isCaller: true,
            receiverName: groupName,
            receiverAvatarUrl: room?.groupAvatarUrl,
            isVideo: isVideo,
            isGroupCall: true,
          );

      if (mounted) {
        context.push(
          RouteNames.callScreen,
          extra: {
            'callId': callId,
            'roomId': widget.roomId,
            'isCaller': true,
            'receiverName': groupName,
            'receiverAvatarUrl': room?.groupAvatarUrl,
            'isVideo': isVideo,
            'isGroupCall': true,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        SleraToast.error(
          context,
          AppLocalizations.of(context)!.failedToStartGroupCall(e.toString()),
        );
      }
    }
  }

  String _formatCallDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _buildCallActionButton({
    required bool isVideo,
    required bool isOngoing,
    required bool isMatchingType,
    required CallOverlayState callState,
    required String defaultTooltip,
    required VoidCallback onPressed,
  }) {
    final ext = AppThemeExtension.of(context);
    final appIcon = isVideo ? AppIcons.videocam : AppIcons.phone;

    if (isOngoing) {
      final isConnected = callState.status == CallStatus.connected;
      final isRinging = callState.status == CallStatus.ringing;
      final statusLabel = isConnected
          ? _formatCallDuration(callState.callSeconds)
          : (isRinging ? '...' : '...');
      final tooltip = isConnected
          ? (isVideo ? 'Ongoing Video Call' : 'Ongoing Voice Call')
          : (isRinging ? 'Incoming Call' : 'Calling...');

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: AppSpacing.sm),
        child: Tooltip(
          message: tooltip,
          child: InkWell(
            onTap: onPressed,
            borderRadius: AppRadius.pillRadius,
            child: AnimatedContainer(
              duration: AppAnimations.fast,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isMatchingType ? AppColors.success : ext.successBg,
                borderRadius: AppRadius.pillRadius,
                border: Border.all(
                  color: isMatchingType ? AppColors.success : ext.successText,
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    appIcon,
                    selected: true,
                    size: AppIconSize.inline,
                    color: isMatchingType
                        ? AppColors.textOnDark
                        : ext.successText,
                  ),
                  if (isMatchingType) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      statusLabel,
                      style: AppTypography.caption2Emphasized
                          .copyWith(color: AppColors.textOnDark)
                          .tabularFigures(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SleraIconButton.tonal(
      appIcon: appIcon,
      selected: true,
      tooltip: defaultTooltip,
      onPressed: onPressed,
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
    final nav = Navigator.of(context);
    final t = AppLocalizations.of(context)!;

    ChatDeleteModal.show(
      context,
      onDeleteForEveryone: () async {
        try {
          await ref
              .read(chatControllerProvider)
              .deleteChatForBoth(roomId: widget.roomId);
          if (mounted) {
            nav.pop();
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
            nav.pop();
          }
        } catch (e) {
          if (context.mounted) {
            SleraToast.error(context, t.failedToDeleteChat);
          }
        }
      },
    );
  }

  Future<void> _openMediaPicker() async {
    final result = await ChatMediaPickerSheet.show(
      context,
      roomId: widget.roomId,
    );
    if (result == null || !mounted) return;

    if (result.mediaList.isNotEmpty) {
      setState(() {
        for (final m in result.mediaList) {
          if (!_pendingMedia.any(
            (p) => (p.file?.path ?? p.fileName) == (m.file?.path ?? m.fileName),
          )) {
            _pendingMedia.add(m);
          }
        }
      });
    }

    if (result.action != null) {
      switch (result.action!) {
        case ChatAttachmentAction.poll:
          CreatePollSheet.show(context, roomId: widget.roomId);
          break;
        case ChatAttachmentAction.recipe:
          _showRecipePicker();
          break;
        case ChatAttachmentAction.shoppingList:
          _showShoppingListPicker();
          break;
        case ChatAttachmentAction.checklist:
          CreateChecklistSheet.show(context, roomId: widget.roomId);
          break;
        case ChatAttachmentAction.pantryItem:
          _showShoppingListPicker();
          break;
        case ChatAttachmentAction.location:
          if (result.locationResult != null) {
            ref
                .read(chatControllerProvider)
                .shareLocation(
                  roomId: widget.roomId,
                  latitude: result.locationResult!.latitude,
                  longitude: result.locationResult!.longitude,
                  name: result.locationResult!.name,
                  address: result.locationResult!.address,
                );
          }
          break;
        case ChatAttachmentAction.bite:
          ref
              .read(chatControllerProvider)
              .shareBite(
                roomId: widget.roomId,
                videoPostId: 'bite_highlight_1',
                title: 'Chef Special Garlic Butter Pasta',
                authorName: widget.otherParticipantName,
                durationSeconds: 45,
              );
          break;
      }
    }
  }

  Future<void> _editPendingAttachment(int index) async {
    if (index < 0 || index >= _pendingMedia.length) return;
    final item = _pendingMedia[index];
    if (item.file == null) return;
    final itemFile = item.file!;

    if (item.isVideo) {
      final result = await Navigator.of(context).push<EditedVideoResult>(
        MaterialPageRoute(
          builder: (_) => ChatVideoEditorPage(
            videoFile: itemFile,
            initialIsViewOnce: item.isViewOnce,
            initialEphemeralSeconds: item.ephemeralSeconds,
          ),
        ),
      );
      if (result != null && mounted) {
        setState(() {
          _pendingMedia[index] = item.copyWith(
            file: File(result.filePath),
            isViewOnce: result.isViewOnce,
            ephemeralSeconds: result.ephemeralSeconds,
            isMuted: result.isMuted,
            startSeconds: result.startSeconds,
            endSeconds: result.endSeconds,
          );
        });
      }
    } else {
      final result = await Navigator.of(context).push<EditedImageResult>(
        MaterialPageRoute(
          builder: (_) => ChatImageEditorPage(
            imageFile: itemFile,
            initialIsViewOnce: item.isViewOnce,
            initialEphemeralSeconds: item.ephemeralSeconds,
          ),
        ),
      );
      if (result != null && mounted) {
        setState(() {
          _pendingMedia[index] = item.copyWith(
            file: File(result.filePath),
            isViewOnce: result.isViewOnce,
            ephemeralSeconds: result.ephemeralSeconds,
          );
        });
      }
    }
  }

  void _removePendingAttachment(int index) {
    if (index >= 0 && index < _pendingMedia.length) {
      setState(() => _pendingMedia.removeAt(index));
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _pendingMedia.isEmpty) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    if (_isTyping) {
      _isTyping = false;
      _typingTimer?.cancel();
      ref
          .read(chatControllerProvider)
          .setTypingStatus(roomId: widget.roomId, isTyping: false);
    }

    if (_editingMessage != null) {
      final editing = _editingMessage!;
      _cancelEditing();
      try {
        await ref
            .read(chatControllerProvider)
            .editMessage(
              roomId: widget.roomId,
              messageId: editing.id,
              newText: text,
            );
      } catch (e) {
        if (mounted) {
          SleraToast.error(
            context,
            AppLocalizations.of(context)!.failedToEditMessage(e.toString()),
          );
        }
      }
      return;
    }

    final replyingSnapshot = _replyingTo;
    final forwardingSnapshot = _forwardingPayload;
    final mediaToSend = List<PendingChatMedia>.from(_pendingMedia);
    final youLabel = AppLocalizations.of(context)!.you;

    _messageController.clear();
    setState(() {
      _replyingTo = null;
      _forwardingPayload = null;
      _pendingMedia.clear();
    });

    if (mediaToSend.isNotEmpty) {
      final firstItem = mediaToSend.first;
      final optId = 'temp_media_${DateTime.now().millisecondsSinceEpoch}';
      final isVideo = firstItem.isVideo;
      final firstOptUrl = firstItem.path.isNotEmpty
          ? firstItem.path
          : (firstItem.bytes != null
                ? Uri.dataFromBytes(
                    firstItem.bytes!,
                    mimeType: 'image/jpeg',
                  ).toString()
                : '');

      final optimisticMsg = ChatMessage(
        id: optId,
        senderId: user.id,
        text: text,
        timestamp: DateTime.now(),
        isSending: true,
        type: mediaToSend.length > 1
            ? 'media_group'
            : (isVideo ? 'video' : 'image'),
        imageUrl: firstOptUrl,
        videoUrl: isVideo ? firstItem.path : null,
        localMediaFilePath: firstItem.path.isNotEmpty ? firstItem.path : null,
        mediaUrls: mediaToSend.map((m) {
          if (m.path.isNotEmpty) return m.path;
          if (m.bytes != null) {
            return Uri.dataFromBytes(
              m.bytes!,
              mimeType: 'image/jpeg',
            ).toString();
          }
          return '';
        }).toList(),
        mediaTypes: mediaToSend
            .map((m) => m.isVideo ? 'video' : 'image')
            .toList(),
        isViewOnce: firstItem.isViewOnce,
        ephemeralSeconds: firstItem.ephemeralSeconds,
        replyToId: replyingSnapshot?.id,
        replyToText: replyingSnapshot?.previewSnippet,
        replyToSenderName: replyingSnapshot == null
            ? null
            : (replyingSnapshot.senderId == user.id
                  ? youLabel
                  : widget.otherParticipantName),
      );
      ref
          .read(sendingMessageIdsProvider.notifier)
          .update((state) => {...state, optId});
      ref
          .read(optimisticMessagesProvider(widget.roomId).notifier)
          .update((list) => [optimisticMsg, ...list]);

      setState(() => _isUploadingAttachment = true);
      try {
        final uploadedUrls = <String>[];
        final uploadedTypes = <String>[];

        for (final item in mediaToSend) {
          final bytes = await item.getBytes();
          final url = await ref
              .read(storageServiceProvider)
              .uploadChatImage(
                userId: user.id,
                roomId: widget.roomId,
                filePath: item.path.isNotEmpty
                    ? item.path
                    : (item.fileName ?? 'image.jpg'),
                fileBytes: bytes,
              );
          uploadedUrls.add(url);
          uploadedTypes.add(item.isVideo ? 'video' : 'image');
        }

        final isVideoMessage = uploadedTypes.first == 'video';
        await ref
            .read(chatControllerProvider)
            .sendMessage(
              roomId: widget.roomId,
              text: text,
              type: uploadedUrls.length > 1
                  ? 'media_group'
                  : (isVideoMessage ? 'video' : 'image'),
              imageUrl: uploadedUrls.first,
              videoUrl: isVideoMessage ? uploadedUrls.first : null,
              mediaUrls: uploadedUrls,
              mediaTypes: uploadedTypes,
              isViewOnce: firstItem.isViewOnce,
              ephemeralSeconds: firstItem.ephemeralSeconds,
              replyToId: replyingSnapshot?.id,
              replyToText: replyingSnapshot?.previewSnippet,
              replyToSenderName: replyingSnapshot == null
                  ? null
                  : (replyingSnapshot.senderId == user.id
                        ? youLabel
                        : widget.otherParticipantName),
              existingOptimisticId: optId,
            );
      } catch (e) {
        if (mounted) {
          SleraToast.error(
            context,
            AppLocalizations.of(context)!.failedToUploadMedia(e.toString()),
          );
        }
      } finally {
        ref
            .read(optimisticMessagesProvider(widget.roomId).notifier)
            .update((list) => list.where((m) => m.id != optId).toList());
        ref
            .read(sendingMessageIdsProvider.notifier)
            .update((state) => {...state}..remove(optId));
        if (mounted) setState(() => _isUploadingAttachment = false);
      }
      return;
    }

    if (forwardingSnapshot != null) {
      final forwardText = text.isNotEmpty ? text : forwardingSnapshot.text;
      try {
        await ref
            .read(chatControllerProvider)
            .sendMessage(
              roomId: widget.roomId,
              text: forwardText,
              type: forwardingSnapshot.type,
              imageUrl: forwardingSnapshot.imageUrl,
              mediaUrls: forwardingSnapshot.mediaUrls,
            );
      } catch (e) {
        if (mounted) {
          SleraToast.error(
            context,
            AppLocalizations.of(context)!.failedToForwardMessage(e.toString()),
          );
        }
      }
      return;
    }

    try {
      await ref
          .read(chatControllerProvider)
          .sendMessage(
            roomId: widget.roomId,
            text: text,
            replyToId: replyingSnapshot?.id,
            replyToText: replyingSnapshot?.previewSnippet,
            replyToSenderName: replyingSnapshot == null
                ? null
                : (replyingSnapshot.senderId == user.id
                      ? AppLocalizations.of(context)!.you
                      : widget.otherParticipantName),
          );
    } catch (e) {
      if (mounted) {
        SleraToast.error(context, e.toString());
      }
    }
  }

  Future<void> _sendSticker(ChatSticker sticker) async {
    final replyingSnapshot = _replyingTo;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() {
      _replyingTo = null;
    });
    ref.read(chatMediaAssetsProvider.notifier).recordRecentSticker(sticker.id);
    try {
      await ref
          .read(chatControllerProvider)
          .sendMessage(
            roomId: widget.roomId,
            text: sticker.name.isNotEmpty ? sticker.name : 'Sticker',
            type: 'sticker',
            imageUrl: sticker.assetPath,
            replyToId: replyingSnapshot?.id,
            replyToText: replyingSnapshot?.previewSnippet,
            replyToSenderName: replyingSnapshot == null
                ? null
                : (replyingSnapshot.senderId == user.id
                      ? AppLocalizations.of(context)!.you
                      : widget.otherParticipantName),
          );
    } catch (e) {
      if (mounted) {
        SleraToast.error(context, e.toString());
      }
    }
  }

  Future<void> _sendGif(ChatGif gif) async {
    final replyingSnapshot = _replyingTo;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() {
      _replyingTo = null;
    });
    ref.read(chatMediaAssetsProvider.notifier).recordRecentGif(gif.id);
    try {
      await ref
          .read(chatControllerProvider)
          .sendMessage(
            roomId: widget.roomId,
            text: gif.title.isNotEmpty ? gif.title : 'GIF',
            type: 'gif',
            imageUrl: gif.url,
            replyToId: replyingSnapshot?.id,
            replyToText: replyingSnapshot?.previewSnippet,
            replyToSenderName: replyingSnapshot == null
                ? null
                : (replyingSnapshot.senderId == user.id
                      ? AppLocalizations.of(context)!.you
                      : widget.otherParticipantName),
          );
    } catch (e) {
      if (mounted) {
        SleraToast.error(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ChatMessage?>(chatReplyingMessageProvider, (_, next) {
      if (next != null) {
        setState(() {
          _replyingTo = next;
          _editingMessage = null;
        });
        ref.read(chatReplyingMessageProvider.notifier).state = null;
      }
    });

    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentUser = ref.watch(authStateProvider).value;
    final t = AppLocalizations.of(context)!;
    final messagesAsync = ref.watch(chatMessagesProvider(widget.roomId));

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

    // Listen for incoming messages to play receive sound
    ref.listen<AsyncValue<List<ChatMessage>>>(
      chatMessagesProvider(widget.roomId),
      (previous, next) {
        final prevList = previous?.value;
        final nextList = next.value;
        if (prevList == null || nextList == null || nextList.isEmpty) return;

        final newest = nextList.first;
        final isNew = prevList.isEmpty || newest.id != prevList.first.id;

        if (isNew && newest.senderId != currentUser?.id) {
          if (!currentRoom.isMutedFor(currentUser?.id ?? '')) {
            ref
                .read(soundServiceProvider)
                .play(SleraSound.messageReceived, haptic: SleraHaptic.light);
          }
        }
      },
    );

    final selectedIds = ref.watch(chatSelectedMessageIdsProvider);
    final isSelectionMode = selectedIds.isNotEmpty;

    final otherProfileAsync = widget.otherParticipantId != null
        ? ref.watch(userProfileProvider(widget.otherParticipantId!))
        : const AsyncValue.data(null);
    final otherProfile = otherProfileAsync.value;
    final doesOtherFollowMeAsync =
        widget.otherParticipantId != null && currentUser != null
        ? ref.watch(
            isFollowingProvider((
              followerId: widget.otherParticipantId!,
              followingId: currentUser.id,
            )),
          )
        : const AsyncValue.data(true);
    final doesOtherFollowMe = doesOtherFollowMeAsync.value ?? true;
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};
    final isBlockedByMe =
        widget.otherParticipantId != null &&
        blockedUsers.contains(widget.otherParticipantId);
    final isRestrictedByFollowerRule =
        !currentRoom.isGroup &&
        widget.otherParticipantId != null &&
        otherProfile?.allowChatFrom == 'followed' &&
        !doesOtherFollowMe;
    final resolvedParticipantName = currentRoom.isGroup
        ? (currentRoom.groupName ?? t.chatGroupChat)
        : (widget.otherParticipantName.isNotEmpty
              ? widget.otherParticipantName
              : (otherProfile?.displayName.isNotEmpty == true
                    ? otherProfile!.displayName
                    : otherProfile?.username ?? t.chat));

    final isOtherTyping = currentRoom.typingUserIds.any(
      (id) => id != currentUser?.id,
    );

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        surfaceTintColor: AppColors.transparent,
        leadingWidth: SleraBackButton.appBarLeadingWidth,
        leading: isSelectionMode
            ? SleraBackButton(
                appIcon: AppIcons.close,
                onPressed: () =>
                    ref.read(chatSelectedMessageIdsProvider.notifier).state =
                        {},
              )
            : const SleraBackButton(),
        title: isSelectionMode
            ? Text(
                t.chatSelected(selectedIds.length),
                style: AppTypography.headline.copyWith(color: ext.textPrimary),
              )
            : InkWell(
                onTap: () async {
                  if (currentRoom.isGroup) {
                    final targetMessageId = await context.push<String>(
                      RouteNames.groupInfo,
                      extra: {
                        'roomId': widget.roomId,
                        'groupName': resolvedParticipantName,
                      },
                    );
                    if (targetMessageId != null && mounted) {
                      _scrollToMessage(targetMessageId);
                    }
                  } else {
                    final targetMessageId = await context.push<String>(
                      RouteNames.chatDetail,
                      extra: {
                        'roomId': widget.roomId,
                        'otherParticipantName': resolvedParticipantName,
                        'otherParticipantId': widget.otherParticipantId,
                      },
                    );
                    if (targetMessageId != null && mounted) {
                      _scrollToMessage(targetMessageId);
                    }
                  }
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            resolvedParticipantName,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.subheadlineEmphasized.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                          if (isOtherTyping)
                            Text(
                              t.chatTyping,
                              style: AppTypography.caption2.copyWith(
                                color: ext.primaryText,
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else if (currentRoom.isGroup)
                            Text(
                              t.chatMembersCount(
                                currentRoom.participantIds.length,
                              ),
                              style: AppTypography.caption2.copyWith(
                                color: ext.textSecondary,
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
            SleraIconButton.tonal(
              appIcon: AppIcons.delete,
              iconColor: ext.errorText,
              onPressed: () => _deleteSelected(ref),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SleraIconButton.tonal(
                    appIcon: _isSearching ? AppIcons.close : AppIcons.search,
                    tooltip: t.chatSearchInChat,
                    onPressed: () {
                      setState(() {
                        _isSearching = !_isSearching;
                        if (!_isSearching) _searchController.clear();
                      });
                    },
                  ),
                  if (FeatureFlags.enableChatCalls &&
                      ((!currentRoom.isGroup &&
                              widget.otherParticipantId != null) ||
                          currentRoom.isGroup))
                    Consumer(
                      builder: (context, ref, _) {
                        final isRelatedCall = ref.watch(
                          callOverlayProvider.select(
                            (s) =>
                                s.hasActiveCall && s.roomId == widget.roomId,
                          ),
                        );
                        final callOverlay = isRelatedCall
                            ? ref.watch(callOverlayProvider)
                            : ref.read(callOverlayProvider);
                        final showAudio = ref.watch(
                          isFeatureGloballyEnabledProvider(
                            AppFeature.liveAudioCalling,
                          ),
                        );
                        final showVideo = ref.watch(
                          isFeatureGloballyEnabledProvider(
                            AppFeature.liveVideoCalling,
                          ),
                        );

                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showAudio) ...[
                              const SizedBox(width: AppSpacing.sm),
                              _buildCallActionButton(
                                isVideo: false,
                                isOngoing: isRelatedCall,
                                isMatchingType:
                                    isRelatedCall && !callOverlay.isVideo,
                                callState: callOverlay,
                                defaultTooltip: t.chatAudioCall,
                                onPressed: () {
                                  if (isRelatedCall) {
                                    ref
                                        .read(callOverlayProvider.notifier)
                                        .expand(context);
                                  } else if (currentRoom.isGroup) {
                                    _startGroupCall(isVideo: false);
                                  } else {
                                    _startCall(isVideo: false);
                                  }
                                },
                              ),
                            ],
                            if (showVideo) ...[
                              const SizedBox(width: AppSpacing.sm),
                              _buildCallActionButton(
                                isVideo: true,
                                isOngoing: isRelatedCall,
                                isMatchingType:
                                    isRelatedCall && callOverlay.isVideo,
                                callState: callOverlay,
                                defaultTooltip: t.chatVideoCall,
                                onPressed: () {
                                  if (isRelatedCall) {
                                    ref
                                        .read(callOverlayProvider.notifier)
                                        .expand(context);
                                  } else if (currentRoom.isGroup) {
                                    _startGroupCall(isVideo: true);
                                  } else {
                                    _startCall(isVideo: true);
                                  }
                                },
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  const SizedBox(width: AppSpacing.sm),
                  SleraHeaderPopupButton<String>(
                    appIcon: AppIcons.ellipsisVertical,
                    tooltip: t.chatOptions,
                    onSelected: (val) async {
                      switch (val) {
                        case 'info':
                          if (currentRoom.isGroup) {
                            final targetMessageId = await context.push<String>(
                              RouteNames.groupInfo,
                              extra: {
                                'roomId': widget.roomId,
                                'groupName': resolvedParticipantName,
                              },
                            );
                            if (targetMessageId != null && mounted) {
                              _scrollToMessage(targetMessageId);
                            }
                          } else {
                            final targetMessageId = await context.push<String>(
                              RouteNames.chatDetail,
                              extra: {
                                'roomId': widget.roomId,
                                'otherParticipantName': resolvedParticipantName,
                                'otherParticipantId': widget.otherParticipantId,
                              },
                            );
                            if (targetMessageId != null && mounted) {
                              _scrollToMessage(targetMessageId);
                            }
                          }
                          break;
                        case 'search':
                          setState(() {
                            _isSearching = true;
                          });
                          break;
                        case 'mute':
                          final isMuted = currentRoom.isMutedFor(
                            currentUser?.id ?? '',
                          );
                          if (isMuted) {
                            ref
                                .read(chatControllerProvider)
                                .toggleMuteChat(
                                  roomId: widget.roomId,
                                  isMuted: false,
                                );
                            if (mounted) {
                              SleraToast.info(
                                context,
                                t.chatUnmuteNotifications,
                              );
                            }
                          } else {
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
                                if (mounted) {
                                  SleraToast.info(context, t.chatMuted);
                                }
                              },
                            );
                          }
                          break;
                        case 'sharing':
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
                          break;
                        case 'clear':
                          _confirmClearHistory(context);
                          break;
                        case 'leave_group':
                          final nav = Navigator.of(context);
                          final confirm = await AdaptiveDialog.showConfirmation(
                            context: context,
                            title: t.leaveGroupConfirmTitle,
                            message: t.leaveGroupConfirmMessage,
                            confirmText: t.leaveGroupAction,
                            isDestructive: true,
                          );
                          if (confirm == true && mounted) {
                            await ref
                                .read(chatControllerProvider)
                                .leaveGroup(roomId: widget.roomId);
                            if (mounted) nav.pop();
                          }
                          break;
                        case 'delete_group':
                          final nav = Navigator.of(context);
                          final confirm = await AdaptiveDialog.showConfirmation(
                            context: context,
                            title: t.deleteGroupConfirmTitle,
                            message: t.deleteGroupConfirmMessage,
                            confirmText: t.deleteGroupAction,
                            isDestructive: true,
                          );
                          if (confirm == true && mounted) {
                            await ref
                                .read(chatControllerProvider)
                                .deleteGroup(roomId: widget.roomId);
                            if (mounted) nav.pop();
                          }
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
                      final isMuted = currentRoom.isMutedFor(
                        currentUser?.id ?? '',
                      );
                      final isSharingRestricted =
                          currentRoom.isSharingRestricted;
                      final isOwner = currentRoom.createdBy == currentUser?.id;
                      final isAdminOrOwner =
                          isOwner ||
                          currentRoom.adminUserIds.contains(
                            currentUser?.id ?? '',
                          );

                      return [
                        SleraPopupMenuItem(
                          value: 'info',
                          appIcon: AppIcons.info,
                          text: currentRoom.isGroup
                              ? 'Group info'
                              : 'View profile',
                        ),
                        SleraPopupMenuItem(
                          value: 'search',
                          appIcon: AppIcons.search,
                          text: t.chatSearchInChat,
                        ),
                        PopupMenuItem(
                          value: 'mute',
                          child: Row(
                            children: [
                              AppIcon(
                                isMuted ? AppIcons.bell : AppIcons.bellSlash,
                                size: AppIconSize.inline,
                                color: ext.textPrimary,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Text(
                                isMuted
                                    ? t.chatUnmuteNotifications
                                    : t.chatMuteNotifications,
                                style: AppTypography.subheadline.copyWith(
                                  color: ext.textPrimary,
                                ),
                              ),
                              if (isMuted) ...[
                                const Spacer(),
                                SleraBadge(
                                  label: t.chatMuted,
                                  compact: true,
                                ),
                              ],
                            ],
                          ),
                        ),
                        SleraPopupMenuItem(
                          value: 'sharing',
                          appIcon: isSharingRestricted
                              ? AppIcons.share
                              : AppIcons.block,
                          text: isSharingRestricted
                              ? t.enableSharing
                              : t.disableSharing,
                        ),
                        const PopupMenuDivider(),
                        SleraPopupMenuItem(
                          value: 'clear',
                          appIcon: AppIcons.undo,
                          text: t.chatClearHistory,
                          color: ext.warningText,
                        ),
                        if (currentRoom.isGroup) ...[
                          SleraPopupMenuItem(
                            value: 'leave_group',
                            appIcon: AppIcons.logout,
                            text: t.leaveGroupAction,
                            isDestructive: true,
                          ),
                          if (isAdminOrOwner)
                            SleraPopupMenuItem(
                              value: 'delete_group',
                              appIcon: AppIcons.delete,
                              text: t.deleteGroupAction,
                              isDestructive: true,
                            ),
                        ] else ...[
                          if (widget.otherParticipantId != null)
                            SleraPopupMenuItem(
                              value: isBlockedByMe ? 'unblock' : 'block',
                              appIcon: AppIcons.block,
                              text: isBlockedByMe
                                  ? 'Unblock user'
                                  : 'Block user',
                              isDestructive: !isBlockedByMe,
                            ),
                          SleraPopupMenuItem(
                            value: 'delete',
                            appIcon: AppIcons.delete,
                            text: t.chatDeleteChat,
                            isDestructive: true,
                          ),
                        ],
                      ];
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
      body: Center(
        child: AdaptiveContentWidth(
          child: Column(
            children: [
              if (_isSearching)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  color: ext.surfaceAltColor,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: AppTypography.subheadline.copyWith(
                            color: ext.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: t.chatSearchConversationHint,
                            hintStyle: AppTypography.subheadline.copyWith(
                              color: ext.textTertiary,
                            ),
                            prefixIcon: AppIcon(
                              AppIcons.search,
                              size: AppIconSize.control,
                              color: ext.textTertiary,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? SleraIconButton.ghost(
                                    size: SleraIconButtonSize.small,
                                    appIcon: AppIcons.close,
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          onChanged: (val) => setState(() {}),
                        ),
                      ),
                      SleraIconButton.ghost(
                        size: SleraIconButtonSize.small,
                        appIcon: AppIcons.close,
                        tooltip: t.cancel,
                        onPressed: () {
                          setState(() {
                            _isSearching = false;
                            _searchController.clear();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              if (currentRoom.isGroup && currentRoom.activeCallId != null)
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: ext.successBg,
                    borderRadius: AppRadius.mdRadius,
                    border: Border.all(
                      color: ext.successText.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const AppIcon(
                          AppIcons.phone,
                          selected: true,
                          color: AppColors.textOnPrimary,
                          size: AppIconSize.inline,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.activeGroupCall,
                              style: AppTypography.subheadlineEmphasized
                                  .copyWith(color: ext.textPrimary),
                            ),
                            Text(
                              t.callInProgressTapToJoin,
                              style: AppTypography.caption2.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SleraButton.filled(
                        size: SleraButtonSize.small,
                        backgroundColor: AppColors.success,
                        label: t.joinCallAction,
                        onPressed: () async {
                          final t = AppLocalizations.of(context)!;
                          if (ref.read(callOverlayProvider).hasActiveCall) {
                            SleraToast.warning(context, t.callAlreadyActive);
                            return;
                          }

                          await ref
                              .read(chatControllerProvider)
                              .joinGroupCall(
                                callId: currentRoom.activeCallId!,
                                roomId: currentRoom.id,
                              );
                          if (!context.mounted) return;

                          ref
                              .read(callOverlayProvider.notifier)
                              .initCall(
                                callId: currentRoom.activeCallId!,
                                roomId: currentRoom.id,
                                isCaller: false,
                                receiverName:
                                    currentRoom.groupName ?? 'Group Call',
                                receiverAvatarUrl: currentRoom.groupAvatarUrl,
                                isVideo: false,
                                isGroupCall: true,
                              );

                          context.push(
                            RouteNames.callScreen,
                            extra: {
                              'callId': currentRoom.activeCallId!,
                              'roomId': currentRoom.id,
                              'isCaller': false,
                              'receiverName':
                                  currentRoom.groupName ?? 'Group Call',
                              'receiverAvatarUrl': currentRoom.groupAvatarUrl,
                              'isVideo': false,
                              'isGroupCall': true,
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              Builder(
                builder: (context) {
                  final pinnedIds = currentRoom.pinnedMessageIds.isNotEmpty
                      ? currentRoom.pinnedMessageIds
                      : (currentRoom.pinnedMessageId != null
                            ? [currentRoom.pinnedMessageId!]
                            : <String>[]);

                  if (pinnedIds.isEmpty) return const SizedBox.shrink();

                  final activePinnedIndex = _currentPinnedIndex.clamp(
                    0,
                    pinnedIds.length - 1,
                  );
                  final activePinnedId = pinnedIds[activePinnedIndex];
                  final activeMessage = messagesAsync.value?.firstWhere(
                    (m) => m.id == activePinnedId,
                    orElse: () => ChatMessage(
                      id: activePinnedId,
                      senderId: '',
                      text:
                          currentRoom.pinnedMessageText ?? t.chatPinnedMessage,
                      timestamp: DateTime.now(),
                    ),
                  );

                  return GestureDetector(
                    onHorizontalDragEnd: (details) {
                      if (pinnedIds.length <= 1) return;
                      if (details.primaryVelocity != null) {
                        if (details.primaryVelocity! < 0) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _currentPinnedIndex =
                                (_currentPinnedIndex + 1) % pinnedIds.length;
                          });
                        } else if (details.primaryVelocity! > 0) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _currentPinnedIndex =
                                (_currentPinnedIndex - 1 + pinnedIds.length) %
                                pinnedIds.length;
                          });
                        }
                      }
                    },
                    onVerticalDragEnd: (details) {
                      if (pinnedIds.length <= 1) return;
                      if (details.primaryVelocity != null) {
                        if (details.primaryVelocity! < 0) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _currentPinnedIndex =
                                (_currentPinnedIndex + 1) % pinnedIds.length;
                          });
                        } else if (details.primaryVelocity! > 0) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _currentPinnedIndex =
                                (_currentPinnedIndex - 1 + pinnedIds.length) %
                                pinnedIds.length;
                          });
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: ext.surfaceAltColor,
                        border: Border(
                          bottom: BorderSide(color: ext.borderHairline),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 3,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: AppRadius.pillRadius,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                if (activePinnedId.isNotEmpty) {
                                  _scrollToMessage(activePinnedId);
                                }
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    pinnedIds.length > 1
                                        ? '${t.chatPinnedMessage} (${activePinnedIndex + 1}/${pinnedIds.length})'
                                        : t.chatPinnedMessage,
                                    style: AppTypography.caption1Emphasized
                                        .copyWith(color: ext.primaryText)
                                        .tabularFigures(),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    activeMessage?.previewSnippet ??
                                        activeMessage?.text ??
                                        currentRoom.pinnedMessageText ??
                                        '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption2.copyWith(
                                      color: ext.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SleraIconButton.ghost(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.chevronUp,
                                tooltip: pinnedIds.length > 1
                                    ? 'Previous pinned message'
                                    : 'Scroll to pinned message',
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  if (pinnedIds.length > 1) {
                                    final newIndex =
                                        (_currentPinnedIndex -
                                            1 +
                                            pinnedIds.length) %
                                        pinnedIds.length;
                                    setState(
                                      () => _currentPinnedIndex = newIndex,
                                    );
                                    final newId = pinnedIds[newIndex];
                                    if (newId.isNotEmpty) {
                                      _scrollToMessage(newId);
                                    }
                                  } else if (activePinnedId.isNotEmpty) {
                                    _scrollToMessage(activePinnedId);
                                  }
                                },
                              ),
                              SleraIconButton.ghost(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.chevronDown,
                                tooltip: pinnedIds.length > 1
                                    ? 'Next pinned message'
                                    : 'Scroll to bottom',
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  if (pinnedIds.length > 1) {
                                    final newIndex =
                                        (_currentPinnedIndex + 1) %
                                        pinnedIds.length;
                                    setState(
                                      () => _currentPinnedIndex = newIndex,
                                    );
                                    final newId = pinnedIds[newIndex];
                                    if (newId.isNotEmpty) {
                                      _scrollToMessage(newId);
                                    }
                                  } else {
                                    if (_scrollController.hasClients) {
                                      _scrollController.animateTo(
                                        0.0,
                                        duration: AppAnimations.medium,
                                        curve: Curves.easeOut,
                                      );
                                    }
                                  }
                                },
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              SleraIconButton.ghost(
                                size: SleraIconButtonSize.small,
                                appIcon: AppIcons.close,
                                tooltip: t.chatUnpin,
                                onPressed: () {
                                  ref
                                      .read(chatControllerProvider)
                                      .unpinMessageById(
                                        roomId: widget.roomId,
                                        messageId: activePinnedId,
                                      );
                                  if (_currentPinnedIndex >=
                                          pinnedIds.length - 1 &&
                                      _currentPinnedIndex > 0) {
                                    setState(() => _currentPinnedIndex--);
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: messagesAsync.when(
                        data: (messages) {
                          final clearedAt =
                              currentRoom.clearedAt[currentUser?.id];
                          var filteredMessages = messages.where((m) {
                            if (clearedAt != null &&
                                !m.timestamp.isAfter(clearedAt)) {
                              return false;
                            }
                            return true;
                          }).toList();

                          final searchQuery = _isSearching
                              ? _searchController.text.trim().toLowerCase()
                              : '';
                          if (searchQuery.isNotEmpty) {
                            filteredMessages = filteredMessages.where((m) {
                              return m.text.toLowerCase().contains(searchQuery);
                            }).toList();
                          }

                          if (filteredMessages.isEmpty) {
                            if (searchQuery.isNotEmpty) {
                              return AppEmptyState.searchEmpty(
                                query: searchQuery,
                                title: t.chatMessageNotFound,
                                compact: true,
                              );
                            }
                            return AppEmptyState.initial(
                              iconPair: AppIcons.chat,
                              title: t.chatStartConversation,
                              compact: true,
                            );
                          }

                          _scheduleTargetReveal(filteredMessages);
                          final grouped = _groupMessages(filteredMessages);

                          return NotificationListener<ScrollNotification>(
                            onNotification: (scrollInfo) {
                              if (scrollInfo is ScrollStartNotification &&
                                  _isEmojiPanelOpen) {
                                setState(() => _isEmojiPanelOpen = false);
                              }
                              return false;
                            },
                            child: ListView.builder(
                              controller: _scrollController,
                              reverse: true,
                              padding: EdgeInsets.only(
                                left: 0,
                                right: 0,
                                top: AppSpacing.sm,
                                bottom: _getInputBottomPadding(),
                              ),
                              itemCount: grouped.length,
                              itemBuilder: (context, index) {
                                final item = grouped[index];
                                if (item is String) {
                                  return _DateSection(label: item);
                                }
                                final message = item as ChatMessage;
                                final isMe =
                                    message.senderId == currentUser?.id;
                                final showAvatar =
                                    !isMe &&
                                    _shouldShowAvatarAtGroupedIndex(
                                      grouped,
                                      index,
                                      message,
                                    );
                                return RepaintBoundary(
                                  child: _ChatBubble(
                                    key: _keyForMessage(message.id),
                                    message: message,
                                    isMe: isMe,
                                    roomId: widget.roomId,
                                    showAvatar: showAvatar,
                                    isHighlighted:
                                        message.id == widget.targetMessageId ||
                                        message.id == _highlightedMessageId,
                                    isSelected: selectedIds.contains(
                                      message.id,
                                    ),
                                    selectionMode: isSelectionMode,
                                    isSharingRestricted:
                                        currentRoom.isSharingRestricted,
                                    avatarUrl: isMe
                                        ? currentUser?.avatarUrl
                                        : otherProfileAsync.value?.avatarUrl,
                                    onReply: () {
                                      setState(() {
                                        _replyingTo = message;
                                        _editingMessage = null;
                                      });
                                    },
                                    onEdit: () => _startEditingMessage(message),
                                    onReplyTap: (replyId) =>
                                        _scrollToMessage(replyId),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                        loading: () =>
                            const Center(child: AppleLoadingIndicator()),
                        error: (e, _) => AppEmptyState.error(
                          title: e.toString(),
                          compact: true,
                        ),
                      ),
                    ),
                    if (!isSelectionMode)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: SafeArea(
                          top: false,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isBlockedByMe)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.fromLTRB(
                                    AppSpacing.base,
                                    AppSpacing.xs,
                                    AppSpacing.base,
                                    AppSpacing.sm,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ext.surfaceElevatedColor,
                                    borderRadius: AppRadius.lgRadius,
                                    border: Border.all(
                                      color: ext.borderHairline,
                                    ),
                                    boxShadow: isDark
                                        ? AppShadows.floatingNavDark
                                        : AppShadows.card,
                                  ),
                                  child: Row(
                                    children: [
                                      AppIcon(
                                        AppIcons.block,
                                        size: AppIconSize.control,
                                        color: ext.errorText,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Text(
                                          t.youHaveBlockedUser,
                                          style: AppTypography.subheadline
                                              .copyWith(
                                                color: ext.textSecondary,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (isRestrictedByFollowerRule)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.fromLTRB(
                                    AppSpacing.base,
                                    AppSpacing.xs,
                                    AppSpacing.base,
                                    AppSpacing.sm,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ext.surfaceElevatedColor,
                                    borderRadius: AppRadius.lgRadius,
                                    border: Border.all(
                                      color: ext.borderHairline,
                                    ),
                                    boxShadow: isDark
                                        ? AppShadows.floatingNavDark
                                        : AppShadows.card,
                                  ),
                                  child: Row(
                                    children: [
                                      AppIcon(
                                        AppIcons.lockShield,
                                        size: AppIconSize.control,
                                        color: ext.textSecondary,
                                      ),
                                      const SizedBox(width: AppSpacing.base),
                                      Expanded(
                                        child: Text(
                                          t.restrictedMessagesFollowersOnly,
                                          style: AppTypography.subheadline
                                              .copyWith(
                                                color: ext.textSecondary,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else ...[
                                _MessageInput(
                                  controller: _messageController,
                                  onSend: _sendMessage,
                                  onAttach: _openMediaPicker,
                                  isEmojiPanelOpen: _isEmojiPanelOpen,
                                  onToggleEmojiPanel: () {
                                    if (_isEmojiPanelOpen) {
                                      setState(() => _isEmojiPanelOpen = false);
                                    } else {
                                      FocusScope.of(context).unfocus();
                                      setState(() => _isEmojiPanelOpen = true);
                                    }
                                  },
                                  onTextFieldTap: () {
                                    if (_isEmojiPanelOpen) {
                                      setState(() => _isEmojiPanelOpen = false);
                                    }
                                  },
                                  pendingMedia: _pendingMedia,
                                  onEditMedia: _editPendingAttachment,
                                  onRemoveMedia: _removePendingAttachment,
                                  isRecordingVoice: _isRecordingVoice,
                                  onStartVoiceNote: () {
                                    if (!FeatureGate.checkOrPrompt(
                                      context,
                                      ref,
                                      AppFeature.voiceNotes,
                                    )) {
                                      return;
                                    }
                                    setState(() {
                                      _isRecordingVoice = true;
                                      _isEmojiPanelOpen = false;
                                    });
                                  },
                                  onRecordingComplete: (result) =>
                                      _sendVoiceNote(result),
                                  onCancelVoiceNote: () =>
                                      setState(() => _isRecordingVoice = false),
                                  isUploading: _isUploadingAttachment,
                                  isEditing: _editingMessage != null,
                                  editingMessage: _editingMessage,
                                  replyingTo: _replyingTo,
                                  forwardingPayload: _forwardingPayload,
                                  otherParticipantName: resolvedParticipantName,
                                  currentUserId: currentUser?.id,
                                  onCancelEditing: _cancelEditing,
                                  onCancelReplying: () =>
                                      setState(() => _replyingTo = null),
                                  onCancelForwarding: () =>
                                      setState(() => _forwardingPayload = null),
                                ),
                                if (_isEmojiPanelOpen)
                                  SizedBox(
                                    height: 300,
                                    child: ChatMediaEmojiPanel(
                                      textController: _messageController,
                                      onStickerSelected: _sendSticker,
                                      onGifSelected: _sendGif,
                                      onClose: () => setState(
                                        () => _isEmojiPanelOpen = false,
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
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

  double _getInputBottomPadding() {
    if (ref.watch(chatSelectedMessageIdsProvider).isNotEmpty) {
      return AppSpacing.sm;
    }
    double padding = 76.0 + MediaQuery.paddingOf(context).bottom;
    if (_isRecordingVoice) {
      return 76.0 + MediaQuery.paddingOf(context).bottom;
    }
    if (_isEmojiPanelOpen) {
      padding += 300.0;
    }
    if (_pendingMedia.isNotEmpty) {
      padding += 86.0;
    }
    if (_replyingTo != null ||
        _editingMessage != null ||
        _forwardingPayload != null) {
      padding += 56.0;
    }
    return padding;
  }

  Future<void> _deleteSelected(WidgetRef ref) async {
    final ids = ref.read(chatSelectedMessageIdsProvider);
    if (ids.isEmpty) return;

    final t = AppLocalizations.of(context)!;
    final count = ids.length;

    ChatDeleteModal.show(
      context,
      title: count == 1 ? t.chatDeleteMessage : 'Delete $count messages',
      message: count == 1
          ? 'Delete this message?'
          : 'Delete $count selected messages? This cannot be undone.',
      onDeleteForEveryone: () async {
        await ref
            .read(chatControllerProvider)
            .deleteMessagesForEveryone(
              roomId: widget.roomId,
              messageIds: ids.toList(),
            );
        ref.read(chatSelectedMessageIdsProvider.notifier).state = {};
      },
      onDeleteForMe: () async {
        await ref
            .read(chatControllerProvider)
            .deleteMessagesForMe(
              roomId: widget.roomId,
              messageIds: ids.toList(),
            );
        ref.read(chatSelectedMessageIdsProvider.notifier).state = {};
      },
    );
  }

  GlobalKey _keyForMessage(String messageId) {
    return _messageKeys.putIfAbsent(messageId, GlobalKey.new);
  }

  bool _shouldShowAvatarAtGroupedIndex(
    List<dynamic> grouped,
    int index,
    ChatMessage message,
  ) {
    if (index <= 0) return true;
    final newerItem = grouped[index - 1];
    if (newerItem is! ChatMessage) return true;

    final messageDate = DateTime(
      message.timestamp.year,
      message.timestamp.month,
      message.timestamp.day,
    );
    final newerDate = DateTime(
      newerItem.timestamp.year,
      newerItem.timestamp.month,
      newerItem.timestamp.day,
    );
    return newerItem.senderId != message.senderId || newerDate != messageDate;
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
        duration: AppAnimations.medium,
        curve: Curves.easeOutCubic,
        alignment: 0.45,
      );
    });
  }

  void _scrollToMessage(String targetId) {
    final key = _messageKeys[targetId];
    if (key != null && key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: AppAnimations.medium,
        curve: Curves.easeOutCubic,
        alignment: 0.5,
      );
      setState(() {
        _highlightedMessageId = targetId;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _highlightedMessageId == targetId) {
          setState(() {
            _highlightedMessageId = null;
          });
        }
      });
    } else {
      final messages =
          ref.read(chatMessagesProvider(widget.roomId)).value ?? [];
      final query = _searchController.text.trim().toLowerCase();
      final filtered = query.isEmpty
          ? messages
          : messages
                .where((m) => m.text.toLowerCase().contains(query))
                .toList();
      final index = filtered.indexWhere((m) => m.id == targetId);
      if (index != -1 && _scrollController.hasClients) {
        final estimatedOffset = (index * 75.0).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController
            .animateTo(
              estimatedOffset,
              duration: AppAnimations.medium,
              curve: Curves.easeOutCubic,
            )
            .then((_) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final postKey = _messageKeys[targetId];
                if (postKey != null && postKey.currentContext != null) {
                  Scrollable.ensureVisible(
                    postKey.currentContext!,
                    duration: AppAnimations.fast,
                    curve: Curves.easeOutCubic,
                    alignment: 0.5,
                  );
                }
                if (mounted) {
                  setState(() {
                    _highlightedMessageId = targetId;
                  });
                  Future.delayed(const Duration(seconds: 2), () {
                    if (mounted && _highlightedMessageId == targetId) {
                      setState(() {
                        _highlightedMessageId = null;
                      });
                    }
                  });
                }
              });
            });
      } else {
        final t = AppLocalizations.of(context)!;
        SleraToast.info(context, t.chatMessageNotFound);
      }
    }
  }

  List<dynamic> _groupMessages(List<ChatMessage> messages) {
    if (messages.isEmpty) return const [];

    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dayKey = now.year * 10000 + now.month * 100 + now.day;

    var canReuse =
        _cachedGroupedLocale == locale &&
        _cachedGroupedDayKey == dayKey &&
        _cachedGroupedSource.length == messages.length;
    if (canReuse && !identical(_cachedGroupedSource, messages)) {
      for (int i = 0; i < messages.length; i++) {
        if (!identical(_cachedGroupedSource[i], messages[i])) {
          canReuse = false;
          break;
        }
      }
    }
    if (canReuse) {
      return _cachedGroupedMessages;
    }

    final t = AppLocalizations.of(context)!;
    final yesterday = today.subtract(const Duration(days: 1));
    final dateFormat = DateFormat.yMMMMd();
    final List<dynamic> grouped = [];

    String formatDate(DateTime date) {
      if (date == today) return t.today;
      if (date == yesterday) return t.yesterday;
      return dateFormat.format(date);
    }

    for (int i = 0; i < messages.length; i++) {
      final message = messages[i];
      grouped.add(message);

      final currentMsgDate = DateTime(
        message.timestamp.year,
        message.timestamp.month,
        message.timestamp.day,
      );

      if (i == messages.length - 1) {
        grouped.add(formatDate(currentMsgDate));
      } else {
        final nextMsg = messages[i + 1];
        final nextMsgDate = DateTime(
          nextMsg.timestamp.year,
          nextMsg.timestamp.month,
          nextMsg.timestamp.day,
        );

        if (currentMsgDate != nextMsgDate) {
          grouped.add(formatDate(currentMsgDate));
        }
      }
    }

    _cachedGroupedSource = messages;
    _cachedGroupedLocale = locale;
    _cachedGroupedDayKey = dayKey;
    _cachedGroupedMessages = grouped;
    return grouped;
  }

  void _showRecipePicker() {
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show<void>(
      context: context,
      title: t.chatChooseRecipeToSend,
      useNavbarPadding: true,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Consumer(
          builder: (context, ref, child) {
            final userId = ref.watch(currentUserIdProvider);
            if (userId == null) return const SizedBox.shrink();

            final recipesAsync = ref.watch(userRecipesProvider(userId));

            return recipesAsync.when(
              data: (recipes) {
                if (recipes.isEmpty) {
                  return AppEmptyState.empty(
                    iconPair: AppIcons.recipes,
                    title: t.noRecipesFound,
                    compact: true,
                  );
                }
                return ListView.builder(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  itemCount: recipes.length,
                  itemBuilder: (context, index) {
                    final recipe = recipes[index];
                    return SleraListTile(
                      leading: RecipeImage(
                        url: recipe.mainImageUrl,
                        borderRadius: AppRadius.xsRadius,
                        width: 44,
                        height: 44,
                      ),
                      title: recipe.title,
                      subtitle:
                          '${recipe.servings} servings • ${recipe.ingredients.length} ingredients',
                      onTap: () {
                        Navigator.pop(context);
                        ref
                            .read(chatControllerProvider)
                            .sendRecipe(roomId: widget.roomId, recipe: recipe);
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (e, _) => AppEmptyState.error(
                title: e.toString(),
                compact: true,
              ),
            );
          },
        ),
      ),
    );
  }

  void _showShoppingListPicker() {
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show<void>(
      context: context,
      title: t.chatSharedShoppingList,
      useNavbarPadding: true,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Consumer(
          builder: (context, ref, child) {
            final ext = AppThemeExtension.of(context);
            final itemsAsync = ref.watch(shoppingListProvider);

            return itemsAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return AppEmptyState.empty(
                    iconPair: AppIcons.shopping,
                    title: t.chatEmptyShoppingList,
                    compact: true,
                  );
                }
                return Column(
                  children: [
                    if (items.length > 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: SleraButton.filled(
                          size: SleraButtonSize.small,
                          width: double.infinity,
                          icon: const AppIcon(
                            AppIcons.addToCart,
                            size: AppIconSize.inline,
                            color: AppColors.textOnPrimary,
                          ),
                          label: t.chatShoppingShareAll(items.length),
                          onPressed: () {
                            Navigator.pop(context);
                            final allFormatted = items.map((i) {
                              final unit = i.quantityUnit.trim();
                              final name = i.name.trim();
                              final qty = i.quantity;
                              final qtyUnit =
                                  unit.isNotEmpty &&
                                      !name.toLowerCase().startsWith(
                                        unit.toLowerCase(),
                                      )
                                  ? '$qty $unit'
                                  : qty.toString();
                              return '$qtyUnit - $name';
                            }).toList();

                            ref
                                .read(chatControllerProvider)
                                .shareShoppingList(
                                  roomId: widget.roomId,
                                  title: 'Shopping List',
                                  items: allFormatted,
                                );
                          },
                        ),
                      ),
                    Expanded(
                      child: ListView.builder(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final unit = item.quantityUnit.trim();
                          final name = item.name.trim();
                          final qtyStr =
                              unit.isNotEmpty &&
                                  !name.toLowerCase().startsWith(
                                    unit.toLowerCase(),
                                  )
                              ? '${item.quantity} $unit'
                              : item.quantity.toString();
                          return SleraListTile(
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: ext.successBg,
                              child: AppIcon(
                                AppIcons.shopping,
                                selected: true,
                                color: ext.successText,
                                size: AppIconSize.inline,
                              ),
                            ),
                            title: item.name,
                            subtitle: qtyStr,
                            trailing: AppIcon(
                              AppIcons.externalLink,
                              size: AppIconSize.inline,
                              color: ext.textTertiary,
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              ref
                                  .read(chatControllerProvider)
                                  .shareShoppingList(
                                    roomId: widget.roomId,
                                    title: item.name,
                                    items: ['$qtyStr - ${item.name}'],
                                  );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (e, _) => AppEmptyState.error(
                title: e.toString(),
                compact: true,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _sendVoiceNote(VoiceRecordingResult result) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final optId = 'temp_vn_${DateTime.now().millisecondsSinceEpoch}';
    final optimisticMsg = ChatMessage(
      id: optId,
      senderId: user.id,
      text: 'Voice message',
      timestamp: DateTime.now(),
      isSending: true,
      type: 'voice',
      audioUrl: result.path,
      audioDurationSeconds: result.durationSeconds,
      voiceAmplitudes: result.waveform,
      isViewOnce: result.isViewOnce,
      ephemeralSeconds: result.ephemeralSeconds,
    );
    ref
        .read(sendingMessageIdsProvider.notifier)
        .update((state) => {...state, optId});
    ref
        .read(optimisticMessagesProvider(widget.roomId).notifier)
        .update((list) => [optimisticMsg, ...list]);

    setState(() {
      _isRecordingVoice = false;
      _isUploadingAttachment = true;
    });

    try {
      final url = await ref
          .read(storageServiceProvider)
          .uploadChatAudio(
            userId: user.id,
            roomId: widget.roomId,
            bytes: result.bytes,
          );

      await ref
          .read(chatControllerProvider)
          .sendMessage(
            roomId: widget.roomId,
            text: 'Voice message',
            type: 'voice',
            audioUrl: url,
            audioDurationSeconds: result.durationSeconds,
            voiceAmplitudes: result.waveform,
            isViewOnce: result.isViewOnce,
            ephemeralSeconds: result.ephemeralSeconds,
            existingOptimisticId: optId,
          );
    } catch (_) {
      if (!mounted) return;
      SleraToast.error(
        context,
        AppLocalizations.of(context)!.failedToSendVoiceNote,
      );
    } finally {
      ref
          .read(optimisticMessagesProvider(widget.roomId).notifier)
          .update((list) => list.where((m) => m.id != optId).toList());
      ref
          .read(sendingMessageIdsProvider.notifier)
          .update((state) => {...state}..remove(optId));
      if (mounted) setState(() => _isUploadingAttachment = false);
    }
  }
}

Future<void> _openImageEditorForMessage(
  BuildContext context,
  WidgetRef ref,
  String roomId,
  ChatMessage message,
) async {
  final imageUrl = message.imageUrl;
  if (imageUrl == null || imageUrl.isEmpty) return;

  try {
    final tempDir = await getTemporaryDirectory();
    final tempPath =
        '${tempDir.path}/edit_source_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final request = await HttpClient().getUrl(Uri.parse(imageUrl));
    final response = await request.close();
    final bytes = await consolidateHttpClientResponseBytes(response);
    final file = File(tempPath);
    await file.writeAsBytes(bytes);

    if (!context.mounted) return;

    final result = await Navigator.of(context).push<EditedImageResult>(
      MaterialPageRoute(
        builder: (_) => ChatImageEditorPage(imageFile: file, isSentImage: true),
      ),
    );

    if (result != null && context.mounted) {
      final user = ref.read(authStateProvider).value;
      if (user == null) return;
      final url = await ref
          .read(storageServiceProvider)
          .uploadChatImage(
            userId: user.id,
            roomId: roomId,
            filePath: result.filePath,
          );
      await ref
          .read(chatControllerProvider)
          .sendMessage(
            roomId: roomId,
            text: 'Edited Photo',
            type: 'image',
            imageUrl: url,
            isViewOnce: result.isViewOnce,
            ephemeralSeconds: result.ephemeralSeconds,
          );
    }
  } catch (e) {
    if (context.mounted) {
      SleraToast.error(
        context,
        AppLocalizations.of(context)!.failedToLoadImageForEditing(e.toString()),
      );
    }
  }
}

class _DateSection extends StatelessWidget {
  const _DateSection({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: ext.surfaceAltColor,
            borderRadius: AppRadius.pillRadius,
          ),
          child: Text(
            label,
            style: AppTypography.caption2Emphasized.copyWith(
              color: ext.textSecondary,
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
    this.isSharingRestricted = false,
    this.avatarUrl,
    this.onReply,
    this.onEdit,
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
  final bool isSharingRestricted;
  final String? avatarUrl;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final void Function(String)? onReplyTap;

  @override
  ConsumerState<_ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends ConsumerState<_ChatBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _highlightController;
  double _dragOffset = 0.0;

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
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;
    if (widget.message.isSystemMessage || widget.message.type == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.base,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: ext.surfaceAltColor,
              borderRadius: AppRadius.pillRadius,
            ),
            child: Text(
              widget.message.text,
              textAlign: TextAlign.center,
              style: AppTypography.caption1Emphasized.copyWith(
                color: ext.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    final isSending =
        widget.message.isSending ||
        ref.watch(sendingMessageIdsProvider).contains(widget.message.id);
    final isRecipe = widget.message.type == 'recipe';
    final isCall = widget.message.type == 'call';
    final isVoice =
        widget.message.type == 'voice' || widget.message.audioUrl != null;
    final isMediaGroup =
        widget.message.type == 'media_group' ||
        widget.message.mediaUrls.length > 1;
    final isSingleMedia =
        widget.message.type == 'image' || widget.message.type == 'video';
    final isMediaOnly =
        (isSingleMedia || isMediaGroup) &&
        widget.message.text.trim().isEmpty &&
        widget.message.replyToId == null &&
        !(widget.message.isViewOnce || widget.message.ephemeralSeconds != null);

    final emojiOnlyCount =
        ((widget.message.type == 'text' || widget.message.type.isEmpty) &&
            widget.message.imageUrl == null &&
            widget.message.videoUrl == null &&
            widget.message.mediaUrls.isEmpty &&
            widget.message.audioUrl == null &&
            widget.message.replyToId == null)
        ? _countEmojiOnlyClusters(widget.message.text)
        : 0;

    // Regular text chat is strictly plain text (not 1-5 standalone emojis) without rich cards or attachments
    final isRegularText =
        (widget.message.type == 'text' || widget.message.type.isEmpty) &&
        emojiOnlyCount == 0 &&
        widget.message.imageUrl == null &&
        widget.message.videoUrl == null &&
        widget.message.mediaUrls.isEmpty &&
        widget.message.audioUrl == null;

    final isUnencapsulated = !isRegularText;

    return AnimatedBuilder(
      animation: _highlightController,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          color: widget.isSelected
              ? AppColors.primary.withValues(
                  alpha: isDark ? 0.22 : 0.12,
                )
              : AppColors.primary.withValues(
                  alpha: 0.25 * _highlightController.value,
                ),
          padding: EdgeInsets.symmetric(
            horizontal: SleraBreakpoints.contentSidePaddingForWidth(
              MediaQuery.sizeOf(context).width,
            ),
            vertical: 2,
          ),
          child: child,
        );
      },
      child: GestureDetector(
        onHorizontalDragUpdate: (details) {
          if (widget.selectionMode) return;
          final dx = details.primaryDelta ?? 0;
          if (widget.isMe ? dx < 0 : dx > 0) {
            setState(() {
              _dragOffset = (_dragOffset + dx.abs()).clamp(0.0, 50.0);
            });
          }
        },
        onHorizontalDragEnd: (details) {
          if (_dragOffset >= 35 && widget.onReply != null) {
            HapticFeedback.lightImpact();
            widget.onReply!();
          }
          setState(() => _dragOffset = 0.0);
        },
        child: Stack(
          alignment: widget.isMe ? Alignment.centerRight : Alignment.centerLeft,
          children: [
            // Slide-in Reply Indicator Icon
            if (_dragOffset > 10)
              Positioned(
                left: widget.isMe ? null : AppSpacing.sm,
                right: widget.isMe ? AppSpacing.sm : null,
                child: Opacity(
                  opacity: (_dragOffset / 35.0).clamp(0.0, 1.0),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: ext.tonalBg,
                      shape: BoxShape.circle,
                    ),
                    child: AppIcon.svg(
                      SleraIcons.reply,
                      size: AppIconSize.inline,
                      color: ext.primaryText,
                    ),
                  ),
                ),
              ),

            // Translating Chat Bubble
            Transform.translate(
              offset: Offset(widget.isMe ? -_dragOffset : _dragOffset, 0),
              child: InkWell(
                onTap: widget.selectionMode
                    ? () => _toggleSelection(ref)
                    : null,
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
                      const SizedBox(width: AppSpacing.xs),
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
                                    RouteNames.userProfilePath(
                                      widget.message.senderId,
                                    ),
                                  );
                                },
                              )
                            : null,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Flexible(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: chatBubbleMaxWidthForWidth(
                            MediaQuery.sizeOf(context).width,
                          ),
                        ),
                        child: GestureDetector(
                          onTap: widget.selectionMode
                              ? () => _toggleSelection(ref)
                              : () => _showQuickReactionModal(context, ref),
                          onLongPress: widget.selectionMode
                              ? null
                              : () {
                                  HapticFeedback.mediumImpact();
                                  _showMessageActions(context, ref);
                                },
                          child: Container(
                            padding: isUnencapsulated
                                ? EdgeInsets.zero
                                : const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.base,
                                    vertical: AppSpacing.sm + 2,
                                  ),
                            decoration: BoxDecoration(
                              color: isUnencapsulated
                                  ? AppColors.transparent
                                  : (widget.isMe
                                        ? (isDark
                                              ? AppColors.primaryDarker
                                              : AppColors.primarySurface)
                                        : ext.surfaceAltColor),
                              borderRadius: isUnencapsulated
                                  ? AppRadius.lgRadius
                                  : BorderRadius.only(
                                      topLeft: const Radius.circular(
                                        AppRadius.lg,
                                      ),
                                      topRight: const Radius.circular(
                                        AppRadius.lg,
                                      ),
                                      bottomLeft: widget.isMe
                                          ? const Radius.circular(AppRadius.lg)
                                          : const Radius.circular(AppRadius.xs),
                                      bottomRight: widget.isMe
                                          ? const Radius.circular(AppRadius.xs)
                                          : const Radius.circular(AppRadius.lg),
                                    ),
                              border: Border.all(
                                color: widget.isSelected
                                    ? AppColors.primary
                                    : (isUnencapsulated
                                          ? AppColors.transparent
                                          : ext.borderHairline),
                                width: widget.isSelected
                                    ? 1.5
                                    : (isUnencapsulated ? 0 : 0.5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.message.replyToId != null) ...[
                                  QuoteBlock(
                                    replyToSenderName:
                                        widget.message.replyToSenderName,
                                    replyToText: widget.message.replyToText,
                                    replyToImageUrl: () {
                                      if (widget.message.replyToId == null) {
                                        return null;
                                      }
                                      final msgs = ref
                                          .watch(
                                            chatMessagesProvider(widget.roomId),
                                          )
                                          .value;
                                      if (msgs == null) {
                                        return null;
                                      }
                                      final found = msgs
                                          .cast<ChatMessage?>()
                                          .firstWhere(
                                            (m) =>
                                                m?.id ==
                                                widget.message.replyToId,
                                            orElse: () => null,
                                          );
                                      return found?.previewImageUrl;
                                    }(),
                                    onTap: () {
                                      if (widget.onReplyTap != null &&
                                          widget.message.replyToId != null) {
                                        widget.onReplyTap!(
                                          widget.message.replyToId!,
                                        );
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 6),
                                ],
                                if (widget.message.isPinned)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.xs,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AppIcon.svg(
                                          SleraIcons.pinFill,
                                          size: AppIconSize.micro,
                                          color: ext.primaryText,
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        Text(
                                          t.pinnedLabel,
                                          style: AppTypography.caption2Emphasized
                                              .copyWith(color: ext.primaryText),
                                        ),
                                      ],
                                    ),
                                  ),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    if (isCall ||
                                        isRecipe ||
                                        isMediaOnly ||
                                        isVoice) {
                                      return _MessageBody(
                                        message: widget.message,
                                        roomId: widget.roomId,
                                        isMediaFullBleed: isMediaOnly,
                                        floatingMeta: (isMediaOnly || isVoice)
                                            ? _MessageMeta(
                                                time: _formatTime(
                                                  widget.message.timestamp,
                                                ),
                                                isMe: widget.isMe,
                                                isRead: widget.message.isRead,
                                                isSending: isSending,
                                                isEdited:
                                                    widget.message.isEdited,
                                                forceWhiteText: isMediaOnly,
                                                forceNeutralText: isVoice,
                                              )
                                            : null,
                                      );
                                    }

                                    if (!isRegularText) {
                                      return Column(
                                        crossAxisAlignment: widget.isMe
                                            ? CrossAxisAlignment.end
                                            : CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _MessageBody(
                                            message: widget.message,
                                            roomId: widget.roomId,
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          _MessageMeta(
                                            time: _formatTime(
                                              widget.message.timestamp,
                                            ),
                                            isMe: widget.isMe,
                                            isRead: widget.message.isRead,
                                            isSending: isSending,
                                            isEdited: widget.message.isEdited,
                                            forceNeutralText: true,
                                          ),
                                        ],
                                      );
                                    }

                                    return Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Flexible(
                                          child: _MessageBody(
                                            message: widget.message,
                                            roomId: widget.roomId,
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
                                    );
                                  },
                                ),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionsBar(BuildContext context, WidgetRef ref) {
    if (widget.message.reactions.isEmpty) return const SizedBox.shrink();

    final ext = AppThemeExtension.of(context);
    final currentUserId = ref.watch(currentUserIdProvider);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: widget.message.reactions.entries.map((entry) {
          final emoji = entry.key;
          final userIds = entry.value;
          if (userIds.isEmpty) return const SizedBox.shrink();
          final hasReacted =
              currentUserId != null && userIds.contains(currentUserId);

          return GestureDetector(
            onTap: () {
              ref
                  .read(chatControllerProvider)
                  .toggleReaction(
                    roomId: widget.roomId,
                    messageId: widget.message.id,
                    emoji: emoji,
                  );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: hasReacted ? ext.tonalBg : ext.surfaceAltColor,
                borderRadius: AppRadius.pillRadius,
                border: Border.all(
                  color: hasReacted ? ext.tonalBorder : ext.borderHairline,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: AppTypography.caption1),
                  const SizedBox(width: 2),
                  Text(
                    '${userIds.length}',
                    style: AppTypography.caption2Emphasized
                        .copyWith(
                          color: hasReacted
                              ? ext.primaryText
                              : ext.textSecondary,
                        )
                        .tabularFigures(),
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

  void _showQuickReactionModal(BuildContext context, WidgetRef ref) {
    HapticFeedback.lightImpact();
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUserId = ref.read(authStateProvider).value?.id;
    String? activeReaction;
    if (currentUserId != null) {
      for (final entry in widget.message.reactions.entries) {
        if (entry.value.contains(currentUserId)) {
          activeReaction = entry.key;
          break;
        }
      }
    }

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: AppColors.scrim.withValues(alpha: 0.25),
      builder: (ctx) => Center(
        child: Material(
          color: AppColors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(ctx).width - AppSpacing.xl,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs + 2,
              ),
              decoration: BoxDecoration(
                color: ext.surfaceElevatedColor,
                borderRadius: AppRadius.pillRadius,
                border: Border.all(
                  color: ext.borderHairline,
                  width: 0.5,
                ),
                boxShadow: isDark
                    ? AppShadows.floatingNavDark
                    : AppShadows.floatingNav,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: ['❤️', '👍', '😂', '😮', '😢', '🙏', '🔥']
                            .map((emoji) {
                              final isSelected = activeReaction == emoji;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.of(ctx).pop();
                                  ref
                                      .read(chatControllerProvider)
                                      .toggleReaction(
                                        roomId: widget.roomId,
                                        messageId: widget.message.id,
                                        emoji: emoji,
                                      );
                                },
                                child: Container(
                                  decoration: isSelected
                                      ? BoxDecoration(
                                          color: ext.tonalBg,
                                          borderRadius: AppRadius.mdRadius,
                                          border: Border.all(
                                            color: AppColors.primary,
                                            width: 1.5,
                                          ),
                                        )
                                      : null,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    emoji,
                                    style: AppTypography.title2,
                                  ),
                                ),
                              );
                            })
                            .toList(),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      HapticFeedback.lightImpact();
                      Navigator.of(ctx).pop();
                      final selectedEmoji = await ChatEmojiPickerSheet.show(
                        context,
                        activeEmoji: activeReaction,
                      );
                      if (selectedEmoji != null) {
                        ref
                            .read(chatControllerProvider)
                            .toggleReaction(
                              roomId: widget.roomId,
                              messageId: widget.message.id,
                              emoji: selectedEmoji,
                            );
                      }
                    },
                    child: Container(
                      margin: const EdgeInsets.only(left: AppSpacing.xs),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: ext.surfaceAltColor,
                        shape: BoxShape.circle,
                      ),
                      child: AppIcon(
                        AppIcons.add,
                        size: AppIconSize.control,
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveMessageMedia() async {
    try {
      SleraToast.loading(
        context,
        AppLocalizations.of(context)!.savingToGalleryWait,
      );

      final urls = <String>[];
      if (widget.message.mediaUrls.isNotEmpty) {
        urls.addAll(widget.message.mediaUrls);
      } else if (widget.message.imageUrl != null &&
          widget.message.imageUrl!.isNotEmpty) {
        urls.add(widget.message.imageUrl!);
      } else if (widget.message.videoUrl != null &&
          widget.message.videoUrl!.isNotEmpty) {
        urls.add(widget.message.videoUrl!);
      }

      if (urls.isEmpty) return;

      final perm = await PhotoManager.requestPermissionExtend();
      if (!perm.isAuth && !perm.hasAccess) {
        if (mounted) {
          SleraToast.warning(
            context,
            AppLocalizations.of(context)!.storagePermissionDenied,
          );
        }
        return;
      }

      for (int i = 0; i < urls.length; i++) {
        final url = urls[i];
        final isVid =
            (i < widget.message.mediaTypes.length &&
                widget.message.mediaTypes[i] == 'video') ||
            url.endsWith('.mp4') ||
            url.endsWith('.mov') ||
            url.endsWith('.webm') ||
            widget.message.type == 'video';

        File? fileToSave;
        if (url.startsWith('http')) {
          final fileInfo = await DefaultCacheManager().getFileFromCache(url);
          fileToSave =
              fileInfo?.file ?? await DefaultCacheManager().getSingleFile(url);
        } else {
          fileToSave = File(url);
        }

        if (await fileToSave.exists()) {
          if (isVid) {
            await PhotoManager.editor.saveVideo(fileToSave);
          } else {
            await PhotoManager.editor.saveImageWithPath(
              fileToSave.path,
              title: 'slera_${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
            );
          }
        }
      }

      if (mounted) {
        SleraToast.success(
          context,
          AppLocalizations.of(context)!.savedToPhotos,
        );
      }
    } catch (e) {
      if (mounted) {
        SleraToast.error(
          context,
          AppLocalizations.of(context)!.failedToSaveMedia(e.toString()),
        );
      }
    }
  }

  Future<void> _copyMessageImage() async {
    final url =
        widget.message.imageUrl ??
        (widget.message.mediaUrls.isNotEmpty
            ? widget.message.mediaUrls.first
            : null);
    if (url == null) return;
    try {
      File? file;
      if (url.startsWith('http')) {
        file = await DefaultCacheManager().getSingleFile(url);
      } else {
        file = File(url);
      }
      if (await file.exists()) {
        ref.read(copiedChatImageProvider.notifier).state = file.path;
        await Clipboard.setData(ClipboardData(text: file.path));
      } else {
        ref.read(copiedChatImageProvider.notifier).state = url;
        await Clipboard.setData(ClipboardData(text: url));
      }
      if (mounted) {
        SleraToast.success(context, AppLocalizations.of(context)!.imageCopied);
      }
    } catch (_) {
      ref.read(copiedChatImageProvider.notifier).state = url;
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) {
        SleraToast.success(
          context,
          AppLocalizations.of(context)!.imageLinkCopied,
        );
      }
    }
  }

  Future<void> _shareMessageMedia() async {
    try {
      final urls = <String>[];
      if (widget.message.mediaUrls.isNotEmpty) {
        urls.addAll(widget.message.mediaUrls);
      } else if (widget.message.imageUrl != null &&
          widget.message.imageUrl!.isNotEmpty) {
        urls.add(widget.message.imageUrl!);
      } else if (widget.message.videoUrl != null &&
          widget.message.videoUrl!.isNotEmpty) {
        urls.add(widget.message.videoUrl!);
      }

      final files = <XFile>[];
      for (final u in urls) {
        File? f;
        if (u.startsWith('http')) {
          final fileInfo = await DefaultCacheManager().getFileFromCache(u);
          f = fileInfo?.file ?? await DefaultCacheManager().getSingleFile(u);
        } else {
          f = File(u);
        }
        if (await f.exists()) {
          files.add(XFile(f.path));
        }
      }

      if (files.isNotEmpty) {
        await SharePlus.instance.share(
          ShareParams(
            files: files,
            subject: widget.message.text.isNotEmpty
                ? widget.message.text
                : 'Shared Media',
          ),
        );
      } else if (urls.isNotEmpty) {
        await SharePlus.instance.share(
          ShareParams(
            text: urls.join('\n'),
            subject: widget.message.text.isNotEmpty
                ? widget.message.text
                : 'Shared Media',
          ),
        );
      }
    } catch (_) {
      if (widget.message.imageUrl != null) {
        SharePlus.instance.share(ShareParams(text: widget.message.imageUrl!));
      }
    }
  }

  void _forwardMessage() {
    ForwardChatPickerSheet.show(
      context,
      payload: ForwardingPayload(
        text: widget.message.text,
        type: widget.message.type,
        imageUrl:
            widget.message.imageUrl ??
            (widget.message.mediaUrls.isNotEmpty
                ? widget.message.mediaUrls.first
                : null),
        mediaUrls: widget.message.mediaUrls,
        previewTitle: widget.message.type == 'image'
            ? 'Photo'
            : (widget.message.type == 'video'
                  ? 'Video'
                  : (widget.message.type == 'media_group'
                        ? 'Photos (${widget.message.mediaUrls.length})'
                        : 'Message')),
        previewSubtitle: widget.message.text.isNotEmpty
            ? widget.message.text
            : null,
        previewImageUrl:
            widget.message.imageUrl ??
            (widget.message.mediaUrls.isNotEmpty
                ? widget.message.mediaUrls.first
                : null),
      ),
    );
  }

  void _showMessageActions(BuildContext context, WidgetRef ref) {
    HapticFeedback.mediumImpact();
    final t = AppLocalizations.of(context)!;
    final isPinned = widget.message.isPinned;
    final isMedia =
        widget.message.type == 'image' ||
        widget.message.type == 'video' ||
        widget.message.type == 'media_group' ||
        widget.message.imageUrl != null ||
        widget.message.videoUrl != null ||
        widget.message.mediaUrls.isNotEmpty;
    final isVideo =
        widget.message.type == 'video' ||
        (widget.message.videoUrl != null &&
            widget.message.videoUrl!.isNotEmpty);

    _ElevatedMessageActionModal.show(
      context,
      message: widget.message,
      roomId: widget.roomId,
      isMe: widget.isMe,
      isSharingRestricted: widget.isSharingRestricted,
      onReply: () {
        if (widget.onReply != null) widget.onReply!();
      },
      onEdit: (widget.isMe && widget.message.type == 'text')
          ? () {
              if (widget.onEdit != null) {
                widget.onEdit!();
              } else {
                _showEditDialog(context, ref);
              }
            }
          : null,
      onEditImage:
          (widget.message.type == 'image' &&
              widget.message.imageUrl != null &&
              widget.message.imageUrl!.isNotEmpty)
          ? () => _openImageEditorForMessage(
              context,
              ref,
              widget.roomId,
              widget.message,
            )
          : null,
      onPin: () {
        if (isPinned) {
          ref
              .read(chatControllerProvider)
              .unpinMessageById(
                roomId: widget.roomId,
                messageId: widget.message.id,
              );
        } else {
          ref
              .read(chatControllerProvider)
              .pinMessage(
                roomId: widget.roomId,
                messageId: widget.message.id,
                text: widget.message.text,
              );
        }
      },
      onCopy: () async {
        final textToCopy = widget.message.text.isNotEmpty
            ? widget.message.text
            : widget.message.previewSnippet;
        await Clipboard.setData(ClipboardData(text: textToCopy));
        if (context.mounted) {
          SleraToast.success(context, t.messageCopied);
        }
      },
      onCopyImage: (isMedia && !isVideo) ? _copyMessageImage : null,
      onSave: isMedia ? _saveMessageMedia : null,
      onForward: _forwardMessage,
      onShare: isMedia ? _shareMessageMedia : null,
      onSelect: () => _toggleSelection(ref),
      onDeleteForMe: () {
        ref
            .read(chatControllerProvider)
            .hideMessageForUser(
              roomId: widget.roomId,
              messageId: widget.message.id,
            );
      },
      onDeleteForEveryone: widget.isMe
          ? () => ref
                .read(chatControllerProvider)
                .deleteMessageForEveryone(
                  roomId: widget.roomId,
                  messageId: widget.message.id,
                )
          : null,
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: widget.message.text);
    AdaptiveDialog.show(
      context,
      title: t.chatEdit,
      contentWidget: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(hintText: t.chatEdit),
      ),
      actions: [
        AdaptiveDialogAction(
          child: Text(t.cancel),
          onPressed: () => Navigator.pop(context),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          child: Text(t.save),
          onPressed: () {
            final newText = controller.text.trim();
            if (newText.isNotEmpty && newText != widget.message.text) {
              ref
                  .read(chatControllerProvider)
                  .editMessage(
                    roomId: widget.roomId,
                    messageId: widget.message.id,
                    newText: newText,
                  );
            }
            Navigator.pop(context);
          },
        ),
      ],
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
    this.forceWhiteText = false,
    this.forceNeutralText = false,
  });

  final String time;
  final bool isMe;
  final bool isRead;
  final bool isSending;
  final bool isEdited;
  final bool forceWhiteText;
  final bool forceNeutralText;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;

    final Color muted;
    if (forceWhiteText) {
      muted = AppColors.textOnDark.withValues(alpha: 0.85);
    } else if (forceNeutralText) {
      muted = ext.textSecondary;
    } else if (isMe) {
      muted = isDark
          ? AppColors.textPrimaryDark.withValues(alpha: 0.78)
          : AppColors.textPrimary.withValues(alpha: 0.72);
    } else {
      muted = ext.textSecondary;
    }

    final checkColor = isRead
        ? (forceWhiteText ? AppColors.textOnDark : ext.primaryText)
        : muted;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isEdited) ...[
          Text(
            '${t.messageEdited} ',
            style: AppTypography.caption2.copyWith(
              fontSize: 10,
              fontStyle: FontStyle.italic,
              color: muted,
            ),
          ),
        ],
        Text(
          time,
          style: AppTypography.caption2
              .copyWith(fontSize: 10, color: muted)
              .tabularFigures(),
        ),
        if (isMe) ...[
          const SizedBox(width: AppSpacing.xs),
          AppIcon.svg(
            isSending
                ? SleraIcons.clock_expiry
                : (isRead
                      ? SleraIcons.checkmark_circleFill
                      : SleraIcons.checkmark),
            size: AppIconSize.micro,
            color: checkColor,
          ),
        ],
      ],
    );
  }
}

/// Counts standalone Unicode emoji grapheme clusters (1..5) if the message text
/// contains only emojis and whitespace. Returns 0 if empty, >5 emojis, or contains regular text.
int _countEmojiOnlyClusters(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;

  var count = 0;
  for (final cluster in trimmed.characters) {
    if (cluster.trim().isEmpty) continue;
    if (!_isEmojiGraphemeCluster(cluster)) {
      return 0;
    }
    count++;
    if (count > 5) return 0;
  }
  return count;
}

bool _isEmojiGraphemeCluster(String cluster) {
  final runes = cluster.runes.toList();
  if (runes.isEmpty) return false;

  // Keycap emoji (e.g. 1️⃣)
  if (runes.contains(0x20E3)) return true;

  var hasEmojiRune = false;
  for (final r in runes) {
    // Reject ASCII letters/digits/punctuation unless part of keycap
    if (r >= 0x0021 && r <= 0x007E) {
      return false;
    }
    if ((r >= 0x1F000 && r <= 0x1FAFF) ||
        (r >= 0x2600 && r <= 0x27BF) ||
        (r >= 0x2300 && r <= 0x23FF) ||
        (r >= 0x2B50 && r <= 0x2B55) ||
        r == 0x203C ||
        r == 0x2049 ||
        r == 0x2122 ||
        r == 0x2139 ||
        (r >= 0x2194 && r <= 0x21AA) ||
        (r >= 0x25AA && r <= 0x25FE) ||
        r == 0x3030 ||
        r == 0x303D ||
        r == 0x3297 ||
        r == 0x3299) {
      hasEmojiRune = true;
    }
  }
  return hasEmojiRune;
}

void _openRoomMediaViewer(
  BuildContext context,
  WidgetRef ref, {
  required String roomId,
  required ChatMessage message,
  required String targetUrl,
  bool isVideo = false,
}) {
  final messagesAsync = ref.read(chatMessagesProvider(roomId));
  final messages = messagesAsync.value ?? [message];
  final roomStreamAsync = ref.read(singleChatRoomStreamProvider(roomId));
  final room = roomStreamAsync.value;
  final currentUser = ref.read(authStateProvider).value;

  final chronological = messages.reversed.toList();
  final items = <ChatMediaItem>[];

  for (final m in chronological) {
    if (m.isViewOnce || m.ephemeralSeconds != null) continue;

    final sender =
        room?.participantNames[m.senderId] ??
        (m.senderId == currentUser?.id ? 'You' : null);
    final isMe = m.senderId == currentUser?.id;

    if (m.type == 'media_group' || m.mediaUrls.length > 1) {
      for (int i = 0; i < m.mediaUrls.length; i++) {
        final u = m.mediaUrls[i];
        final isVid =
            (i < m.mediaTypes.length && m.mediaTypes[i] == 'video') ||
            u.endsWith('.mp4') ||
            u.endsWith('.mov') ||
            u.endsWith('.webm');
        items.add(
          ChatMediaItem(
            url: u,
            thumbnailUrl: isVid ? m.videoThumbnailUrl : null,
            isVideo: isVid,
            caption: i == 0 && m.text.isNotEmpty ? m.text : null,
            senderName: sender,
            timestamp: m.timestamp,
            messageId: m.id,
            isMe: isMe,
            isPinned: m.isPinned,
          ),
        );
      }
    } else if (m.type == 'video' ||
        (m.videoUrl != null && m.videoUrl!.isNotEmpty)) {
      final vUrl = (m.videoUrl != null && m.videoUrl!.isNotEmpty)
          ? m.videoUrl!
          : (m.imageUrl ?? '');
      if (vUrl.isNotEmpty) {
        items.add(
          ChatMediaItem(
            url: vUrl,
            thumbnailUrl: m.videoThumbnailUrl ?? m.imageUrl,
            isVideo: true,
            caption: m.text.isNotEmpty ? m.text : null,
            senderName: sender,
            timestamp: m.timestamp,
            messageId: m.id,
            isMe: isMe,
            isPinned: m.isPinned,
          ),
        );
      }
    } else if (m.imageUrl != null && m.imageUrl!.isNotEmpty) {
      items.add(
        ChatMediaItem(
          url: m.imageUrl!,
          isVideo: false,
          caption: m.text.isNotEmpty ? m.text : null,
          senderName: sender,
          timestamp: m.timestamp,
          messageId: m.id,
          isMe: isMe,
          isPinned: m.isPinned,
        ),
      );
    }
  }

  final targetIdx = items.indexWhere((it) => it.url == targetUrl);
  final initialIndex = targetIdx != -1 ? targetIdx : 0;
  final resolvedItems = items.isNotEmpty
      ? items
      : [
          ChatMediaItem(
            url: targetUrl,
            isVideo: isVideo,
            caption: message.text.isNotEmpty ? message.text : null,
            senderName: room?.participantNames[message.senderId],
            timestamp: message.timestamp,
            messageId: message.id,
            isMe: message.senderId == currentUser?.id,
            isPinned: message.isPinned,
          ),
        ];

  MediaGalleryViewer.show(
    context,
    mediaItems: resolvedItems,
    initialIndex: initialIndex,
    isSharingRestricted: room?.isSharingRestricted ?? false,
    onReact: (index, emoji) {
      final item = resolvedItems[index];
      if (item.messageId != null) {
        ref
            .read(chatControllerProvider)
            .toggleReaction(
              roomId: roomId,
              messageId: item.messageId!,
              emoji: emoji,
            );
      }
    },
    onPinToggle: (index) {
      final item = resolvedItems[index];
      if (item.messageId != null) {
        if (item.isPinned) {
          ref
              .read(chatControllerProvider)
              .unpinMessageById(roomId: roomId, messageId: item.messageId!);
        } else {
          ref
              .read(chatControllerProvider)
              .pinMessage(
                roomId: roomId,
                messageId: item.messageId!,
                text: item.caption ?? 'Photo',
              );
        }
      }
    },
    onReply: (index) {
      final item = resolvedItems[index];
      final targetMsg = messages.firstWhere(
        (m) => m.id == item.messageId,
        orElse: () => message,
      );
      final caption = item.caption?.isNotEmpty == true
          ? item.caption!
          : (item.isVideo ? 'Video' : 'Photo');
      ref.read(chatReplyingMessageProvider.notifier).state = ChatMessage(
        id: targetMsg.id,
        senderId: targetMsg.senderId,
        text: caption,
        timestamp: targetMsg.timestamp,
        type: item.isVideo ? 'video' : 'image',
        imageUrl: item.url,
        videoUrl: item.isVideo ? item.url : null,
      );
    },
    onForward: (index) {
      final item = resolvedItems[index];
      ForwardChatPickerSheet.show(
        context,
        payload: ForwardingPayload(
          imageUrl: item.url,
          type: item.isVideo ? 'video' : 'image',
          previewTitle: item.caption?.isNotEmpty == true
              ? item.caption
              : (item.isVideo ? 'Video' : 'Photo'),
          previewSubtitle: item.senderName,
          previewImageUrl: item.url,
        ),
      );
    },
    onDeleteForMe: (index) {
      final item = resolvedItems[index];
      if (item.messageId != null) {
        ref
            .read(chatControllerProvider)
            .hideMessageForUser(roomId: roomId, messageId: item.messageId!);
      }
    },
    onDeleteForEveryone: (index) {
      final item = resolvedItems[index];
      if (item.messageId != null) {
        ref
            .read(chatControllerProvider)
            .deleteMessageForEveryone(
              roomId: roomId,
              messageId: item.messageId!,
            );
      }
    },
  );
}

class _MessageBody extends ConsumerWidget {
  const _MessageBody({
    required this.message,
    required this.roomId,
    this.isMediaFullBleed = false,
    this.floatingMeta,
  });

  final ChatMessage message;
  final String roomId;
  final bool isMediaFullBleed;
  final Widget? floatingMeta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final currentUserId = ref.watch(currentUserIdProvider);
    final isMe = message.senderId == currentUserId;
    final imageUrl = message.imageUrl;

    if (message.type == 'call') {
      return CallBubble(message: message, roomId: roomId, isCurrentUser: isMe);
    }

    if (message.type == 'voice' || message.audioUrl != null) {
      return VoiceNoteBubble(
        message: message,
        isCurrentUser: isMe,
        meta: floatingMeta,
      );
    }

    if (message.type == 'poll') {
      return PollBubble(message: message, roomId: roomId, isCurrentUser: isMe);
    }

    if (message.type == 'cooking_session') {
      return CookingSessionBubble(message: message, isCurrentUser: isMe);
    }

    if (message.type == 'location') {
      return LocationBubble(message: message, isCurrentUser: isMe);
    }

    if (message.type == 'pantry_item') {
      return PantryItemBubble(message: message, isCurrentUser: isMe);
    }

    if (message.type == 'checklist') {
      return ChecklistBubble(
        message: message,
        roomId: roomId,
        isCurrentUser: isMe,
      );
    }

    if (message.type == 'shopping_list') {
      return ShoppingListBubble(message: message, isCurrentUser: isMe);
    }

    if (message.type == 'video_post') {
      return BiteBubble(message: message, isCurrentUser: isMe);
    }

    if (message.type == 'history_item') {
      return HistoryItemBubble(message: message, isCurrentUser: isMe);
    }

    if (message.type == 'sticker') {
      final assetPath = message.imageUrl ?? '';
      final isNetwork =
          assetPath.startsWith('http://') || assetPath.startsWith('https://');
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: isMe
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            height: 150,
            child: isNetwork
                ? CachedNetworkImage(
                    imageUrl: assetPath,
                    fit: BoxFit.contain,
                    memCacheWidth: 360,
                    placeholder: (_, _) => _buildMediaPlaceholder(
                      width: 150,
                      height: 150,
                      theme: theme,
                    ),
                    errorWidget: (_, _, _) => _buildMediaError(
                      width: 150,
                      height: 150,
                      theme: theme,
                      context: context,
                    ),
                  )
                : (File(assetPath).existsSync()
                      ? Image.file(
                          File(assetPath),
                          fit: BoxFit.contain,
                          cacheWidth: 360,
                        )
                      : Image.asset(
                          assetPath,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => _buildMediaError(
                            width: 150,
                            height: 150,
                            theme: theme,
                            context: context,
                          ),
                        )),
          ),
          if (floatingMeta != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: floatingMeta!,
            ),
        ],
      );
    }

    if (message.type == 'gif') {
      final gifUrl = message.imageUrl ?? '';
      return GestureDetector(
        onTap: () {
          _openRoomMediaViewer(
            context,
            ref,
            roomId: roomId,
            message: message,
            targetUrl: gifUrl,
          );
        },
        child: ClipRRect(
          borderRadius: AppRadius.lgRadius,
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              _buildChatMediaImage(
                imageUrl: gifUrl,
                width: 240,
                height: 180,
                fit: BoxFit.cover,
                theme: theme,
              ),
              Positioned(
                left: AppSpacing.sm,
                top: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.overlayDark,
                    borderRadius: AppRadius.xsRadius,
                  ),
                  child: Text(
                    'GIF',
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: AppColors.textOnDark,
                      fontSize: 10,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              if (floatingMeta != null)
                Positioned(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.overlayMid,
                      borderRadius: AppRadius.pillRadius,
                    ),
                    child: floatingMeta!,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (message.type == 'recipe' && message.recipeId != null) {
      final recipeAsync = ref.watch(recipeStreamProvider(message.recipeId!));
      return recipeAsync.when(
        data: (recipe) {
          if (recipe == null) {
            return Text(
              message.recipeTitle ?? message.text,
              style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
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
          style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
        ),
      );
    }

    if (message.type == 'media_group' || message.mediaUrls.length > 1) {
      final isEphemeral =
          message.isViewOnce || message.ephemeralSeconds != null;
      final isOpenedByMe =
          currentUserId != null &&
          (message.openedByUserIds.contains(currentUserId) ||
              (isMe && message.isOpened));

      if (isEphemeral) {
        if (isOpenedByMe) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ext.surfaceAltColor,
              borderRadius: AppRadius.mdRadius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.checkCircle,
                  selected: true,
                  size: AppIconSize.inline,
                  color: ext.textTertiary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  message.isViewOnce ? 'Opened' : 'Expired',
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    EphemeralMediaViewerPage(roomId: roomId, message: message),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ext.tonalBg,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: ext.tonalBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: message.isViewOnce
                      ? const AppIcon(
                          AppIcons.viewfinder,
                          size: AppIconSize.inline,
                          color: AppColors.textOnPrimary,
                        )
                      : const AppIcon(
                          AppIcons.timer,
                          size: AppIconSize.inline,
                          color: AppColors.textOnPrimary,
                        ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.isViewOnce
                          ? 'Album (${message.mediaUrls.length} items)'
                          : 'Album (${message.mediaUrls.length} items, ${message.ephemeralSeconds}s)',
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.tapToView,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }

      return _MediaGroupCollage(
        mediaUrls: message.mediaUrls,
        mediaTypes: message.mediaTypes,
        text: message.text,
        isMediaFullBleed: isMediaFullBleed,
        floatingMeta: floatingMeta,
        onTap: (idx) {
          final url = idx < message.mediaUrls.length
              ? message.mediaUrls[idx]
              : message.mediaUrls.first;
          _openRoomMediaViewer(
            context,
            ref,
            roomId: roomId,
            message: message,
            targetUrl: url,
          );
        },
      );
    }

    if (message.type == 'image' && imageUrl != null && imageUrl.isNotEmpty) {
      final isEphemeral =
          message.isViewOnce || message.ephemeralSeconds != null;
      final isOpenedByMe =
          currentUserId != null &&
          (message.openedByUserIds.contains(currentUserId) ||
              (isMe && message.isOpened));

      if (isEphemeral) {
        if (isOpenedByMe) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ext.surfaceAltColor,
              borderRadius: AppRadius.mdRadius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.checkCircle,
                  selected: true,
                  size: AppIconSize.inline,
                  color: ext.textTertiary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  message.isViewOnce ? 'Opened' : 'Expired',
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    EphemeralMediaViewerPage(roomId: roomId, message: message),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ext.tonalBg,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: ext.tonalBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: message.isViewOnce
                      ? const AppIcon(
                          AppIcons.viewfinder,
                          size: AppIconSize.inline,
                          color: AppColors.textOnPrimary,
                        )
                      : const AppIcon(
                          AppIcons.timer,
                          size: AppIconSize.inline,
                          color: AppColors.textOnPrimary,
                        ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.isViewOnce
                          ? t.viewOncePhoto
                          : '${t.editPhoto} (${message.ephemeralSeconds}s)',
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.chatPhotosAndVideos,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }

      if (isMediaFullBleed && floatingMeta != null) {
        return GestureDetector(
          onTap: () {
            _openRoomMediaViewer(
              context,
              ref,
              roomId: roomId,
              message: message,
              targetUrl: imageUrl,
            );
          },
          child: ClipRRect(
            borderRadius: AppRadius.lgRadius,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                _buildChatMediaImage(
                  imageUrl: imageUrl,
                  width: 250,
                  height: 190,
                  fit: BoxFit.cover,
                  theme: theme,
                ),
                Positioned(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.overlayMid,
                      borderRadius: AppRadius.pillRadius,
                    ),
                    child: floatingMeta!,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return GestureDetector(
        onTap: () {
          _openRoomMediaViewer(
            context,
            ref,
            roomId: roomId,
            message: message,
            targetUrl: imageUrl,
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: AppRadius.mdRadius,
              child: _buildChatMediaImage(
                imageUrl: imageUrl,
                width: 220,
                height: 160,
                fit: BoxFit.cover,
                theme: theme,
              ),
            ),
            if (message.text.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                message.text,
                style: AppTypography.subheadline.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (message.type == 'video' ||
        message.videoUrl != null ||
        (message.mediaTypes.isNotEmpty &&
            message.mediaTypes.first == 'video')) {
      return _VideoBubbleContent(
        message: message,
        roomId: roomId,
        isCurrentUser: isMe,
        isMediaFullBleed: isMediaFullBleed,
        floatingMeta: floatingMeta,
      );
    }

    if (message.replyToId == null) {
      final emojiOnlyCount = _countEmojiOnlyClusters(message.text);
      if (emojiOnlyCount > 0) {
        final double emojiSize = emojiOnlyCount == 1
            ? 52.0
            : (emojiOnlyCount <= 3 ? 38.0 : 30.0);
        return Text(
          message.text.trim(),
          style: TextStyle(fontSize: emojiSize, height: 1.15),
        );
      }
    }

    return Text(
      message.text,
      style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
    );
  }
}

class _VideoBubbleContent extends ConsumerWidget {
  const _VideoBubbleContent({
    required this.message,
    required this.roomId,
    required this.isCurrentUser,
    this.isMediaFullBleed = false,
    this.floatingMeta,
  });

  final ChatMessage message;
  final String roomId;
  final bool isCurrentUser;
  final bool isMediaFullBleed;
  final Widget? floatingMeta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final currentUserId = ref.watch(currentUserIdProvider);
    final videoUrl = message.videoUrl ?? message.imageUrl;
    final thumbUrl = message.videoThumbnailUrl ?? message.imageUrl;
    final hasLocal =
        message.localMediaFilePath != null &&
        File(message.localMediaFilePath!).existsSync();

    final isEphemeral = message.isViewOnce || message.ephemeralSeconds != null;
    final isOpenedByMe =
        currentUserId != null &&
        (message.openedByUserIds.contains(currentUserId) ||
            (isCurrentUser && message.isOpened));

    if (isEphemeral) {
      if (isOpenedByMe) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: ext.surfaceAltColor,
            borderRadius: AppRadius.mdRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                AppIcons.checkCircle,
                selected: true,
                size: AppIconSize.inline,
                color: ext.textTertiary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                message.isViewOnce ? t.viewOnce : t.chatMuted,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ],
          ),
        );
      }

      return GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  EphemeralMediaViewerPage(roomId: roomId, message: message),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: ext.tonalBg,
            borderRadius: AppRadius.mdRadius,
            border: Border.all(color: ext.tonalBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: message.isViewOnce
                    ? const AppIcon(
                        AppIcons.viewfinder,
                        size: AppIconSize.inline,
                        color: AppColors.textOnPrimary,
                      )
                    : const AppIcon(
                        AppIcons.timer,
                        size: AppIconSize.inline,
                        color: AppColors.textOnPrimary,
                      ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.isViewOnce
                        ? t.viewOnceVideo
                        : '${t.chatVideo} (${message.ephemeralSeconds}s)',
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.chatWatchBite,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        if (videoUrl != null && videoUrl.isNotEmpty) {
          _openRoomMediaViewer(
            context,
            ref,
            roomId: roomId,
            message: message,
            targetUrl: videoUrl,
            isVideo: true,
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: isMediaFullBleed
                ? AppRadius.lgRadius
                : AppRadius.mdRadius,
            child: Container(
              width: isMediaFullBleed ? 250 : 220,
              height: isMediaFullBleed ? 190 : 160,
              color: AppColors.surfaceDark,
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  if (thumbUrl != null && thumbUrl.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: thumbUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 720,
                      placeholder: (context, url) => const Center(
                        child: AppleLoadingIndicator(
                          size: 18,
                          color: AppColors.textOnDark,
                        ),
                      ),
                      errorWidget: (context, url, error) => const Center(
                        child: AppIcon(
                          AppIcons.video,
                          selected: true,
                          color: AppColors.textSecondaryDark,
                          size: 36,
                        ),
                      ),
                    )
                  else if (hasLocal)
                    Image.file(
                      File(message.localMediaFilePath!),
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                            child: AppIcon(
                              AppIcons.video,
                              selected: true,
                              color: AppColors.textSecondaryDark,
                              size: 36,
                            ),
                          ),
                    )
                  else
                    const Center(
                      child: AppIcon(
                        AppIcons.video,
                        selected: true,
                        color: AppColors.textSecondaryDark,
                        size: 36,
                      ),
                    ),

                  // Center Play Overlay
                  Center(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.overlayDark,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.borderDark,
                          width: 1.5,
                        ),
                      ),
                      child: const AppIcon(
                        AppIcons.play,
                        selected: true,
                        color: AppColors.textOnDark,
                        size: 22,
                      ),
                    ),
                  ),

                  // Duration badge if available
                  if (message.videoPostDurationSeconds != null ||
                      message.audioDurationSeconds != null)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.overlayDark,
                          borderRadius: AppRadius.xsRadius,
                        ),
                        child: Text(
                          '${((message.videoPostDurationSeconds ?? message.audioDurationSeconds ?? 0) ~/ 60)}:${((message.videoPostDurationSeconds ?? message.audioDurationSeconds ?? 0) % 60).toString().padLeft(2, '0')}',
                          style: AppTypography.caption2Emphasized
                              .copyWith(
                                color: AppColors.textOnDark,
                                fontSize: 10,
                              )
                              .tabularFigures(),
                        ),
                      ),
                    ),
                  // Floating timestamp pill if full bleed
                  if (floatingMeta != null)
                    Positioned(
                      right: AppSpacing.sm,
                      bottom: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.overlayMid,
                          borderRadius: AppRadius.pillRadius,
                        ),
                        child: floatingMeta!,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (message.text.isNotEmpty && message.text != 'Video') ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              message.text,
              style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}

class _MediaGroupCollage extends StatelessWidget {
  const _MediaGroupCollage({
    required this.mediaUrls,
    this.mediaTypes = const [],
    this.text,
    this.onTap,
    this.isMediaFullBleed = false,
    this.floatingMeta,
  });

  final List<String> mediaUrls;
  final List<String> mediaTypes;
  final String? text;
  final ValueChanged<int>? onTap;
  final bool isMediaFullBleed;
  final Widget? floatingMeta;

  @override
  Widget build(BuildContext context) {
    final count = mediaUrls.length;
    if (count == 0) return const SizedBox.shrink();
    final ext = AppThemeExtension.of(context);

    final lastVisibleIndex = count == 1
        ? 0
        : (count == 2 ? 1 : (count == 3 ? 2 : 3));

    Widget buildTile(
      int index, {
      double? width,
      double? height,
      BorderRadius? radius,
    }) {
      final url = mediaUrls[index];
      final isVideo = index < mediaTypes.length && mediaTypes[index] == 'video';
      final isLastVisible = index == lastVisibleIndex;

      return GestureDetector(
        onTap: () => onTap?.call(index),
        child: ClipRRect(
          borderRadius: radius ?? AppRadius.smRadius,
          child: Container(
            width: width,
            height: height,
            color: ext.surfaceAltColor,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildChatMediaImage(
                  imageUrl: url,
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  theme: Theme.of(context),
                ),
                if (isVideo)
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
                        size: AppIconSize.control,
                      ),
                    ),
                  ),
                if (index == 3 && count > 4)
                  Container(
                    color: AppColors.overlayMid,
                    child: Center(
                      child: Text(
                        '+${count - 3}',
                        style: AppTypography.title3Emphasized
                            .copyWith(color: AppColors.textOnDark)
                            .tabularFigures(),
                      ),
                    ),
                  ),
                if (isMediaFullBleed && floatingMeta != null && isLastVisible)
                  Positioned(
                    right: AppSpacing.sm,
                    bottom: AppSpacing.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.overlayMid,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: floatingMeta!,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    Widget content;
    const collageWidth = 260.0;
    if (count == 1) {
      content = buildTile(
        0,
        width: collageWidth,
        height: 190,
        radius: AppRadius.lgRadius,
      );
    } else if (count == 2) {
      content = ClipRRect(
        borderRadius: AppRadius.lgRadius,
        child: SizedBox(
          width: collageWidth,
          height: 140,
          child: Row(
            children: [
              Expanded(child: buildTile(0, radius: BorderRadius.zero)),
              const SizedBox(width: 3),
              Expanded(child: buildTile(1, radius: BorderRadius.zero)),
            ],
          ),
        ),
      );
    } else if (count == 3) {
      content = ClipRRect(
        borderRadius: AppRadius.lgRadius,
        child: SizedBox(
          width: collageWidth,
          height: 190,
          child: Row(
            children: [
              Expanded(flex: 3, child: buildTile(0, radius: BorderRadius.zero)),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    Expanded(child: buildTile(1, radius: BorderRadius.zero)),
                    const SizedBox(height: 3),
                    Expanded(child: buildTile(2, radius: BorderRadius.zero)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      content = ClipRRect(
        borderRadius: AppRadius.lgRadius,
        child: SizedBox(
          width: collageWidth,
          height: collageWidth,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: buildTile(0, radius: BorderRadius.zero)),
                    const SizedBox(width: 3),
                    Expanded(child: buildTile(1, radius: BorderRadius.zero)),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: buildTile(2, radius: BorderRadius.zero)),
                    const SizedBox(width: 3),
                    Expanded(child: buildTile(3, radius: BorderRadius.zero)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        content,
        if (text != null && text!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              text!,
              style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
            ),
          ),
        ],
      ],
    );
  }
}

class _SharedRecipeCard extends StatelessWidget {
  const _SharedRecipeCard({required this.recipe, this.overrideImageUrl});

  final Recipe recipe;
  final String? overrideImageUrl;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    final imageUrl =
        overrideImageUrl ??
        recipe.mainImageUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : '');
    final hasImage = imageUrl.isNotEmpty;

    return GestureDetector(
      onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
      child: Container(
        width: 240,
        decoration: BoxDecoration(
          color: ext.cardColor,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(color: ext.borderHairline, width: 1),
        ),
        child: ClipRRect(
          borderRadius: AppRadius.cardRadius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasImage)
                RecipeImage(
                  url: imageUrl,
                  width: 240,
                  height: 120,
                  borderRadius: BorderRadius.zero,
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppIcon.svg(
                          SleraIcons.book,
                          size: AppIconSize.xs,
                          color: ext.primaryText,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            t.chatSharedRecipe,
                            style: AppTypography.caption2Emphasized.copyWith(
                              color: ext.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      recipe.title,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (recipe.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        recipe.description,
                        style: AppTypography.footnote.copyWith(
                          color: ext.textSecondary,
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
                          style: AppTypography.footnoteEmphasized.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              t.openRecipe,
                              style: AppTypography.footnoteEmphasized.copyWith(
                                color: ext.primaryText,
                              ),
                            ),
                            const SizedBox(width: 2),
                            AppIcon.svg(
                              SleraIcons.chevron_forward,
                              size: AppIconSize.micro,
                              color: ext.primaryText,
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

class _MessageInput extends ConsumerStatefulWidget {
  const _MessageInput({
    required this.controller,
    required this.onSend,
    required this.onAttach,
    this.isEmojiPanelOpen = false,
    this.onToggleEmojiPanel,
    this.onTextFieldTap,
    this.pendingMedia = const [],
    this.onEditMedia,
    this.onRemoveMedia,
    this.isRecordingVoice = false,
    this.onStartVoiceNote,
    this.onRecordingComplete,
    this.onCancelVoiceNote,
    required this.isUploading,
    this.isEditing = false,
    this.editingMessage,
    this.replyingTo,
    this.forwardingPayload,
    this.otherParticipantName,
    this.currentUserId,
    this.onCancelEditing,
    this.onCancelReplying,
    this.onCancelForwarding,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final bool isEmojiPanelOpen;
  final VoidCallback? onToggleEmojiPanel;
  final VoidCallback? onTextFieldTap;
  final List<PendingChatMedia> pendingMedia;
  final ValueChanged<int>? onEditMedia;
  final ValueChanged<int>? onRemoveMedia;
  final bool isRecordingVoice;
  final VoidCallback? onStartVoiceNote;
  final ValueChanged<VoiceRecordingResult>? onRecordingComplete;
  final VoidCallback? onCancelVoiceNote;
  final bool isUploading;
  final bool isEditing;
  final ChatMessage? editingMessage;
  final ChatMessage? replyingTo;
  final ForwardingPayload? forwardingPayload;
  final String? otherParticipantName;
  final String? currentUserId;
  final VoidCallback? onCancelEditing;
  final VoidCallback? onCancelReplying;
  final VoidCallback? onCancelForwarding;

  @override
  ConsumerState<_MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends ConsumerState<_MessageInput> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_updateHasText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateHasText);
    super.dispose();
  }

  void _updateHasText() {
    final text = widget.controller.text.trim();
    if (text.isNotEmpty) {
      final copied = ref.read(copiedChatImageProvider);
      final isImagePath =
          (copied != null && text == copied) ||
          ((text.endsWith('.jpg') ||
                  text.endsWith('.jpeg') ||
                  text.endsWith('.png') ||
                  text.endsWith('.webp')) &&
              (text.startsWith('/') || text.contains(r':\')));
      if (isImagePath) {
        final file = File(text);
        if (file.existsSync()) {
          widget.controller.clear();
          ref.read(copiedChatImageProvider.notifier).state = null;
          widget.pendingMedia.add(PendingChatMedia(file: file, isVideo: false));
          setState(() => _hasText = false);
          return;
        }
      }
    }
    final has = text.isNotEmpty;
    if (has != _hasText && mounted) {
      setState(() => _hasText = has);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;
    final hasMedia = widget.pendingMedia.isNotEmpty;
    final hasContent = _hasText || hasMedia;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.base,
        AppSpacing.xs,
        AppSpacing.base,
        AppSpacing.sm,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: ext.surfaceElevatedColor,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(
            color: widget.isRecordingVoice
                ? AppColors.primary.withValues(alpha: 0.5)
                : ext.borderHairline,
            width: widget.isRecordingVoice ? 1.5 : 1,
          ),
          boxShadow: isDark
              ? AppShadows.floatingNavDark
              : AppShadows.floatingNav,
        ),
        clipBehavior: Clip.antiAlias,
        child: AnimatedSwitcher(
          duration: AppAnimations.fast,
          switchInCurve: Curves.easeInOut,
          switchOutCurve: Curves.easeInOut,
          child:
              widget.isRecordingVoice && widget.onRecordingComplete != null
              ? VoiceNoteRecorderWidget(
                  key: const ValueKey('voice_recorder_active'),
                  onRecordingComplete: widget.onRecordingComplete!,
                  onCancel: widget.onCancelVoiceNote ?? () {},
                )
              : Column(
                  key: const ValueKey('text_input_column'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.editingMessage != null &&
                        widget.onCancelEditing != null) ...[
                      _EditingPreview(
                        editingMessage: widget.editingMessage!,
                        onCancel: widget.onCancelEditing!,
                      ),
                      Divider(
                        height: 1,
                        thickness: 0.5,
                        color: ext.dividerColor,
                      ),
                    ] else if (widget.replyingTo != null &&
                        widget.onCancelReplying != null) ...[
                      ReplyingPreview(
                        replyingTo: widget.replyingTo!,
                        onCancel: widget.onCancelReplying!,
                        otherParticipantName:
                            widget.otherParticipantName ?? '',
                        currentUserId: widget.currentUserId,
                      ),
                      Divider(
                        height: 1,
                        thickness: 0.5,
                        color: ext.dividerColor,
                      ),
                    ] else if (widget.forwardingPayload != null &&
                        widget.onCancelForwarding != null) ...[
                      _ForwardingPreview(
                        payload: widget.forwardingPayload!,
                        onCancel: widget.onCancelForwarding!,
                      ),
                      Divider(
                        height: 1,
                        thickness: 0.5,
                        color: ext.dividerColor,
                      ),
                    ],
                    // Embedded Pending Media Attachment Strip inside Input Container
                    if (hasMedia) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
                        child: SizedBox(
                          height: 72,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            itemCount: widget.pendingMedia.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: AppSpacing.sm),
                            itemBuilder: (context, index) {
                              final item = widget.pendingMedia[index];

                              return GestureDetector(
                                onTap: () =>
                                    widget.onEditMedia?.call(index),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    ClipRRect(
                                      borderRadius: AppRadius.mdRadius,
                                      child: Container(
                                        width: 64,
                                        height: 64,
                                        color: ext.surfaceAltColor,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            if (item.bytes != null)
                                              Image.memory(
                                                item.bytes!,
                                                fit: BoxFit.cover,
                                                cacheWidth: 240,
                                                errorBuilder: (_, _, _) =>
                                                    Center(
                                                      child: AppIcon(
                                                        AppIcons.gallery,
                                                        color: ext.textTertiary,
                                                      ),
                                                    ),
                                              )
                                            else if (item.file != null)
                                              Image.file(
                                                item.file!,
                                                fit: BoxFit.cover,
                                                cacheWidth: 240,
                                                errorBuilder: (_, _, _) =>
                                                    Center(
                                                      child: AppIcon(
                                                        AppIcons.gallery,
                                                        color: ext.textTertiary,
                                                      ),
                                                    ),
                                              )
                                            else
                                              Center(
                                                child: AppIcon(
                                                  AppIcons.gallery,
                                                  color: ext.textTertiary,
                                                ),
                                              ),
                                            if (item.isVideo)
                                              Center(
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    AppSpacing.xs,
                                                  ),
                                                  decoration:
                                                      const BoxDecoration(
                                                        color: AppColors
                                                            .overlayMid,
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
                                    ),

                                    // Per-Media Status Indicator: View Once 1x or Ephemeral Timer Badge
                                    if (item.isViewOnce)
                                      Positioned(
                                        left: 4,
                                        bottom: 4,
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '1',
                                            style: AppTypography
                                                .caption2Emphasized
                                                .copyWith(
                                                  color:
                                                      AppColors.textOnPrimary,
                                                  fontSize: 10,
                                                ),
                                          ),
                                        ),
                                      )
                                    else if (item.ephemeralSeconds != null)
                                      Positioned(
                                        left: 4,
                                        bottom: 4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1,
                                          ),
                                          decoration: const BoxDecoration(
                                            color: AppColors.secondaryDark,
                                            borderRadius: AppRadius.xsRadius,
                                          ),
                                          child: Text(
                                            '⏱️${item.ephemeralSeconds}s',
                                            style: AppTypography
                                                .caption2Emphasized
                                                .copyWith(
                                                  color:
                                                      AppColors.textOnPrimary,
                                                  fontSize: 9,
                                                )
                                                .tabularFigures(),
                                          ),
                                        ),
                                      ),

                                    // Muted indicator for video
                                    if (item.isVideo && item.isMuted)
                                      Positioned(
                                        right: 4,
                                        bottom: 4,
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: AppColors.overlayMid,
                                            borderRadius: AppRadius.xsRadius,
                                          ),
                                          child: const AppIcon(
                                            AppIcons.volumeOff,
                                            selected: true,
                                            color: AppColors.warningTextDark,
                                            size: 10,
                                          ),
                                        ),
                                      ),

                                    // Delete X button
                                    Positioned(
                                      top: -4,
                                      right: -4,
                                      child: GestureDetector(
                                        onTap: () => widget.onRemoveMedia
                                            ?.call(index),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: AppColors.error,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const AppIcon(
                                            AppIcons.close,
                                            size: AppIconSize.micro,
                                            color: AppColors.textOnPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      Divider(
                        height: 1,
                        thickness: 0.5,
                        color: ext.dividerColor,
                      ),
                    ],

                    // Input Row: Attachment Button + Text Field + Unified Action Circle (Send vs VN)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Attachment Icon Button
                          SleraIconButton.ghost(
                            appIcon: AppIcons.paperclip,
                            iconColor: ext.primaryText,
                            size: SleraIconButtonSize.small,
                            tooltip: t.chatAttach,
                            onPressed: widget.onAttach,
                          ),

                          // Emoji & Stickers Panel Toggle Button (like Telegram)
                          SleraIconButton.ghost(
                            appIcon: widget.isEmojiPanelOpen
                                ? AppIcons.keyboard
                                : AppIcons.smiley,
                            iconColor: ext.primaryText,
                            size: SleraIconButtonSize.small,
                            tooltip: 'Emoji & Stickers',
                            onPressed: widget.onToggleEmojiPanel,
                          ),

                          // Dynamic Multi-line text field
                          Expanded(
                            child: TextField(
                              controller: widget.controller,
                              onTap: widget.onTextFieldTap,
                              style: AppTypography.subheadline.copyWith(
                                color: ext.textPrimary,
                              ),
                              decoration: InputDecoration(
                                fillColor: AppColors.transparent,
                                hintText: widget.isEditing
                                    ? t.chatEdit
                                    : t.chatMessageHint,
                                hintStyle: AppTypography.subheadline.copyWith(
                                  color: ext.textTertiary,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.sm,
                                ),
                              ),
                              maxLines: 5,
                              minLines: 1,
                              textInputAction: TextInputAction.newline,
                              textCapitalization: TextCapitalization.sentences,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),

                          // Unified Action Button: Identical container and styling for Send and VN
                          if (hasContent && widget.isUploading)
                            Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: AppleLoadingIndicator(
                                  size: 16,
                                  color: AppColors.textOnPrimary,
                                ),
                              ),
                            )
                          else
                            SleraIconButton.filled(
                              appIcon: hasContent
                                  ? (widget.isEditing
                                        ? AppIcons.check
                                        : AppIcons.send)
                                  : AppIcons.mic,
                              tooltip: hasContent
                                  ? null
                                  : t.chatRecordVoiceNote,
                              color: AppColors.primary,
                              iconColor: AppColors.textOnPrimary,
                              onPressed: hasContent
                                  ? widget.onSend
                                  : widget.onStartVoiceNote,
                            ),
                          const SizedBox(width: 2),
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

class _ElevatedMessageActionModal extends StatelessWidget {
  const _ElevatedMessageActionModal({
    required this.message,
    required this.roomId,
    required this.isMe,
    required this.onReply,
    this.onEdit,
    this.onEditImage,
    required this.onPin,
    required this.onCopy,
    this.onCopyImage,
    this.onSave,
    this.onForward,
    this.onShare,
    required this.onSelect,
    required this.onDeleteForMe,
    this.onDeleteForEveryone,
    this.isSharingRestricted = false,
  });

  final ChatMessage message;
  final String roomId;
  final bool isMe;
  final VoidCallback onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onEditImage;
  final VoidCallback onPin;
  final VoidCallback onCopy;
  final VoidCallback? onCopyImage;
  final VoidCallback? onSave;
  final VoidCallback? onForward;
  final VoidCallback? onShare;
  final VoidCallback onSelect;
  final VoidCallback onDeleteForMe;
  final VoidCallback? onDeleteForEveryone;
  final bool isSharingRestricted;

  static Future<void> show(
    BuildContext context, {
    required ChatMessage message,
    required String roomId,
    required bool isMe,
    required VoidCallback onReply,
    VoidCallback? onEdit,
    VoidCallback? onEditImage,
    required VoidCallback onPin,
    required VoidCallback onCopy,
    VoidCallback? onCopyImage,
    VoidCallback? onSave,
    VoidCallback? onForward,
    VoidCallback? onShare,
    required VoidCallback onSelect,
    required VoidCallback onDeleteForMe,
    VoidCallback? onDeleteForEveryone,
    bool isSharingRestricted = false,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: AppColors.scrim.withValues(alpha: 0.65),
        pageBuilder: (ctx, anim, secAnim) => _ElevatedMessageActionModal(
          message: message,
          roomId: roomId,
          isMe: isMe,
          onReply: onReply,
          onEdit: onEdit,
          onEditImage: onEditImage,
          onPin: onPin,
          onCopy: onCopy,
          onCopyImage: onCopyImage,
          onSave: onSave,
          onForward: onForward,
          onShare: onShare,
          onSelect: onSelect,
          onDeleteForMe: onDeleteForMe,
          onDeleteForEveryone: onDeleteForEveryone,
          isSharingRestricted: isSharingRestricted,
        ),
      ),
    );
  }

  Widget _buildSafePreviewBody(
    BuildContext context,
    ChatMessage message,
    String roomId,
    bool isMe,
  ) {
    final ext = AppThemeExtension.of(context);

    if (message.type == 'voice' || message.audioUrl != null) {
      final durationSec = message.audioDurationSeconds ?? 5;
      final minutes = durationSec ~/ 60;
      final seconds = durationSec % 60;
      final timeStr = '$minutes:${seconds.toString().padLeft(2, '0')}';

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const AppIcon(
              AppIcons.play,
              selected: true,
              color: AppColors.textOnPrimary,
              size: AppIconSize.inline,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  16,
                  (i) => Container(
                    width: 3,
                    height: 10.0 + ((i % 5) * 3),
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: ext.textTertiary,
                      borderRadius: AppRadius.pillRadius,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                timeStr,
                style: AppTypography.caption2
                    .copyWith(color: ext.textSecondary)
                    .tabularFigures(),
              ),
            ],
          ),
        ],
      );
    }

    return _MessageBody(message: message, roomId: roomId);
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: AppColors.transparent,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => Navigator.of(context, rootNavigator: true).pop(),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Floating emoji quick reactions
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: ext.surfaceElevatedColor,
                        borderRadius: AppRadius.pillRadius,
                        border: Border.all(
                          color: ext.borderHairline,
                          width: 0.5,
                        ),
                        boxShadow: isDark
                            ? AppShadows.floatingNavDark
                            : AppShadows.floatingNav,
                      ),
                      child: Consumer(
                        builder: (context, ref, _) {
                          final currentUserId = ref
                              .watch(authStateProvider)
                              .value
                              ?.id;
                          String? activeReaction;
                          if (currentUserId != null) {
                            for (final entry in message.reactions.entries) {
                              if (entry.value.contains(currentUserId)) {
                                activeReaction = entry.key;
                                break;
                              }
                            }
                          }

                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ...[
                                  '❤️',
                                  '👍',
                                  '😂',
                                  '😮',
                                  '😢',
                                  '🙏',
                                  '🔥',
                                ].map((emoji) {
                                  final isSelected = activeReaction == emoji;
                                  return GestureDetector(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      ref
                                          .read(chatControllerProvider)
                                          .toggleReaction(
                                            roomId: roomId,
                                            messageId: message.id,
                                            emoji: emoji,
                                          );
                                    },
                                    child: Container(
                                      decoration: isSelected
                                          ? BoxDecoration(
                                              color: ext.tonalBg,
                                              borderRadius: AppRadius.lgRadius,
                                              border: Border.all(
                                                color: AppColors.primary,
                                                width: 1.5,
                                              ),
                                            )
                                          : null,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        emoji,
                                        style: AppTypography.title2,
                                      ),
                                    ),
                                  );
                                }),
                                GestureDetector(
                                  onTap: () async {
                                    HapticFeedback.lightImpact();
                                    Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).pop();
                                    final selectedEmoji =
                                        await ChatEmojiPickerSheet.show(
                                          context,
                                          activeEmoji: activeReaction,
                                        );
                                    if (selectedEmoji != null) {
                                      ref
                                          .read(chatControllerProvider)
                                          .toggleReaction(
                                            roomId: roomId,
                                            messageId: message.id,
                                            emoji: selectedEmoji,
                                          );
                                    }
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: ext.surfaceAltColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: AppIcon(
                                      AppIcons.add,
                                      size: AppIconSize.inline,
                                      color: ext.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Elevated cloned message bubble
                    IgnorePointer(
                      child: Material(
                        elevation: 12,
                        borderRadius: AppRadius.lgRadius,
                        color: isMe
                            ? (isDark
                                  ? AppColors.primaryDarker
                                  : AppColors.primarySurface)
                            : ext.surfaceAltColor,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.base),
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (message.replyToId != null) ...[
                                QuoteBlock(
                                  replyToSenderName: message.replyToSenderName,
                                  replyToText: message.replyToText,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 6),
                              ],
                              _buildSafePreviewBody(
                                context,
                                message,
                                roomId,
                                isMe,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Actions menu sheet
                    Container(
                      width: 280,
                      decoration: BoxDecoration(
                        color: ext.surfaceElevatedColor,
                        borderRadius: AppRadius.cardRadius,
                        border: Border.all(
                          color: ext.borderHairline,
                          width: 0.5,
                        ),
                        boxShadow: isDark
                            ? AppShadows.floatingNavDark
                            : AppShadows.floatingNav,
                      ),
                      child: ClipRRect(
                        borderRadius: AppRadius.cardRadius,
                        child: Builder(
                          builder: (context) {
                            final t = AppLocalizations.of(context)!;
                            final isMedia =
                                message.type == 'image' ||
                                message.type == 'video' ||
                                message.type == 'media_group' ||
                                message.imageUrl != null ||
                                message.videoUrl != null ||
                                message.mediaUrls.isNotEmpty;

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Reply
                                _ActionItem(
                                  icon: AppIcons.reply,
                                  title: t.chatReply,
                                  onTap: () {
                                    Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).pop();
                                    onReply();
                                  },
                                ),
                                // Edit text (sent only)
                                if (isMe &&
                                    message.type == 'text' &&
                                    onEdit != null)
                                  _ActionItem(
                                    icon: AppIcons.edit,
                                    title: t.chatEdit,
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onEdit!();
                                    },
                                  ),
                                // Edit image (if image)
                                if (onEditImage != null)
                                  _ActionItem(
                                    icon: AppIcons.crop,
                                    title: t.editPhoto,
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onEditImage!();
                                    },
                                  ),
                                // Pin / Unpin (with Pinned badge)
                                _ActionItem(
                                  icon: message.isPinned
                                      ? AppIcons.pinSlash
                                      : AppIcons.pin,
                                  title: message.isPinned
                                      ? t.chatUnpin
                                      : t.chatPin,
                                  trailing: message.isPinned
                                      ? SleraBadge(
                                          label: t.pinnedLabel,
                                          tone: SleraBadgeTone.primary,
                                          icon: AppIcons.pin,
                                          compact: true,
                                        )
                                      : null,
                                  onTap: () {
                                    Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).pop();
                                    onPin();
                                  },
                                ),
                                // Save to Photos (image/video/collage)
                                if (onSave != null)
                                  _ActionItem(
                                    icon: AppIcons.cloudDownload,
                                    title: 'Save to Photos',
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onSave!();
                                    },
                                  ),
                                // Copy Text
                                if (message.text.isNotEmpty ||
                                    (!isMedia &&
                                        message.previewSnippet.isNotEmpty))
                                  _ActionItem(
                                    icon: AppIcons.copy,
                                    title: t.chatCopyMessage,
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onCopy();
                                    },
                                  ),
                                // Copy Image (single photo only)
                                if (onCopyImage != null)
                                  _ActionItem(
                                    icon: AppIcons.gallery,
                                    title: 'Copy Image',
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onCopyImage!();
                                    },
                                  ),
                                // Forward (if not restricted)
                                if (!isSharingRestricted && onForward != null)
                                  _ActionItem(
                                    icon: AppIcons.socialForward,
                                    title: t.forwardAction,
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onForward!();
                                    },
                                  ),
                                // Share (if not restricted and media)
                                if (!isSharingRestricted && onShare != null)
                                  _ActionItem(
                                    icon: AppIcons.share,
                                    title: t.shareAction,
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onShare!();
                                    },
                                  ),
                                // Delete for me
                                _ActionItem(
                                  icon: AppIcons.eyeSlash,
                                  title: t.chatDeleteForMe,
                                  onTap: () {
                                    Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).pop();
                                    onDeleteForMe();
                                  },
                                ),
                                // Delete for everyone (sender only)
                                if (isMe && onDeleteForEveryone != null)
                                  _ActionItem(
                                    icon: AppIcons.delete,
                                    title: t.chatDeleteForEveryone,
                                    isDestructive: true,
                                    onTap: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).pop();
                                      onDeleteForEveryone!();
                                    },
                                  ),
                                // Select
                                _ActionItem(
                                  icon: AppIcons.checkCircle,
                                  title: t.chatSelect,
                                  onTap: () {
                                    Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).pop();
                                    onSelect();
                                  },
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
    this.isDestructive = false,
  });

  final AppIconPair icon;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final color = isDestructive ? ext.errorText : ext.textPrimary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.base,
        ),
        child: Row(
          children: [
            AppIcon(icon, color: color, size: AppIconSize.control),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: (isDestructive
                        ? AppTypography.subheadlineEmphasized
                        : AppTypography.subheadline)
                    .copyWith(color: color),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _EditingPreview extends StatelessWidget {
  const _EditingPreview({required this.editingMessage, required this.onCancel});

  final ChatMessage editingMessage;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: AppSpacing.sm,
      ),
      color: ext.surfaceAltColor,
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppRadius.pillRadius,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.edit,
                      size: AppIconSize.micro,
                      color: ext.primaryText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      t.editingMessage,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  editingMessage.previewSnippet,
                  style: AppTypography.footnote.copyWith(
                    color: ext.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SleraIconButton.tonal(
            size: SleraIconButtonSize.small,
            appIcon: AppIcons.close,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

class _ForwardingPreview extends StatelessWidget {
  const _ForwardingPreview({required this.payload, required this.onCancel});

  final ForwardingPayload payload;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: AppSpacing.sm,
      ),
      color: ext.surfaceAltColor,
      child: Row(
        children: [
          AppIcon(
            AppIcons.socialForward,
            size: AppIconSize.inline,
            color: ext.primaryText,
          ),
          const SizedBox(width: 10),
          if (payload.resolvedImageUrl != null &&
              payload.resolvedImageUrl!.isNotEmpty) ...[
            ClipRRect(
              borderRadius: AppRadius.xsRadius,
              child: Image.network(
                payload.resolvedImageUrl!,
                width: 38,
                height: 38,
                fit: BoxFit.cover,
                cacheWidth: 114,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  payload.resolvedTitle,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: ext.primaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (payload.resolvedSubtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    payload.resolvedSubtitle,
                    style: AppTypography.footnote.copyWith(
                      color: ext.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SleraIconButton.tonal(
            size: SleraIconButtonSize.small,
            appIcon: AppIcons.close,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

class QuoteBlock extends StatelessWidget {
  const QuoteBlock({
    required this.replyToSenderName,
    required this.replyToText,
    required this.onTap,
    this.replyToImageUrl,
    super.key,
  });

  final String? replyToSenderName;
  final String? replyToText;
  final VoidCallback onTap;
  final String? replyToImageUrl;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final snippet = (replyToText != null && replyToText!.trim().isNotEmpty)
        ? replyToText!.trim()
        : 'Message';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: ext.textPrimary.withValues(alpha: isDark ? 0.08 : 0.06),
          borderRadius: AppRadius.smRadius,
          border: const Border(
            left: BorderSide(color: AppColors.primary, width: 3.5),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (replyToSenderName != null)
                    Text(
                      replyToSenderName!,
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 2),
                  Text(
                    snippet,
                    style: AppTypography.caption1.copyWith(
                      color: ext.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (replyToImageUrl != null && replyToImageUrl!.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadius.xsRadius,
                child: replyToImageUrl!.startsWith('http')
                    ? CachedNetworkImage(
                        imageUrl: replyToImageUrl!,
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        memCacheWidth: 96,
                        errorWidget: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      )
                    : Image.file(
                        File(replyToImageUrl!),
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        cacheWidth: 96,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final isMe = replyingTo.senderId == currentUserId;
    final senderName = isMe ? t.you : otherParticipantName;
    final previewImg = replyingTo.previewImageUrl;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: AppSpacing.sm,
      ),
      color: ext.surfaceAltColor,
      child: Row(
        children: [
          // Vertical accent bar
          Container(
            width: 3.5,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppRadius.pillRadius,
            ),
          ),
          const SizedBox(width: 10),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.reply,
                      size: AppIconSize.micro,
                      color: ext.primaryText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      t.replyingTo(senderName),
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  replyingTo.previewSnippet,
                  style: AppTypography.footnote.copyWith(
                    color: ext.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Optional image thumbnail
          if (previewImg != null && previewImg.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppRadius.xsRadius,
              child: previewImg.startsWith('http')
                  ? CachedNetworkImage(
                      imageUrl: previewImg,
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      memCacheWidth: 114,
                      errorWidget: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    )
                  : Image.file(
                      File(previewImg),
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      cacheWidth: 114,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
            ),
          ],
          const SizedBox(width: AppSpacing.sm),
          // Close button
          SleraIconButton.tonal(
            size: SleraIconButtonSize.small,
            appIcon: AppIcons.close,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}
