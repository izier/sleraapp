import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/step.dart';
import '../../domain/services/recipe_editor_preservation.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../providers/recipe_provider.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../widgets/recipe_editor_body.dart';
import '../widgets/step_sheet.dart';
import '../widgets/recipe_bulk_note_sheet.dart';
import '../providers/recipe_draft_provider.dart';

bool recipeEditorUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class RecipeEditorPage extends ConsumerStatefulWidget {
  const RecipeEditorPage({super.key, this.recipe});
  final Recipe? recipe;

  @override
  ConsumerState<RecipeEditorPage> createState() => _RecipeEditorPageState();
}

class _RecipeEditorPageState extends ConsumerState<RecipeEditorPage> {
  static const _unitOptions = [
    'g',
    'kg',
    'ml',
    'l',
    'pcs',
    'tbsp',
    'tsp',
    'cup',
    'lb',
    'oz',
    'pt',
    'qt',
    'gal',
    'pinch',
    'dash',
    'handful',
    'clove',
    'bunch',
    'pack',
    'can',
    'jar',
    'bottle',
    'slice',
    'butir',
    'siung',
    'ikat',
    'bungkus',
    'potong',
    'kaleng',
    'botol',
    'cubit',
    'genggam',
  ];

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _notes = TextEditingController();
  final _portionSize = TextEditingController();
  final _videoUrl = TextEditingController();
  final _picker = ImagePicker();

  var _servings = 1;
  List<Ingredient> ingredients = [];
  List<Step> steps = [];
  List<String> imageUrls = [];
  List<String> tags = [];

  @override
  void initState() {
    super.initState();
    _title.addListener(_updateDraft);
    _desc.addListener(_updateDraft);
    _notes.addListener(_updateDraft);
    _portionSize.addListener(_updateDraft);
    _videoUrl.addListener(_updateDraft);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  void _initializeData() {
    final r = widget.recipe ?? ref.read(recipeDraftProvider);
    if (r != null) {
      setState(() {
        _title.text = r.title;
        _desc.text = r.description;
        _notes.text = r.notes ?? '';
        _portionSize.text = r.portionSize ?? '';
        _videoUrl.text = r.videoUrl ?? '';
        _servings = r.servings;
        ingredients = List.from(r.ingredients);
        steps = normalizedSteps(r.steps);
        imageUrls = recipeEditorImageUrlsFor(r);
        tags = List.from(r.tags);
      });
    }
  }

  void _updateDraft() {
    if (widget.recipe != null) return; // Don't draft if editing existing

    final draft = _buildRecipe(
      authorId: ref.read(authStateProvider).value?.id ?? '',
    );
    ref.read(recipeDraftProvider.notifier).updateDraft(draft);
  }

  Recipe _buildRecipe({required String authorId, String id = ''}) {
    return buildRecipeEditorSnapshot(
      existing: widget.recipe,
      id: id,
      authorId: authorId,
      title: _title.text,
      description: _desc.text,
      notes: _notes.text,
      portionSize: _portionSize.text,
      videoUrl: _videoUrl.text,
      ingredients: ingredients,
      steps: normalizedSteps(steps),
      servings: _servings,
      editorImageUrls: imageUrls,
      tags: tags,
      languageCode: Localizations.localeOf(context).languageCode,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _notes.dispose();
    _portionSize.dispose();
    _videoUrl.dispose();
    super.dispose();
  }

  Future<void> _openIngredientSheet(AppLocalizations t, [int? index]) async {
    final existing = index == null ? null : ingredients[index];
    final data = await UnifiedItemSheet.show(
      context,
      title: index == null ? t.addIngredient : t.editIngredient,
      type: UnifiedItemType.recipe,
      initialName: existing?.name,
      initialQuantity: existing?.quantity,
      initialUnit: existing?.unit,
      initialNote: existing?.note,
      unitOptions: _unitOptions,
      isEditing: index != null,
    );

    if (!mounted || data == null) return;
    setState(() {
      final updated = [...ingredients];
      final name = data.name.trim();
      final ingredientId = existing?.ingredientId?.trim().isNotEmpty == true
          ? existing!.ingredientId!.trim()
          : PantryIngredientIds.localFromDisplayName(name);
      final ingredient = Ingredient(
        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.toLowerCase(),
        displayName: data.unit.isNotEmpty
            ? '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity} ${data.unit} $name'
            : '${data.quantity == data.quantity.toInt() ? data.quantity.toInt() : data.quantity} $name',
        quantity: data.quantity,
        unit: data.unit,
        note: data.note,
        ingredientId: ingredientId,
      );
      if (index == null) {
        updated.add(ingredient);
      } else {
        updated[index] = ingredient;
      }
      ingredients = updated;
    });
    _updateDraft();
  }

  Future<void> _openStepSheet(AppLocalizations t, [int? index]) async {
    final step = await AppBottomSheet.show<Step>(
      context: context,
      title: index == null ? t.addStep : t.editStep,
      child: StepSheet(
        t: t,
        index: index ?? steps.length,
        step: index == null ? null : steps[index],
      ),
    );

    if (!mounted || step == null) return;
    setState(() {
      final updated = [...steps];
      if (index == null) {
        updated.add(step);
      } else {
        updated[index] = step;
      }
      steps = normalizedSteps(updated);
    });
    _updateDraft();
  }

  Future<void> _openBulkNoteIngredients() async {
    final results = await RecipeBulkNoteSheet.showIngredients(context);
    if (!mounted || results == null || results.isEmpty) return;
    setState(() {
      ingredients = [...ingredients, ...results];
    });
    _updateDraft();
    SleraToast.success(context, 'Added ${results.length} ingredients from notes');
  }

  Future<void> _openBulkNoteSteps() async {
    final results = await RecipeBulkNoteSheet.showSteps(
      context,
      startStepIndex: steps.length,
    );
    if (!mounted || results == null || results.isEmpty) return;
    setState(() {
      steps = normalizedSteps([...steps, ...results]);
    });
    _updateDraft();
    SleraToast.success(context, 'Added ${results.length} steps from notes');
  }

  Future<void> _saveRecipe(AppLocalizations t, String authorId) async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final validationError = _recipeValidationError(t);
    if (validationError != null) {
      SleraToast.warning(context, validationError);
      return;
    }

    final existing = widget.recipe;
    final existingAuthorId = existing?.authorId;
    final recipe = _buildRecipe(
      authorId: existingAuthorId != null && existingAuthorId.isNotEmpty
          ? existingAuthorId
          : authorId,
      id: existing?.id ?? '',
    );

    final controller = ref.read(recipeControllerProvider.notifier);

    if (existing == null) {
      final id = await controller.create(recipe);
      if (!mounted) return;

      if (id == null) {
        final error = ref.read(recipeControllerProvider).error;
        SleraToast.error(context, error?.toString() ?? t.errorSomethingWentWrong);
        return;
      }

      ref.read(recipeDraftProvider.notifier).clearDraft();
      SleraToast.success(context, t.recipeSaved);
      context.pushReplacement(RouteNames.recipeDetailPath(id));
      return;
    }

    await controller.updateRecipe(recipe);
    if (!mounted) return;

    final state = ref.read(recipeControllerProvider);
    if (state.hasError) {
      SleraToast.error(context, state.error?.toString() ?? t.errorSomethingWentWrong);
      return;
    }

    SleraToast.success(context, t.recipeUpdated);
    context.pop();
  }

  String? _recipeValidationError(AppLocalizations t) {
    if (_title.text.trim().isEmpty) return t.errorEmptyTitle;
    if (ingredients.isEmpty) return t.errorEmptyIngredients;
    if (steps.isEmpty) return t.errorEmptySteps;
    return null;
  }

  void _removeIngredient(int index) {
    setState(() => ingredients = [...ingredients]..removeAt(index));
  }

  void _removeStep(int index) {
    final updated = [...steps]..removeAt(index);
    setState(() => steps = normalizedSteps(updated));
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = recipeEditorUsesBoundedContentForWidth(width);
    final t = AppLocalizations.of(context)!;
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final isSaving = ref.watch(
      recipeControllerProvider.select((s) => s.isLoading),
    );

    if (user == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.createRecipe),
            ),
            SliverFillRemaining(
              child: Center(
                child: authState.isLoading
                    ? const AppleLoadingIndicator()
                    : Text(t.notAuthenticated),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Theme.of(context).colorScheme.surface,
            scrolledUnderElevation: 3.0,
            leading: IconButton(
              icon: const Icon(CupertinoIcons.xmark),
              onPressed: () => context.pop(),
            ),
            title: Text(widget.recipe == null ? t.createRecipe : t.editRecipe),
            actions: [
              if (widget.recipe == null &&
                  ref.watch(recipeDraftProvider) != null)
                IconButton(
                  tooltip: t.clearDraft,
                  onPressed: () {
                    ref.read(recipeDraftProvider.notifier).clearDraft();
                    setState(() {
                      _title.clear();
                      _desc.clear();
                      _notes.clear();
                      _portionSize.clear();
                      _videoUrl.clear();
                      _servings = 1;
                      ingredients = [];
                      steps = [];
                      imageUrls = [];
                      tags = [];
                    });
                  },
                  icon: const Icon(CupertinoIcons.trash),
                ),
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: FilledButton(
                  onPressed: isSaving ? null : () => _saveRecipe(t, user.id),
                  child: isSaving
                      ? const AppleLoadingIndicator(
                          size: AppSpacing.lg,
                          color: AppColors.textOnPrimary,
                        )
                      : Text(t.saveRecipe),
                ),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.only(bottom: AppSpacing.huge),
            sliver: SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                maxWidth: isBounded ? null : double.infinity,
                padding: EdgeInsets.fromLTRB(
                  SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  AppSpacing.base,
                  SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  0,
                ),
                child: RecipeEditorBody(
                  formKey: _formKey,
                  titleController: _title,
                  descController: _desc,
                  notesController: _notes,
                  portionSizeController: _portionSize,
                  videoUrlController: _videoUrl,
                  servings: _servings,
                  ingredients: ingredients,
                  steps: steps,
                  imageUrls: imageUrls,
                  tags: tags,
                  isSaving: isSaving,
                  unitOptions: _unitOptions,
                  onServingsChanged: (v) => setState(() => _servings = v),
                  onAddIngredient: () => _openIngredientSheet(t),
                  onAddStep: () => _openStepSheet(t),
                  onNoteIngredient: _openBulkNoteIngredients,
                  onNoteStep: _openBulkNoteSteps,
                  onRemoveIngredient: _removeIngredient,
                  onRemoveStep: _removeStep,
                  onEditIngredient: (index) => _openIngredientSheet(t, index),
                  onEditStep: (index) => _openStepSheet(t, index),
                  onAddImage: () => _pickImage(),
                  onRemoveImage: (index) {
                    setState(() => imageUrls = [...imageUrls]..removeAt(index));
                    _updateDraft();
                  },
                  onAddTag: () {
                    _showTagPicker();
                  },
                  onRemoveTag: (index) {
                    setState(() => tags = [...tags]..removeAt(index));
                    _updateDraft();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final source = await AppBottomSheet.showImageSourcePicker(context);
    if (source != null) {
      final image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() => imageUrls = [...imageUrls, image.path]);
        _updateDraft();
      }
    }
  }

  void _showTagPicker() {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = TextEditingController();
    AdaptiveDialog.show(
      context,
      title: t.addTag,
      contentWidget: TextField(
        controller: controller,
        autofocus: true,
        style: AppTypography.subheadline,
        decoration: InputDecoration(
          hintText: t.tagHint,
          hintStyle: AppTypography.subheadline.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        onSubmitted: (val) {
          if (val.trim().isNotEmpty) {
            setState(() => tags = [...tags, val.trim().toLowerCase()]);
            _updateDraft();
          }
          Navigator.pop(context);
        },
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () {
            if (controller.text.trim().isNotEmpty) {
              setState(
                () => tags = [...tags, controller.text.trim().toLowerCase()],
              );
              _updateDraft();
            }
            Navigator.pop(context);
          },
          child: Text(t.save),
        ),
      ],
    );
  }
}
