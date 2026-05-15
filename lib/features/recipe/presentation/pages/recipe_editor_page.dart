import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/step.dart';
import '../providers/recipe_provider.dart';
import '../widgets/ingredient_sheet.dart';
import '../widgets/recipe_editor_body.dart';
import '../widgets/step_sheet.dart';
import '../providers/recipe_draft_provider.dart';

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
  ];

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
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
        _servings = r.servings;
        ingredients = List.from(r.ingredients);
        steps = normalizedSteps(r.steps);
        imageUrls = List.from(r.imageUrls);
        tags = List.from(r.tags);
      });
    }
  }

  void _updateDraft() {
    if (widget.recipe != null) return; // Don't draft if editing existing

    final draft = _buildRecipe(authorId: ref.read(authStateProvider).value?.id ?? '');
    ref.read(recipeDraftProvider.notifier).updateDraft(draft);
  }

  Recipe _buildRecipe({required String authorId, String id = ''}) {
    return Recipe(
      id: id,
      title: _title.text.trim(),
      description: _desc.text.trim(),
      ingredients: List.unmodifiable(ingredients),
      steps: List.unmodifiable(normalizedSteps(steps)),
      authorId: authorId,
      createdAt: widget.recipe?.createdAt ?? DateTime.now(),
      servings: _servings,
      sourceType: widget.recipe?.sourceType ?? 'manual',
      sourceUrl: widget.recipe?.sourceUrl,
      sourceAuthor: widget.recipe?.sourceAuthor,
      originalLanguage: widget.recipe?.originalLanguage ??
          Localizations.localeOf(context).languageCode,
      imageUrls: List.unmodifiable(imageUrls),
      tags: List.unmodifiable(tags),
      mainImageUrl: imageUrls.isNotEmpty ? imageUrls.first : null,
      translations: widget.recipe?.translations ?? const {},
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _openIngredientSheet(AppLocalizations t, [int? index]) async {
    final ingredient = await showModalBottomSheet<Ingredient>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => IngredientSheet(
        t: t,
        unitOptions: _unitOptions,
        ingredient: index == null ? null : ingredients[index],
      ),
    );

    if (!mounted || ingredient == null) return;
    setState(() {
      final updated = [...ingredients];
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
    final step = await showModalBottomSheet<Step>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => StepSheet(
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

  Future<void> _saveRecipe(AppLocalizations t, String authorId) async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final validationError = _recipeValidationError(t);
    if (validationError != null) {
      _showSnackBar(validationError);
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
        _showSnackBar(error?.toString() ?? t.errorSomethingWentWrong);
        return;
      }

      ref.read(recipeDraftProvider.notifier).clearDraft();
      _showSnackBar(t.recipeSaved);
      context.pushReplacement(RouteNames.recipeDetailPath(id));
      return;
    }

    await controller.updateRecipe(recipe);
    if (!mounted) return;

    final state = ref.read(recipeControllerProvider);
    if (state.hasError) {
      _showSnackBar(state.error?.toString() ?? t.errorSomethingWentWrong);
      return;
    }

    _showSnackBar(t.recipeUpdated);
    context.pop();
  }

  String? _recipeValidationError(AppLocalizations t) {
    if (_title.text.trim().isEmpty) return t.errorEmptyTitle;
    if (ingredients.isEmpty) return t.errorEmptyIngredients;
    if (steps.isEmpty) return t.errorEmptySteps;
    return null;
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
              if (widget.recipe == null && ref.watch(recipeDraftProvider) != null)
                IconButton(
                  tooltip: 'Clear Draft',
                  onPressed: () {
                    ref.read(recipeDraftProvider.notifier).clearDraft();
                    setState(() {
                      _title.clear();
                      _desc.clear();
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
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving ? null : () => _saveRecipe(t, user.id),
                  child: isSaving
                      ? const SizedBox.square(
                          dimension: AppSpacing.lg,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Text(t.saveRecipe),
                ),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.base,
              AppSpacing.screenPadding,
              AppSpacing.huge,
            ),
            sliver: SliverToBoxAdapter(
              child: RecipeEditorBody(
                formKey: _formKey,
                titleController: _title,
                descController: _desc,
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
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => imageUrls = [...imageUrls, image.path]);
      _updateDraft();
    }
  }

  void _showTagPicker() {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Budget, Quick'),
          onSubmitted: (val) {
             if (val.trim().isNotEmpty) {
                setState(() => tags = [...tags, val.trim()]);
                _updateDraft();
              }
              Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                setState(() => tags = [...tags, controller.text.trim()]);
                _updateDraft();
              }
              Navigator.pop(context);
            },
            child: Text(t.save),
          ),
        ],
      ),
    );
  }
}
