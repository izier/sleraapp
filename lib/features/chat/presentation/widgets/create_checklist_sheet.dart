import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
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
    final ext = AppThemeExtension.of(context);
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
                SleraIconButton.ghost(
                  appIcon: AppIcons.close,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                Text(
                  t.chatCreateChecklist,
                  style: AppTypography.title3Emphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 40),
              ],
            ),
          ),
          Divider(height: 1, color: ext.dividerColor),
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
              AppTextField(
                controller: _titleController,
                labelText: t.chatChecklistTitleHint,
                hintText: t.chatChecklistTitleHint,
                prefixAppIcon: AppIcons.checkSquare,
              ),

              const SizedBox(height: AppSpacing.lg),

              // Section Label
              Row(
                children: [
                  AppIcon(
                    AppIcons.list,
                    size: AppIconSize.inline,
                    color: ext.primaryText,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    t.tasksAndItems,
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: ext.textSecondary,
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
                            color: ext.borderHairline,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${index + 1}',
                          style: AppTypography.caption1Emphasized
                              .copyWith(color: ext.textSecondary)
                              .tabularFigures(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppTextField(
                          controller: controller,
                          hintText: '${t.chatChecklistTaskHint} ${index + 1}',
                        ),
                      ),
                      if (_itemControllers.length > 1) ...[
                        const SizedBox(width: AppSpacing.xs),
                        SleraIconButton.ghost(
                          size: SleraIconButtonSize.small,
                          appIcon: AppIcons.delete,
                          iconColor: ext.errorText,
                          onPressed: () => _removeItem(index),
                        ),
                      ],
                    ],
                  ),
                );
              }),

              const SizedBox(height: AppSpacing.xs),

              // Add Item Button
              SleraButton.outlined(
                width: double.infinity,
                icon: const AppIcon(AppIcons.add, size: AppIconSize.inline),
                label: t.chatChecklistAddItem,
                onPressed: _addItem,
              ),

              const SizedBox(height: AppSpacing.xl),

              // Submit Button
              SleraButton.filled(
                size: SleraButtonSize.large,
                width: double.infinity,
                icon: const AppIcon(
                  AppIcons.send,
                  selected: true,
                  size: AppIconSize.inline,
                  color: AppColors.textOnPrimary,
                ),
                label: t.chatChecklistShare,
                onPressed: _submit,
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
