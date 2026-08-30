import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/collection_item.dart';
import '../providers/collections_provider.dart';

/// Modal dialog / sheet to create a new named (and optionally collaborative) collection.
class CreateCollectionDialog extends ConsumerStatefulWidget {
  const CreateCollectionDialog({
    super.key,
    this.initialItem,
  });

  final CollectionItem? initialItem;

  static Future<String?> show(
    BuildContext context, {
    CollectionItem? initialItem,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CreateCollectionDialog(initialItem: initialItem),
    );
  }

  @override
  ConsumerState<CreateCollectionDialog> createState() =>
      _CreateCollectionDialogState();
}

class _CreateCollectionDialogState
    extends ConsumerState<CreateCollectionDialog> {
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
      final controller = ref.read(collectionsControllerProvider);

      String? householdId;
      final collaboratorIds = <String>[];
      final collaborators = <String, Map<String, dynamic>>{};

      if (_isCollaborative && _includeHousehold && user?.currentHouseholdId != null && user!.currentHouseholdId!.isNotEmpty) {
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

      final collectionId = await controller.createCollection(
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
        Navigator.of(context).pop(collectionId);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating collection: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final hasHousehold = user?.currentHouseholdId != null &&
        user!.currentHouseholdId!.isNotEmpty;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: GlassContainer(
        borderRadius: AppRadius.sheetRadius,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'New Collection',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Title input
              AppTextField(
                controller: _titleController,
                autofocus: true,
                labelText: 'Collection Name',
                hintText: 'e.g. Sunday Meal Prep, Quick Bites',
                prefixIcon: CupertinoIcons.folder,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: AppSpacing.md),

              // Description input
              AppTextField(
                controller: _descController,
                labelText: 'Description (Optional)',
                hintText: 'What is this collection for?',
                prefixIcon: CupertinoIcons.text_quote,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.md),

              // Collaborative Switch
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  CupertinoIcons.person_2,
                  color: _isCollaborative
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                title: const Text('Collaborative Collection'),
                subtitle: const Text(
                  'Allow others to add recipes and bites to this board.',
                ),
                value: _isCollaborative,
                onChanged: (val) => setState(() => _isCollaborative = val),
              ),

              if (_isCollaborative && hasHousehold) ...[
                const SizedBox(height: AppSpacing.xs),
                CheckboxListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(CupertinoIcons.house),
                  title: const Text('Share with Household Kitchen'),
                  subtitle: const Text(
                    'Household members will automatically get edit access.',
                  ),
                  value: _includeHousehold,
                  onChanged: (val) =>
                      setState(() => _includeHousehold = val ?? true),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),

              // Create button
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _handleSubmit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(CupertinoIcons.checkmark_alt),
                label: Text(_isSubmitting ? 'Creating...' : 'Create Collection'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
