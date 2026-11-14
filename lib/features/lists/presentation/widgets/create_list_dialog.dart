import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/slera_list_item.dart';
import '../providers/lists_provider.dart';
import '../../../../l10n/app_localizations.dart';

/// Modal dialog / sheet to create a new named (and optionally collaborative) list.
class CreateListDialog extends ConsumerStatefulWidget {
  const CreateListDialog({
    super.key,
    this.initialItem,
  });

  final SleraListItem? initialItem;

  static Future<String?> show(
    BuildContext context, {
    SleraListItem? initialItem,
  }) {
    final t = AppLocalizations.of(context);
    return AppBottomSheet.show<String>(
      context: context,
      title: t?.newCollection ?? 'New Collection',
      child: CreateListDialog(initialItem: initialItem),
    );
  }

  @override
  ConsumerState<CreateListDialog> createState() => _CreateListDialogState();
}

class _CreateListDialogState extends ConsumerState<CreateListDialog> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  bool _isCollaborative = false;
  bool _includeHousehold = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(authStateProvider).value;
      final controller = ref.read(listsControllerProvider);

      String? householdId;
      final collaboratorIds = <String>[];
      final collaborators = <String, Map<String, dynamic>>{};

      if (_isCollaborative &&
          _includeHousehold &&
          user?.currentHouseholdId != null &&
          user!.currentHouseholdId!.isNotEmpty) {
        householdId = user.currentHouseholdId;
        try {
          final hDoc = await FirebaseFirestore.instance
              .collection('households')
              .doc(householdId)
              .get();
          if (hDoc.exists && hDoc.data() != null) {
            final data = hDoc.data()!;
            final memberIds = List<String>.from(data['memberIds'] ?? []);
            for (final mId in memberIds) {
              collaboratorIds.add(mId);
            }
          }
        } catch (_) {}
      }

      final listId = await controller.createList(
        title: title,
        description: _descController.text.trim().isNotEmpty
            ? _descController.text.trim()
            : null,
        isCollaborative: _isCollaborative,
        householdId: householdId,
        collaboratorIds: collaboratorIds,
        collaborators: collaborators,
        coverImageUrl: widget.initialItem?.thumbnailUrl,
        initialItem: widget.initialItem,
      );

      if (mounted) {
        Navigator.of(context).pop(listId);
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context);
        final errText = t != null
            ? t.errorCreatingCollection(e.toString())
            : 'Error creating list: $e';
        SleraToast.error(context, errText);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final hasHousehold = user?.currentHouseholdId != null &&
        user!.currentHouseholdId!.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Title input
        AppTextField(
          controller: _titleController,
          autofocus: true,
          labelText: t.collectionNameLabel,
          hintText: t.collectionNameHint,
          prefixIcon: AppIcons.list.outline,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: AppSpacing.md),

        // Description input
        AppTextField(
          controller: _descController,
          labelText: t.collectionDescriptionLabel,
          hintText: t.collectionDescriptionHint,
          prefixIcon: AppIcons.docText.outline,
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),

        // Collaborative Switch
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          secondary: AppIcon(
            AppIcons.people,
            selected: _isCollaborative,
            color: _isCollaborative
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
          title: Text(t.collaborativeCollectionTitle),
          subtitle: Text(
            t.collabListSubtitle,
          ),
          value: _isCollaborative,
          onChanged: (val) => setState(() => _isCollaborative = val),
        ),

        if (_isCollaborative && hasHousehold) ...[
          const SizedBox(height: AppSpacing.xs),
          CheckboxListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: const AppIcon(AppIcons.home),
            title: Text(t.shareWithHouseholdTitle),
            subtitle: Text(
              t.householdListSubtitle,
            ),
            value: _includeHousehold,
            onChanged: (val) =>
                setState(() => _includeHousehold = val ?? true),
          ),
        ],

        const SizedBox(height: AppSpacing.lg),

        // Create button
        SleraButton.filled(
          onPressed: _isSubmitting ? null : _handleSubmit,
          isLoading: _isSubmitting,
          icon: const AppIcon(AppIcons.check, size: AppIconSize.inline),
          label: _isSubmitting ? t.creatingAction : t.newCollectionAction,
          width: double.infinity,
        ),
            ],
    );
  }
}
