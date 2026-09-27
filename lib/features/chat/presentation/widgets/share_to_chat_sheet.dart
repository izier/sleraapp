import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/chat_provider.dart';

sealed class ShareableChatContent {
  const ShareableChatContent();

  String get previewTitle;
  String? get previewSubtitle;
  IconData get icon;
}

class ShareablePantryItemContent extends ShareableChatContent {
  const ShareablePantryItemContent({
    required this.name,
    required this.amount,
    required this.unit,
    this.location,
    this.expiryDays,
  });

  final String name;
  final double amount;
  final String unit;
  final String? location;
  final int? expiryDays;

  @override
  String get previewTitle => '$name ($amount $unit)';

  @override
  String? get previewSubtitle =>
      location != null ? 'Stored in $location' : 'Pantry item';

  @override
  IconData get icon => CupertinoIcons.cube_box_fill;
}

class ShareableShoppingListContent extends ShareableChatContent {
  const ShareableShoppingListContent({
    required this.title,
    required this.items,
    this.estimatedCost,
    this.currency,
  });

  final String title;
  final List<String> items;
  final double? estimatedCost;
  final String? currency;

  @override
  String get previewTitle => title;

  @override
  String? get previewSubtitle => '${items.length} items to buy';

  @override
  IconData get icon => CupertinoIcons.cart_fill;
}

class ShareableBiteContent extends ShareableChatContent {
  const ShareableBiteContent({
    required this.videoPostId,
    required this.title,
    this.thumbnailUrl,
    this.authorName,
    this.authorAvatarUrl,
    this.durationSeconds,
  });

  final String videoPostId;
  final String title;
  final String? thumbnailUrl;
  final String? authorName;
  final String? authorAvatarUrl;
  final int? durationSeconds;

  @override
  String get previewTitle => title;

  @override
  String? get previewSubtitle =>
      authorName != null ? 'By @$authorName · Bite' : 'Video Bite';

  @override
  IconData get icon => CupertinoIcons.play_rectangle_fill;
}

class ShareableHistoryContent extends ShareableChatContent {
  const ShareableHistoryContent({
    required this.historyId,
    required this.type,
    required this.title,
    this.subtitle,
    this.totalCost,
    this.items = const [],
  });

  final String historyId;
  final String type; // 'cooking' | 'shopping'
  final String title;
  final String? subtitle;
  final double? totalCost;
  final List<String> items;

  @override
  String get previewTitle => title;

  @override
  String? get previewSubtitle => subtitle ?? (type == 'cooking' ? 'Cooking History' : 'Shopping Trip');

  @override
  IconData get icon =>
      type == 'cooking' ? CupertinoIcons.flame_fill : CupertinoIcons.bag_fill;
}

class ShareableMessageContent extends ShareableChatContent {
  const ShareableMessageContent({
    required this.text,
    this.type = 'text',
    this.imageUrl,
    this.mediaUrls,
  });

  final String text;
  final String type;
  final String? imageUrl;
  final List<String>? mediaUrls;

  @override
  String get previewTitle =>
      text.isNotEmpty ? text : (type == 'image' ? 'Photo' : 'Media');

  @override
  String? get previewSubtitle => 'Forwarded message';

  @override
  IconData get icon => CupertinoIcons.arrowshape_turn_up_right_fill;
}

class ShareToChatSheet extends ConsumerStatefulWidget {
  const ShareToChatSheet({
    super.key,
    required this.content,
  });

  final ShareableChatContent content;

  static Future<void> show(
    BuildContext context, {
    required ShareableChatContent content,
  }) async {
    await AppBottomSheet.show<void>(
      context: context,
      title: 'Send to Slera Chat',
      useNavbarPadding: true,
      child: ShareToChatSheet(content: content),
    );
  }

  @override
  ConsumerState<ShareToChatSheet> createState() => _ShareToChatSheetState();
}

class _ShareToChatSheetState extends ConsumerState<ShareToChatSheet> {
  final _searchController = TextEditingController();
  final _noteController = TextEditingController();
  String _searchQuery = '';
  String? _selectedRoomId;
  String? _selectedRoomName;
  bool _isSending = false;

  @override
  void dispose() {
    _searchController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_selectedRoomId == null) return;
    setState(() => _isSending = true);

    final roomId = _selectedRoomId!;
    final roomName = _selectedRoomName ?? 'Chat';
    final note = _noteController.text.trim();
    final controller = ref.read(chatControllerProvider);

    try {
      final content = widget.content;
      if (content is ShareablePantryItemContent) {
        await controller.sharePantryItem(
          roomId: roomId,
          name: content.name,
          amount: content.amount,
          unit: content.unit,
          location: content.location,
          expiryDays: content.expiryDays,
          note: note.isNotEmpty ? note : null,
        );
      } else if (content is ShareableShoppingListContent) {
        await controller.shareShoppingList(
          roomId: roomId,
          title: content.title,
          items: content.items,
          estimatedCost: content.estimatedCost,
          currency: content.currency,
          note: note.isNotEmpty ? note : null,
        );
      } else if (content is ShareableBiteContent) {
        await controller.shareBite(
          roomId: roomId,
          videoPostId: content.videoPostId,
          title: content.title,
          thumbnailUrl: content.thumbnailUrl,
          authorName: content.authorName,
          authorAvatarUrl: content.authorAvatarUrl,
          durationSeconds: content.durationSeconds,
          note: note.isNotEmpty ? note : null,
        );
      } else if (content is ShareableMessageContent) {
        await controller.sendMessage(
          roomId: roomId,
          text: content.text,
          type: content.type,
          imageUrl: content.imageUrl,
          mediaUrls: content.mediaUrls,
        );
      } else if (content is ShareableHistoryContent) {
        await controller.shareHistoryItem(
          roomId: roomId,
          historyId: content.historyId,
          type: content.type,
          title: content.title,
          subtitle: content.subtitle,
          totalCost: content.totalCost,
          items: content.items,
          note: note.isNotEmpty ? note : null,
        );
      }

      if (mounted) {
        final t = AppLocalizations.of(context)!;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.sentToRoomToast(roomName)),
            action: SnackBarAction(
              label: 'Open Chat',
              onPressed: () {
                context.push(
                  RouteNames.chatRoom,
                  extra: {
                    'roomId': roomId,
                    'otherParticipantName': roomName,
                  },
                );
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.failedToForwardMessage(e.toString()))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentUser = ref.watch(authStateProvider).value;
    final roomsAsync = ref.watch(chatRoomsProvider);

    final rooms = roomsAsync.value ?? [];
    final filteredRooms = rooms.where((r) {
      final otherName = r.isGroup
          ? (r.groupName ?? 'Group')
          : (r.participantNames.entries
                  .firstWhere(
                    (e) => e.key != currentUser?.id,
                    orElse: () => const MapEntry('', 'Chat'),
                  )
                  .value);
      if (_searchQuery.isEmpty) return true;
      return otherName.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Content Preview Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.content.icon,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.content.previewTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.content.previewSubtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.content.previewSubtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Optional Message / Note
        AppTextField(
          controller: _noteController,
          hintText: 'Add an optional message...',
          prefixIcon: CupertinoIcons.chat_bubble_text,
        ),
        const SizedBox(height: 12),

        // Search Chat Rooms
        AppSearchBar(
          controller: _searchController,
          onChanged: (val) => setState(() => _searchQuery = val.trim()),
          hintText: 'Search chats...',
        ),
        const SizedBox(height: 8),

        // Chat Rooms List
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: filteredRooms.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      rooms.isEmpty
                          ? 'No active chats found. Start a conversation first!'
                          : 'No chats match "$_searchQuery"',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: filteredRooms.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final room = filteredRooms[index];
                    final isSelected = room.id == _selectedRoomId;
                    final otherName = room.isGroup
                        ? (room.groupName ?? 'Group')
                        : (room.participantNames.entries
                                .firstWhere(
                                  (e) => e.key != currentUser?.id,
                                  orElse: () => const MapEntry('', 'Chat'),
                                )
                                .value);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      leading: UserAvatar(
                        radius: 20,
                        url: room.isGroup ? room.groupAvatarUrl : null,
                      ),
                      title: Text(
                        otherName,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: room.isGroup
                          ? Text('${room.participantIds.length} members', style: const TextStyle(fontSize: 11))
                          : null,
                      trailing: isSelected
                          ? Icon(CupertinoIcons.checkmark_circle_fill, color: theme.colorScheme.primary)
                          : Icon(CupertinoIcons.circle, color: theme.colorScheme.outlineVariant),
                      onTap: () {
                        setState(() {
                          _selectedRoomId = room.id;
                          _selectedRoomName = otherName;
                        });
                      },
                    );
                  },
                ),
        ),
        const SizedBox(height: 14),

        // Send Button
        FilledButton(
          onPressed: (_selectedRoomId == null || _isSending) ? null : _send,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isSending
              ? const CupertinoActivityIndicator(color: AppColors.textOnPrimary)
              : Text(
                  _selectedRoomId != null
                      ? 'Send to $_selectedRoomName'
                      : 'Select a Chat',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
