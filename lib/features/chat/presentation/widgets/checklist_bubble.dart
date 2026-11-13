import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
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
      ref
          .read(chatControllerProvider)
          .addChecklistItem(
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
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;
    final accentColor = isAllCompleted ? AppColors.success : AppColors.primary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header: Category Icon + Progress Counter
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    isAllCompleted
                        ? SleraIcons.seal_checkFill
                        : SleraIcons.checkmark_squareFill,
                    size: AppIconSize.inline,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.chatChecklist,
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs / 2,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.surfaceDark
                        : AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    '$completedCount/$totalCount · ${(progress * 100).toInt()}%',
                    style: AppTypography.caption2.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Checklist Title
            Text(
              title,
              style: AppTypography.headline.copyWith(color: textPrimary),
            ),

            const SizedBox(height: AppSpacing.xs),

            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xs),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(begin: 0.0, end: progress),
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 5,
                    backgroundColor: isDark
                        ? AppColors.surfaceDark
                        : AppColors.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  );
                },
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // Checklist Items
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Text(
                  t.noItemsYet,
                  style: AppTypography.caption1.copyWith(color: textSecondary),
                ),
              )
            else
              ...items.map((item) {
                return InkWell(
                  onTap: () {
                    ref
                        .read(chatControllerProvider)
                        .toggleChecklistItem(
                          roomId: widget.roomId,
                          messageId: widget.message.id,
                          itemId: item.id,
                        );
                  },
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs + 1,
                      horizontal: AppSpacing.xs / 2,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: item.isCompleted
                                ? AppColors.success
                                : AppColors.transparent,
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                            border: Border.all(
                              color: item.isCompleted
                                  ? AppColors.success
                                  : (isDark
                                        ? AppColors.dividerDark
                                        : AppColors.dividerLight),
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: item.isCompleted
                              ? const AppIcon.svg(
                                  SleraIcons.checkmark,
                                  size: AppIconSize.inline - 2,
                                  color: AppColors.textOnPrimary,
                                )
                              : null,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.text,
                                style: AppTypography.subheadline.copyWith(
                                  fontWeight: item.isCompleted
                                      ? FontWeight.normal
                                      : FontWeight.w500,
                                  decoration: item.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: item.isCompleted
                                      ? textSecondary
                                      : textPrimary,
                                ),
                              ),
                              if (item.isCompleted &&
                                  item.completedByUserName != null)
                                Text(
                                  t.completedByName(item.completedByUserName!),
                                  style: AppTypography.caption2.copyWith(
                                    color: AppColors.success,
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
              const SizedBox(height: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  children: [
                    const AppIcon.svg(
                      SleraIcons.sparkles,
                      size: AppIconSize.inline,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        t.chatChecklistAllCompleted,
                        style: AppTypography.caption1.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.xs),

            // Inline Append Task Input / Button
            if (_isAddingItem)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _addItemController,
                      autofocus: true,
                      style: AppTypography.subheadline.copyWith(
                        color: textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: t.chatChecklistAddItem,
                        hintStyle: AppTypography.caption1.copyWith(
                          color: textSecondary,
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                      ),
                      onSubmitted: (_) => _submitNewItem(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    icon: const AppIcon.svg(
                      SleraIcons.checkmark_circleFill,
                      size: AppIconSize.nav,
                      color: AppColors.primary,
                    ),
                    onPressed: _submitNewItem,
                  ),
                  IconButton(
                    icon: AppIcon.svg(
                      SleraIcons.xmark_circle,
                      size: AppIconSize.nav,
                      color: textSecondary,
                    ),
                    onPressed: () => setState(() => _isAddingItem = false),
                  ),
                ],
              )
            else
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const AppIcon.svg(
                  SleraIcons.plus,
                  size: AppIconSize.inline,
                  color: AppColors.primary,
                ),
                label: Text(
                  t.chatChecklistAddItem,
                  style: AppTypography.caption1.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () => setState(() => _isAddingItem = true),
              ),
          ],
        ),
      ),
    );
  }
}
