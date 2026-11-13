import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../providers/chat_provider.dart';

class CreateChecklistSheet extends ConsumerStatefulWidget {
  const CreateChecklistSheet({
    super.key,
    required this.roomId,
    this.embedded = false,
  });

  final String roomId;
  final bool embedded;

  static Future<void> show(BuildContext context, {required String roomId}) {
    return AppBottomSheet.show<void>(
      context: context,
      scrollable: false,
      maxHeightFactor: 0.88,
      showDragHandle: false,
      contentPadding: EdgeInsets.zero,
      child: CreateChecklistSheet(roomId: roomId),
    );
  }

  @override
  ConsumerState<CreateChecklistSheet> createState() => _CreateChecklistSheetState();
}

class _CreateChecklistSheetState extends ConsumerState<CreateChecklistSheet> {
  final TextEditingController _titleController = TextEditingController();
  final List<TextEditingController> _itemControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    for (final c in _itemControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _itemControllers.add(TextEditingController());
    });
  }

  void _removeItem(int index) {
    if (_itemControllers.length <= 1) return;
    setState(() {
      _itemControllers.removeAt(index).dispose();
    });
  }

  void _submit() {
    final title = _titleController.text.trim();
    final validItems = _itemControllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    if (validItems.isEmpty) return;

    final resolvedTitle = title.isNotEmpty ? title : 'Checklist';
    ref.read(chatControllerProvider).shareChecklist(
          roomId: widget.roomId,
          title: resolvedTitle,
          items: validItems,
        );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final content = Column(
      children: [
        // Header Bar (only if not embedded)
        if (!widget.embedded) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(CupertinoIcons.xmark),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                Text(
                  t.chatCreateChecklist,
                  style: AppTypography.title3Emphasized.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 40),
              ],
            ),
          ),
          const Divider(height: 1),
        ],

          // Scrollable Form Content
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md + bottomInset,
              ),
              children: [
                // Title Field
                TextField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: t.chatChecklistTitleHint,
                    prefixIcon: const Icon(
                      CupertinoIcons.checkmark_rectangle,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: AppRadius.inputRadius,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.35),
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // Section Label
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.list_bullet,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      t.tasksAndItems,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // Dynamic Item Inputs
                ...List.generate(_itemControllers.length, (index) {
                  final controller = _itemControllers[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: controller,
                            decoration: InputDecoration(
                              hintText: '${t.chatChecklistTaskHint} ${index + 1}',
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        if (_itemControllers.length > 1) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(
                              CupertinoIcons.trash,
                              size: 18,
                              color: AppColors.error,
                            ),
                            onPressed: () => _removeItem(index),
                          ),
                        ],
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 4),

                // Add Item Button
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.buttonRadius,
                    ),
                  ),
                  onPressed: _addItem,
                  icon: const Icon(CupertinoIcons.plus, size: 16),
                  label: Text(t.chatChecklistAddItem),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Submit Button
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.buttonRadius,
                    ),
                  ),
                  onPressed: _submit,
                  icon: const Icon(CupertinoIcons.paperplane_fill, size: 18),
                  label: Text(
                    t.chatChecklistShare,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );

    if (widget.embedded) {
      return content;
    }

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: content,
    );
  }
}
