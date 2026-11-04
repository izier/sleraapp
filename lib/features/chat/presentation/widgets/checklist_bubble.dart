import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

class ChecklistBubble extends ConsumerStatefulWidget {
  const ChecklistBubble({
    super.key,
    required this.message,
    required this.roomId,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final String roomId;
  final bool isCurrentUser;

  @override
  ConsumerState<ChecklistBubble> createState() => _ChecklistBubbleState();
}

class _ChecklistBubbleState extends ConsumerState<ChecklistBubble> {
  bool _isAddingItem = false;
  final TextEditingController _addItemController = TextEditingController();

  @override
  void dispose() {
    _addItemController.dispose();
    super.dispose();
  }

  void _submitNewItem() {
    final text = _addItemController.text.trim();
    if (text.isNotEmpty) {
      ref.read(chatControllerProvider).addChecklistItem(
            roomId: widget.roomId,
            messageId: widget.message.id,
            itemText: text,
          );
      _addItemController.clear();
      setState(() => _isAddingItem = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;

    final title = widget.message.checklistTitle ?? t.chatChecklist;
    final items = widget.message.checklistItems;
    final completedCount = items.where((i) => i.isCompleted).length;
    final totalCount = items.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;
    final isAllCompleted = totalCount > 0 && completedCount == totalCount;

    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isAllCompleted
              ? AppColors.success.withValues(alpha: 0.4)
              : AppColors.aiMagic.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header: Category Badge + Progress Counter
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isAllCompleted ? AppColors.success : AppColors.aiMagic)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAllCompleted
                            ? CupertinoIcons.checkmark_seal_fill
                            : CupertinoIcons.checkmark_square_fill,
                        size: 13,
                        color: isAllCompleted ? AppColors.success : AppColors.aiMagic,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        t.chatChecklist.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isAllCompleted ? AppColors.success : AppColors.aiMagic,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$completedCount/$totalCount • ${(progress * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Checklist Title
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(begin: 0.0, end: progress),
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 5,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isAllCompleted ? AppColors.success : AppColors.primary,
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Checklist Items
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  t.noItemsYet,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              ...items.map((item) {
                return InkWell(
                  onTap: () {
                    ref.read(chatControllerProvider).toggleChecklistItem(
                          roomId: widget.roomId,
                          messageId: widget.message.id,
                          itemId: item.id,
                        );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: item.isCompleted
                                ? AppColors.success
                                : AppColors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: item.isCompleted
                                  ? AppColors.success
                                  : theme.colorScheme.outlineVariant,
                              width: 1.8,
                            ),
                          ),
                          child: item.isCompleted
                              ? const Icon(
                                  CupertinoIcons.checkmark,
                                  size: 14,
                                  color: AppColors.textOnPrimary,
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.text,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: item.isCompleted
                                      ? FontWeight.normal
                                      : FontWeight.w500,
                                  decoration: item.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: item.isCompleted
                                      ? theme.colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.6)
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                              if (item.isCompleted &&
                                  item.completedByUserName != null)
                                Text(
                                  t.completedByName(item.completedByUserName!),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isDark ? const Color(0xFF4ADE80) : AppColors.success,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            // Celebration Badge if complete
            if (isAllCompleted) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.sparkles, size: 14, color: AppColors.success),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        t.chatChecklistAllCompleted,
                        style: const TextStyle(
                          color: AppColors.success,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 8),

            // Inline Append Task Input / Button
            if (_isAddingItem)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _addItemController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: t.chatChecklistAddItem,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onSubmitted: (_) => _submitNewItem(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(CupertinoIcons.checkmark_circle_fill, color: AppColors.primary),
                    onPressed: _submitNewItem,
                  ),
                  IconButton(
                    icon: Icon(CupertinoIcons.clear_circled, color: theme.colorScheme.onSurfaceVariant),
                    onPressed: () => setState(() => _isAddingItem = false),
                  ),
                ],
              )
            else
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(CupertinoIcons.plus, size: 14),
                label: Text(
                  t.chatChecklistAddItem,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: () => setState(() => _isAddingItem = true),
              ),
          ],
        ),
      ),
    );
  }
}
