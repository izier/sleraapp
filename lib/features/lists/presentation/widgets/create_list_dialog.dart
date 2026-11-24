import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_dropdown.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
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
  String _visibility = 'private';
  bool _isSubmitting = false;
  String? _titleError;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final title = _titleController.text.trim();
    if (_isSubmitting) return;
    if (title.isEmpty) {
      setState(() {
        _titleError = AppLocalizations.of(context)!.collectionNameHint;
      });
      return;
    }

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
        visibility: _visibility,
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
    final ext = AppThemeExtension.of(context);
    final hasHousehold = ref.watch(
      currentUserHouseholdKeyProvider.select(
        (key) => key?.currentHouseholdId?.isNotEmpty ?? false,
      ),
    );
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
          errorText: _titleError,
          prefixAppIcon: AppIcons.list,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_titleError != null) setState(() => _titleError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),

        // Description input
        AppTextField(
          controller: _descController,
          labelText: t.collectionDescriptionLabel,
          hintText: t.collectionDescriptionHint,
          prefixAppIcon: AppIcons.docText,
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),

        // Visibility selector
        AppDropdown<String>(
          key: ValueKey(_visibility),
          value: _visibility,
          labelText: t.visibilityLabel,
          items: [
            DropdownMenuItem(
              value: 'private',
              child: Text(t.visibilityPrivate),
            ),
            DropdownMenuItem(
              value: 'shared',
              child: Text(t.visibilityShared),
            ),
            DropdownMenuItem(
              value: 'public',
              child: Text(t.visibilityPublic),
            ),
          ],
          onChanged: (val) {
            if (val == null) return;
            setState(() {
              _visibility = val;
              if (val == 'shared') {
                _isCollaborative = true;
              }
            });
          },
        ),
        const SizedBox(height: AppSpacing.md),

        // Collaboration & Household Sharing Options
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.people,
              leadingTone: _isCollaborative ? ext.primaryText : null,
              title: t.collaborativeCollectionTitle,
              subtitle: t.collabListSubtitle,
              onTap: () => setState(() {
                _isCollaborative = !_isCollaborative;
                if (_isCollaborative && _visibility == 'private') {
                  _visibility = 'shared';
                } else if (!_isCollaborative && _visibility == 'shared') {
                  _visibility = 'private';
                }
              }),
              trailing: Switch.adaptive(
                value: _isCollaborative,
                onChanged: (val) => setState(() {
                  _isCollaborative = val;
                  if (val && _visibility == 'private') {
                    _visibility = 'shared';
                  } else if (!val && _visibility == 'shared') {
                    _visibility = 'private';
                  }
                }),
              ),
            ),
            if (_isCollaborative && hasHousehold)
              SleraListTile(
                leadingIcon: AppIcons.home,
                leadingTone: _includeHousehold ? ext.primaryText : null,
                title: t.shareWithHouseholdTitle,
                subtitle: t.householdListSubtitle,
                onTap: () =>
                    setState(() => _includeHousehold = !_includeHousehold),
                trailing: Checkbox.adaptive(
                  value: _includeHousehold,
                  onChanged: (val) =>
                      setState(() => _includeHousehold = val ?? true),
                ),
              ),
          ],
        ),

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
