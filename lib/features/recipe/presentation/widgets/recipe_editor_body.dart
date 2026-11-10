import 'package:slera/app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;

import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';
import 'editor_list_items.dart';
import 'editor_section_header.dart';
import '../../../../shared/widgets/inputs/app_dropdown.dart';

class RecipeEditorBody extends StatelessWidget {
  const RecipeEditorBody({
    super.key,
    required this.formKey,
    required this.titleController,
    required this.descController,
    required this.notesController,
    required this.portionSizeController,
    required this.videoUrlController,
    required this.servings,
    required this.ingredients,
    required this.steps,
    required this.isSaving,
    required this.unitOptions,
    required this.imageUrls,
    required this.tags,
    required this.onServingsChanged,
    required this.onAddIngredient,
    required this.onAddStep,
    this.onNoteIngredient,
    this.onNoteStep,
    required this.onRemoveIngredient,
    required this.onRemoveStep,
    required this.onEditIngredient,
    required this.onEditStep,
    required this.onAddImage,
    required this.onRemoveImage,
    required this.onAddTag,
    required this.onRemoveTag,
  });
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController descController;
  final TextEditingController notesController;
  final TextEditingController portionSizeController;
  final TextEditingController videoUrlController;
  final int servings;
  final List<Ingredient> ingredients;
  final List<Step> steps;
  final List<String> imageUrls;
  final List<String> tags;
  final bool isSaving;
  final List<String> unitOptions;
  final ValueChanged<int> onServingsChanged;
  final VoidCallback onAddIngredient;
  final VoidCallback onAddStep;
  final VoidCallback? onNoteIngredient;
  final VoidCallback? onNoteStep;
  final ValueChanged<int> onRemoveIngredient;
  final ValueChanged<int> onRemoveStep;
  final ValueChanged<int> onEditIngredient;
  final ValueChanged<int> onEditStep;
  final VoidCallback onAddImage;
  final ValueChanged<int> onRemoveImage;
  final VoidCallback onAddTag;
  final ValueChanged<int> onRemoveTag;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorSectionHeader(title: t.recipeBasics),
          const SizedBox(height: AppSpacing.md),
          _ImagePickerSection(
            imageUrls: imageUrls,
            onAdd: onAddImage,
            onRemove: onRemoveImage,
            t: t,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: titleController,
            textInputAction: TextInputAction.next,
            style: AppTypography.title2Emphasized,
            decoration: InputDecoration(
              labelText: t.recipeTitle,
              labelStyle: AppTypography.subheadlineEmphasized,
              hintText: t.recipeTitleHint,
              hintStyle: AppTypography.title2Emphasized.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.5,
                ),
              ),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? t.errorEmptyTitle
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: descController,
            maxLines: 2,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              labelText: t.description,
              labelStyle: AppTypography.subheadlineEmphasized,
              hintText: t.descriptionHint,
              hintStyle: AppTypography.subheadline.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: AppDropdown<int>(
                  value: servings,
                  labelText: t.servings,
                  items: [
                    for (var i = 1; i <= 4; i++)
                      DropdownMenuItem(value: i, child: Text(i.toString())),
                    DropdownMenuItem(value: -1, child: Text(t.customServings)),
                  ],
                  onChanged: isSaving
                      ? null
                      : (v) {
                          if (v == null) return;
                          if (v == -1) {
                            _showCustomServingsDialog(
                              context,
                              servings,
                              onServingsChanged,
                            );
                          } else {
                            onServingsChanged(v);
                          }
                        },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.portionSize,
                      style: AppTypography.footnote.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: portionSizeController,
                      style: AppTypography.subheadline,
                      decoration: InputDecoration(
                        hintText: t.portionSizeHint,
                        hintStyle: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: notesController,
            maxLines: 2,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              labelText: t.recipeNotes,
              labelStyle: AppTypography.subheadlineEmphasized,
              hintText: t.recipeNotesHint,
              hintStyle: AppTypography.subheadline.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: videoUrlController,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              labelText: t.recipeVideoUrl,
              labelStyle: AppTypography.subheadlineEmphasized,
              hintText: t.videoUrlHint,
              hintStyle: AppTypography.subheadline.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          EditorSectionHeader(title: t.tagsAndCategories),
          const SizedBox(height: AppSpacing.base),
          _TagsSection(
            tags: tags,
            onAdd: onAddTag,
            onRemove: onRemoveTag,
            t: t,
          ),
          const SizedBox(height: AppSpacing.sectionSpacing),
          EditorSectionHeader(
            title: t.ingredients,
            count: ingredients.length,
            tooltip: t.addIngredient,
            onAdd: isSaving ? null : onAddIngredient,
            onNote: isSaving ? null : onNoteIngredient,
            noteTooltip: 'Note / Paste Ingredients',
          ),
          const SizedBox(height: AppSpacing.base),
          ...buildIngredientTiles(
            context: context,
            t: t,
            ingredients: ingredients,
            onRemove: onRemoveIngredient,
            onEdit: onEditIngredient,
            onNote: isSaving ? null : onNoteIngredient,
          ),
          const SizedBox(height: AppSpacing.sectionSpacing),
          EditorSectionHeader(
            title: t.steps,
            count: steps.length,
            tooltip: t.addStep,
            onAdd: isSaving ? null : onAddStep,
            onNote: isSaving ? null : onNoteStep,
            noteTooltip: 'Note / Paste Steps',
          ),
          const SizedBox(height: AppSpacing.base),
          ...buildStepTiles(
            context: context,
            t: t,
            steps: steps,
            onRemove: onRemoveStep,
            onEdit: onEditStep,
            onNote: isSaving ? null : onNoteStep,
          ),
        ],
      ),
    );
  }

  void _showCustomServingsDialog(
    BuildContext context,
    int current,
    ValueChanged<int> onChanged,
  ) {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: current.toString());
    AdaptiveDialog.show(
      context,
      title: t.customServings,
      contentWidget: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(hintText: t.enterServings),
        autofocus: true,
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () {
            final val = int.tryParse(controller.text);
            if (val != null && val > 0) {
              onChanged(val);
            }
            Navigator.pop(context);
          },
          child: Text(t.save),
        ),
      ],
    );
  }
}

class _ImagePickerSection extends StatelessWidget {
  const _ImagePickerSection({
    required this.imageUrls,
    required this.onAdd,
    required this.onRemove,
    required this.t,
  });

  final List<String> imageUrls;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: Row(
            children: [
              ...imageUrls.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Stack(
                    children: [
                      RecipeImage(
                        url: entry.value,
                        width: 100,
                        height: 100,
                        borderRadius: BorderRadius.circular(12),
                        enableFullscreen: true,
                        galleryUrls: imageUrls,
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => onRemove(entry.key),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColors.overlayMid,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              CupertinoIcons.xmark,
                              size: 12,
                              color: AppColors.textOnDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.camera,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.upload,
                        style: AppTypography.footnoteEmphasized.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TagsSection extends StatelessWidget {
  const _TagsSection({
    required this.tags,
    required this.onAdd,
    required this.onRemove,
    required this.t,
  });

  final List<String> tags;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            ...tags.asMap().entries.map((entry) {
              final tag = entry.value;
              final capitalized = tag.isEmpty
                  ? tag
                  : tag[0].toUpperCase() + tag.substring(1);
              return InputChip(
                label: Text(capitalized, style: AppTypography.footnote),
                onDeleted: () => onRemove(entry.key),
                deleteIconColor: theme.colorScheme.error,
                visualDensity: VisualDensity.compact,
              );
            }),
            ActionChip(
              avatar: const Icon(CupertinoIcons.add, size: 14),
              label: Text(t.addTag, style: AppTypography.footnote),
              onPressed: onAdd,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ],
    );
  }
}
