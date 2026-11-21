import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    final title = widget.message.checklistTitle ?? t.chatChecklist;
    final items = widget.message.checklistItems;
    final completedCount = items.where((i) => i.isCompleted).length;
    final totalCount = items.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;
    final isAllCompleted = totalCount > 0 && completedCount == totalCount;
    final accentFg = isAllCompleted ? ext.successText : ext.primaryText;
    final accentBg = isAllCompleted ? ext.successBg : ext.tonalBg;
    final progressColor = isAllCompleted ? AppColors.success : AppColors.primary;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: SleraCard.elevated(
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
                    color: accentBg,
                    borderRadius: AppRadius.xsRadius,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    isAllCompleted
                        ? SleraIcons.seal_checkFill
                        : SleraIcons.checkmark_squareFill,
                    size: AppIconSize.inline,
                    color: accentFg,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.chatChecklist,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SleraBadge(
                  label: '$completedCount/$totalCount · ${(progress * 100).toInt()}%',
                  tone: isAllCompleted
                      ? SleraBadgeTone.success
                      : SleraBadgeTone.neutral,
                  compact: true,
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Checklist Title
            Text(
              title,
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),

            const SizedBox(height: AppSpacing.xs),

            // Progress Bar
            ClipRRect(
              borderRadius: AppRadius.pillRadius,
              child: TweenAnimationBuilder<double>(
                duration: AppAnimations.medium,
                curve: AppAnimations.decelerate,
                tween: Tween<double>(begin: 0.0, end: progress),
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 5,
                    backgroundColor: ext.surfaceAltColor,
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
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
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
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
                  borderRadius: AppRadius.smRadius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs + 1,
                      horizontal: 2,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: AppAnimations.fast,
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: item.isCompleted
                                ? AppColors.success
                                : AppColors.transparent,
                            borderRadius: AppRadius.xsRadius,
                            border: Border.all(
                              color: item.isCompleted
                                  ? AppColors.success
                                  : ext.borderHairline,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: item.isCompleted
                              ? const AppIcon.svg(
                                  SleraIcons.checkmark,
                                  size: AppIconSize.xs,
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
                                      ? ext.textSecondary
                                      : ext.textPrimary,
                                ),
                              ),
                              if (item.isCompleted &&
                                  item.completedByUserName != null)
                                Text(
                                  t.completedByName(item.completedByUserName!),
                                  style: AppTypography.caption2.copyWith(
                                    color: ext.successText,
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
                  color: ext.successBg,
                  borderRadius: AppRadius.smRadius,
                ),
                child: Row(
                  children: [
                    AppIcon.svg(
                      SleraIcons.sparkles,
                      size: AppIconSize.inline,
                      color: ext.successText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        t.chatChecklistAllCompleted,
                        style: AppTypography.caption1Emphasized.copyWith(
                          color: ext.successText,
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
                    child: AppTextField(
                      controller: _addItemController,
                      autofocus: true,
                      hintText: t.chatChecklistAddItem,
                      onSubmitted: (_) => _submitNewItem(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  SleraIconButton.ghost(
                    size: SleraIconButtonSize.small,
                    appIcon: AppIcons.check,
                    selected: true,
                    iconColor: ext.primaryText,
                    onPressed: _submitNewItem,
                  ),
                  SleraIconButton.ghost(
                    size: SleraIconButtonSize.small,
                    appIcon: AppIcons.close,
                    selected: true,
                    iconColor: ext.textSecondary,
                    onPressed: () => setState(() => _isAddingItem = false),
                  ),
                ],
              )
            else
              SleraButton.ghost(
                size: SleraButtonSize.small,
                foregroundColor: ext.primaryText,
                icon: AppIcon.svg(
                  SleraIcons.plus,
                  size: AppIconSize.inline,
                  color: ext.primaryText,
                ),
                label: t.chatChecklistAddItem,
                onPressed: () => setState(() => _isAddingItem = true),
              ),
          ],
        ),
      ),
    );
  }
}
