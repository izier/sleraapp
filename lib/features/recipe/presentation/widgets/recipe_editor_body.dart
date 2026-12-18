import 'package:slera/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart' hide Step;

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/inputs/app_dropdown.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/slera_text_input_dialog.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';
import 'editor_list_items.dart';
import 'editor_section_header.dart';

class RecipeEditorBody extends StatelessWidget {
  const RecipeEditorBody({
    super.key,
    required this.formKey,
    required this.titleController,
    required this.descController,
    required this.notesController,
    required this.portionSizeController,
    required this.videoUrlController,
    this.caloriesController,
    this.proteinController,
    this.carbsController,
    this.fatController,
    this.fiberController,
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
    this.visibility = 'public',
    this.allowPublicVisibility = true,
    this.onVisibilityChanged,
  });
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController descController;
  final TextEditingController notesController;
  final TextEditingController portionSizeController;
  final TextEditingController videoUrlController;
  final TextEditingController? caloriesController;
  final TextEditingController? proteinController;
  final TextEditingController? carbsController;
  final TextEditingController? fatController;
  final TextEditingController? fiberController;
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
  final String visibility;
  final bool allowPublicVisibility;
  final ValueChanged<String>? onVisibilityChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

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
          AppTextFormField(
            controller: titleController,
            textInputAction: TextInputAction.next,
            labelText: t.recipeTitle,
            hintText: t.recipeTitleHint,
            validator: (value) => value == null || value.trim().isEmpty
                ? t.errorEmptyTitle
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextFormField(
            controller: descController,
            maxLines: 2,
            labelText: t.description,
            hintText: t.descriptionHint,
          ),
          const SizedBox(height: AppSpacing.md),
          Builder(
            builder: (context) {
              final isMini = SleraBreakpoints.of(context).isMini;
              final effectiveServings = servings < 1 ? 1 : servings;
              final servingsDropdown = AppDropdown<int>(
                key: ValueKey(effectiveServings),
                value: effectiveServings,
                labelText: t.servings,
                items: [
                  for (var i = 1; i <= 4; i++)
                    DropdownMenuItem(value: i, child: Text(i.toString())),
                  if (effectiveServings > 4)
                    DropdownMenuItem(
                      value: effectiveServings,
                      child: Text(effectiveServings.toString()),
                    ),
                  DropdownMenuItem(
                    value: -1,
                    child: Text(
                      t.customServings,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: isSaving
                    ? null
                    : (v) {
                        if (v == null) return;
                        if (v == -1) {
                          _showCustomServingsDialog(
                            context,
                            effectiveServings,
                            onServingsChanged,
                          );
                        } else {
                          onServingsChanged(v);
                        }
                      },
              );
              final portionSizeField = AppTextFormField(
                controller: portionSizeController,
                labelText: t.portionSize,
                hintText: t.portionSizeHint,
              );
              if (isMini) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    servingsDropdown,
                    const SizedBox(height: AppSpacing.md),
                    portionSizeField,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: servingsDropdown),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(flex: 3, child: portionSizeField),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextFormField(
            controller: notesController,
            maxLines: 2,
            labelText: t.recipeNotes,
            hintText: t.recipeNotesHint,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextFormField(
            controller: videoUrlController,
            keyboardType: TextInputType.url,
            labelText: t.recipeVideoUrl,
            hintText: t.videoUrlHint,
          ),
          const SizedBox(height: AppSpacing.md),
          Builder(
            builder: (context) {
              final ext = AppThemeExtension.of(context);
              final normalizedVisibility =
                  (visibility == 'public' ||
                      visibility == 'private' ||
                      visibility == 'draft')
                  ? visibility
                  : 'public';
              final canShowPublic =
                  allowPublicVisibility || normalizedVisibility == 'public';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppDropdown<String>(
                    key: ValueKey('${normalizedVisibility}_$canShowPublic'),
                    value: normalizedVisibility,
                    labelText: t.visibilityLabel,
                    items: [
                      if (canShowPublic)
                        DropdownMenuItem(
                          value: 'public',
                          child: Text(
                            t.visibilityPublic,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      DropdownMenuItem(
                        value: 'private',
                        child: Text(
                          t.visibilityPrivate,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'draft',
                        child: Text(
                          t.visibilityDraft,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    onChanged: isSaving
                        ? null
                        : (v) {
                            if (v != null) onVisibilityChanged?.call(v);
                          },
                  ),
                  if (!allowPublicVisibility) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      t.importedRecipeVisibilityHint,
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                ],
              );
            },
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
          if (caloriesController != null ||
              proteinController != null ||
              carbsController != null ||
              fatController != null ||
              fiberController != null) ...[
            const SizedBox(height: AppSpacing.sectionSpacing),
            _NutritionEditorSection(
              t: t,
              isSaving: isSaving,
              caloriesController: caloriesController,
              proteinController: proteinController,
              carbsController: carbsController,
              fatController: fatController,
              fiberController: fiberController,
            ),
          ],
          const SizedBox(height: AppSpacing.sectionSpacing),
          EditorSectionHeader(
            title: t.ingredients,
            count: ingredients.length,
            tooltip: t.notePasteIngredients,
            onAdd: isSaving ? null : onAddIngredient,
          ),
          const SizedBox(height: AppSpacing.base),
          ...buildIngredientTiles(
            context: context,
            t: t,
            ingredients: ingredients,
            onRemove: onRemoveIngredient,
            onEdit: onEditIngredient,
            onNote: isSaving ? null : onAddIngredient,
          ),
          const SizedBox(height: AppSpacing.sectionSpacing),
          EditorSectionHeader(
            title: t.steps,
            count: steps.length,
            tooltip: t.notePasteSteps,
            onAdd: isSaving ? null : onAddStep,
          ),
          const SizedBox(height: AppSpacing.base),
          ...buildStepTiles(
            context: context,
            t: t,
            steps: steps,
            onRemove: onRemoveStep,
            onEdit: onEditStep,
            onNote: isSaving ? null : onAddStep,
          ),
        ],
      ),
    );
  }

  Future<void> _showCustomServingsDialog(
    BuildContext context,
    int current,
    ValueChanged<int> onChanged,
  ) async {
    final t = AppLocalizations.of(context)!;
    final raw = await showSleraTextInputDialog(
      context,
      title: t.customServings,
      hintText: t.enterServings,
      cancelLabel: t.cancel,
      confirmLabel: t.save,
      initialValue: current.toString(),
      keyboardType: TextInputType.number,
      textCapitalization: TextCapitalization.none,
      validator: (val) {
        final parsed = int.tryParse(val?.trim() ?? '');
        if (parsed == null || parsed <= 0) return t.enterServings;
        return null;
      },
    );
    if (raw == null) return;
    final parsed = int.tryParse(raw);
    if (parsed != null && parsed > 0) {
      onChanged(parsed);
    }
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
    final ext = AppThemeExtension.of(context);
    final tileSize = SleraBreakpoints.of(context).isMini ? 88.0 : 100.0;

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
                        width: tileSize,
                        height: tileSize,
                        borderRadius: AppRadius.mdRadius,
                        enableFullscreen: true,
                        galleryUrls: imageUrls,
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onRemove(entry.key),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.xs),
                              decoration: const BoxDecoration(
                                color: AppColors.overlayMid,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.close,
                                size: AppIconSize.micro,
                                color: AppColors.textOnDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              SleraCard.outlined(
                width: tileSize,
                height: tileSize,
                borderRadius: AppRadius.card,
                padding: EdgeInsets.zero,
                onTap: onAdd,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(
                      AppIcons.camera,
                      color: ext.primaryText,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      t.upload,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ],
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
    final ext = AppThemeExtension.of(context);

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
                label: Text(
                  capitalized,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnote,
                ),
                onDeleted: () => onRemove(entry.key),
                deleteIconColor: ext.errorText,
                visualDensity: VisualDensity.compact,
              );
            }),
            SleraFilterChip(
              appIcon: AppIcons.add,
              label: t.addTag,
              selected: false,
              onSelected: onAdd,
            ),
          ],
        ),
      ],
    );
  }
}

class _NutritionEditorSection extends StatelessWidget {
  const _NutritionEditorSection({
    required this.t,
    required this.isSaving,
    this.caloriesController,
    this.proteinController,
    this.carbsController,
    this.fatController,
    this.fiberController,
  });

  final AppLocalizations t;
  final bool isSaving;
  final TextEditingController? caloriesController;
  final TextEditingController? proteinController;
  final TextEditingController? carbsController;
  final TextEditingController? fatController;
  final TextEditingController? fiberController;

  String? _validateNonNegative(String? raw, double max) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed.replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite || parsed < 0 || parsed > max) {
      return t.errorInvalidQuantity;
    }
    return null;
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required double max,
  }) {
    return AppTextFormField(
      controller: controller,
      enabled: !isSaving,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      labelText: label,
      suffixText: suffix,
      validator: (v) => _validateNonNegative(v, max),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMini = SleraBreakpoints.of(context).isMini;
    final fields = <Widget>[
      if (caloriesController != null)
        _field(
          controller: caloriesController!,
          label: t.calories,
          suffix: 'kcal',
          max: 100000,
        ),
      if (proteinController != null)
        _field(
          controller: proteinController!,
          label: t.protein,
          suffix: 'g',
          max: 10000,
        ),
      if (carbsController != null)
        _field(
          controller: carbsController!,
          label: t.carbs,
          suffix: 'g',
          max: 10000,
        ),
      if (fatController != null)
        _field(
          controller: fatController!,
          label: t.fat,
          suffix: 'g',
          max: 10000,
        ),
      if (fiberController != null)
        _field(
          controller: fiberController!,
          label: t.fiber,
          suffix: 'g',
          max: 5000,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorSectionHeader(title: '${t.nutritionFacts} (${t.perServing})'),
        const SizedBox(height: AppSpacing.base),
        if (isMini)
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            fields[i],
          ]
        else
          for (var i = 0; i < fields.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: fields[i]),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: i + 1 < fields.length
                      ? fields[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
      ],
    );
  }
}
