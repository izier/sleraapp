import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/slera_text_input_dialog.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../app/router/route_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_bottom_action_bar.dart';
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
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  final _fiber = TextEditingController();
  final _picker = ImagePicker();

  var _servings = 1;
  var _visibility = 'public';
  var _isHydrating = false;
  var _hasUnsavedChanges = false;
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
    _calories.addListener(_updateDraft);
    _protein.addListener(_updateDraft);
    _carbs.addListener(_updateDraft);
    _fat.addListener(_updateDraft);
    _fiber.addListener(_updateDraft);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  void _initializeData() {
    final r = widget.recipe ?? ref.read(recipeDraftProvider);
    if (r != null) {
      _isHydrating = true;
      setState(() {
        _title.text = r.title;
        _desc.text = r.description;
        _notes.text = r.notes ?? '';
        _portionSize.text = r.portionSize ?? '';
        _videoUrl.text = r.videoUrl ?? '';
        _calories.text = formatRecipeEditorNutritionNumber(
          r.nutrition?.calories,
        );
        _protein.text = formatRecipeEditorNutritionNumber(r.nutrition?.protein);
        _carbs.text = formatRecipeEditorNutritionNumber(
          r.nutrition?.carbohydrates,
        );
        _fat.text = formatRecipeEditorNutritionNumber(r.nutrition?.fat);
        _fiber.text = formatRecipeEditorNutritionNumber(r.nutrition?.fiber);
        _servings = r.servings < 1 ? 1 : r.servings;
        _visibility =
            (r.visibility == 'public' ||
                r.visibility == 'private' ||
                r.visibility == 'draft')
            ? r.visibility
            : 'public';
        ingredients = List.from(r.ingredients);
        steps = normalizedSteps(r.steps);
        imageUrls = recipeEditorImageUrlsFor(r);
        tags = List.from(r.tags);
        _hasUnsavedChanges = false;
      });
      _isHydrating = false;
    }
  }

  void _updateDraft() {
    if (_isHydrating) return;
    if (!_hasUnsavedChanges) {
      setState(() => _hasUnsavedChanges = true);
    }
    if (widget.recipe != null) return; // Don't draft if editing existing

    final draft = _buildRecipe(
      authorId: ref.read(authStateProvider).value?.id ?? '',
    );
    ref.read(recipeDraftProvider.notifier).updateDraft(draft);
  }

  Recipe _buildRecipe({required String authorId, String id = ''}) {
    final resolvedNutrition = resolveRecipeEditorNutrition(
      existing: widget.recipe?.nutrition,
      caloriesText: _calories.text,
      proteinText: _protein.text,
      carbohydratesText: _carbs.text,
      fatText: _fat.text,
      fiberText: _fiber.text,
      portionSize: _portionSize.text,
    );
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
      visibility: _visibility,
      nutrition: resolvedNutrition.nutrition,
      clearNutrition: resolvedNutrition.clearNutrition,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _notes.dispose();
    _portionSize.dispose();
    _videoUrl.dispose();
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    _fiber.dispose();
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
    final t = AppLocalizations.of(context)!;
    setState(() {
      ingredients = [...ingredients, ...results];
    });
    _updateDraft();
    SleraToast.success(context, t.addedIngredientsFromNotes(results.length));
  }

  Future<void> _openBulkNoteSteps() async {
    final results = await RecipeBulkNoteSheet.showSteps(
      context,
      startStepIndex: steps.length,
    );
    if (!mounted || results == null || results.isEmpty) return;
    final t = AppLocalizations.of(context)!;
    setState(() {
      steps = normalizedSteps([...steps, ...results]);
    });
    _updateDraft();
    SleraToast.success(context, t.addedStepsFromNotes(results.length));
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
      _hasUnsavedChanges = false;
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

    setState(() => _hasUnsavedChanges = false);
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
    _updateDraft();
  }

  void _removeStep(int index) {
    final updated = [...steps]..removeAt(index);
    setState(() => steps = normalizedSteps(updated));
    _updateDraft();
  }

  Future<void> _confirmDiscardAndPop() async {
    final t = AppLocalizations.of(context)!;
    final discard = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.discardChangesTitle,
      message: t.discardChangesMessage,
      confirmLabel: t.discardChangesAction,
      cancelLabel: t.cancel,
      isDestructive: true,
    );
    if (discard == true && mounted) {
      setState(() => _hasUnsavedChanges = false);
      if (context.mounted) {
        context.pop();
      }
    }
  }

  Future<void> _confirmClearDraft() async {
    final t = AppLocalizations.of(context)!;
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.clearDraft,
      message: t.clearDraftConfirmation,
      confirmLabel: t.clearDraft,
      cancelLabel: t.cancel,
      isDestructive: true,
    );
    if (confirm != true || !mounted) return;

    _isHydrating = true;
    ref.read(recipeDraftProvider.notifier).clearDraft();
    setState(() {
      _title.clear();
      _desc.clear();
      _notes.clear();
      _portionSize.clear();
      _videoUrl.clear();
      _calories.clear();
      _protein.clear();
      _carbs.clear();
      _fat.clear();
      _fiber.clear();
      _servings = 1;
      _visibility = 'public';
      ingredients = [];
      steps = [];
      imageUrls = [];
      tags = [];
      _hasUnsavedChanges = false;
    });
    _isHydrating = false;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = recipeEditorUsesBoundedContentForWidth(width);
    const editorMaxWidth = 800.0;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      width,
      compactPadding: AppSpacing.screenPadding,
    );
    final t = AppLocalizations.of(context)!;
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final isSaving = ref.watch(
      recipeControllerProvider.select((s) => s.isLoading),
    );

    final ext = AppThemeExtension.of(context);

    if (user == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              leading: const SleraBackButton(),
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              title: Text(
                t.createRecipe,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(sidePadding),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isBounded ? editorMaxWidth : double.infinity,
                    ),
                    child: authState.isLoading
                        ? const AppleLoadingIndicator()
                        : AppEmptyState.empty(
                            iconPair: AppIcons.lock,
                            title: t.notAuthenticated,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final hasDraft =
        widget.recipe == null && ref.watch(recipeDraftProvider) != null;

    return PopScope(
      canPop: widget.recipe == null || !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _confirmDiscardAndPop();
      },
      child: Scaffold(
        bottomNavigationBar: SleraBottomActionBar(
          child: AdaptiveContentWidth(
            maxWidth: isBounded ? editorMaxWidth : double.infinity,
            child: SleraButton.filled(
              onPressed: isSaving ? null : () => _saveRecipe(t, user.id),
              isLoading: isSaving,
              label: t.saveRecipe,
              width: double.infinity,
            ),
          ),
        ),
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              leading: SleraBackButton(
                appIcon: AppIcons.close,
                onPressed: () {
                  if (widget.recipe != null && _hasUnsavedChanges) {
                    _confirmDiscardAndPop();
                  } else {
                    context.pop();
                  }
                },
              ),
              title: Text(
                widget.recipe == null ? t.createRecipe : t.editRecipe,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                if (hasDraft) ...[
                  SleraIconButton.tonal(
                    tooltip: t.clearDraft,
                    onPressed: _confirmClearDraft,
                    appIcon: AppIcons.delete,
                  ),
                  SizedBox(width: sidePadding - 4),
                ],
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              sliver: SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  maxWidth: isBounded ? editorMaxWidth : double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    sidePadding,
                    AppSpacing.base,
                    sidePadding,
                    0,
                  ),
                  child: RecipeEditorBody(
                    formKey: _formKey,
                    titleController: _title,
                    descController: _desc,
                    notesController: _notes,
                    portionSizeController: _portionSize,
                    videoUrlController: _videoUrl,
                    caloriesController: _calories,
                    proteinController: _protein,
                    carbsController: _carbs,
                    fatController: _fat,
                    fiberController: _fiber,
                    servings: _servings,
                    ingredients: ingredients,
                    steps: steps,
                    imageUrls: imageUrls,
                    tags: tags,
                    visibility: _visibility,
                    allowPublicVisibility:
                        widget.recipe?.sourceType != 'imported' ||
                        widget.recipe?.visibility == 'public',
                    isSaving: isSaving,
                    unitOptions: _unitOptions,
                    onVisibilityChanged: (v) {
                      setState(() => _visibility = v);
                      _updateDraft();
                    },
                    onServingsChanged: (v) {
                      setState(() => _servings = v);
                      _updateDraft();
                    },
                    onAddIngredient: _openBulkNoteIngredients,
                    onAddStep: _openBulkNoteSteps,
                    onRemoveIngredient: _removeIngredient,
                    onRemoveStep: _removeStep,
                    onEditIngredient: (index) => _openIngredientSheet(t, index),
                    onEditStep: (index) => _openStepSheet(t, index),
                    onAddImage: () => _pickImage(),
                    onRemoveImage: (index) {
                      setState(
                        () => imageUrls = [...imageUrls]..removeAt(index),
                      );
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

  Future<void> _showTagPicker() async {
    final t = AppLocalizations.of(context)!;
    final val = await showSleraTextInputDialog(
      context,
      title: t.addTag,
      hintText: t.tagHint,
      cancelLabel: t.cancel,
      confirmLabel: t.save,
    );
    if (!mounted || val == null || val.isEmpty) return;
    setState(() => tags = [...tags, val.toLowerCase()]);
    _updateDraft();
  }
}
