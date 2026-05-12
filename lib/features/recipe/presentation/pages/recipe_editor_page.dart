import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../services/ai/recipe_parser_ai.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/step.dart';
import '../providers/recipe_provider.dart';
import '../widgets/ingredient_sheet.dart';
import '../widgets/recipe_editor_body.dart';
import '../widgets/step_sheet.dart';
import '../widgets/unit_label.dart';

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

  bool _isProcessing = false;

  var _servings = 1;
  List<Ingredient> ingredients = [];
  List<Step> steps = [];

  @override
  void initState() {
    super.initState();
    final r = widget.recipe;
    if (r != null) {
      _title.text = r.title;
      _desc.text = r.description;
      _servings = r.servings;
      ingredients = List.from(r.ingredients);
      steps = normalizedSteps(r.steps);
    }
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
    final recipe = Recipe(
      id: existing?.id ?? '',
      title: _title.text.trim(),
      description: _desc.text.trim(),
      ingredients: List.unmodifiable(ingredients),
      steps: List.unmodifiable(normalizedSteps(steps)),
      authorId: existingAuthorId != null && existingAuthorId.isNotEmpty
          ? existingAuthorId
          : authorId,
      createdAt: existing?.createdAt ?? DateTime.now(),
      servings: _servings,
      sourceType: existing?.sourceType ?? 'manual',
    );

    final controller = ref.read(recipeControllerProvider.notifier);

    if (existing == null) {
      final id = await controller.create(recipe);
      if (!mounted) return;

      if (id == null) {
        _showSnackBar(t.errorSomethingWentWrong);
        return;
      }

      _showSnackBar(t.recipeSaved);
      context.pushReplacement(RouteNames.recipeDetailPath(id));
      return;
    }

    await controller.updateRecipe(recipe);
    if (!mounted) return;

    final failed = ref
        .read(recipeControllerProvider)
        .maybeWhen(error: (_, _) => true, orElse: () => false);
    if (failed) {
      _showSnackBar(t.errorSomethingWentWrong);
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

  Future<void> _handleSmartParse(String text) async {
    setState(() => _isProcessing = true);
    try {
      final parser = RecipeParserAI();
      final result = await parser.process(text);

      setState(() {
        if (result['title'] != null && _title.text.isEmpty) {
          _title.text = result['title'] as String;
        }
        if (result['description'] != null && _desc.text.isEmpty) {
          _desc.text = result['description'] as String;
        }

        final List<dynamic> parsedIngredients = result['ingredients'] ?? [];
        for (final item in parsedIngredients) {
          final qty =
              double.tryParse(item['quantity']?.toString() ?? '1') ?? 1.0;
          final unit = item['unit']?.toString() ?? '';
          final name = item['name']?.toString() ?? '';

          ingredients.add(
            Ingredient(
              id:
                  DateTime.now().microsecondsSinceEpoch.toString() +
                  ingredients.length.toString(),
              name: name,
              displayName: '$qty $unit $name'.trim(),
              quantity: qty,
              unit: unit,
            ),
          );
        }

        final List<dynamic> parsedSteps = result['steps'] ?? [];
        for (final stepText in parsedSteps) {
          steps.add(
            Step(index: steps.length, instruction: stepText.toString()),
          );
        }
        steps = normalizedSteps(steps);
      });
    } finally {
      setState(() => _isProcessing = false);
    }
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
                isSaving: isSaving,
                isProcessing: _isProcessing,
                unitOptions: _unitOptions,
                onServingsChanged: (v) => setState(() => _servings = v),
                onAddIngredient: () => _openIngredientSheet(t),
                onAddStep: () => _openStepSheet(t),
                onRemoveIngredient: _removeIngredient,
                onRemoveStep: _removeStep,
                onEditIngredient: (index) => _openIngredientSheet(t, index),
                onEditStep: (index) => _openStepSheet(t, index),
                onSmartParse: _handleSmartParse,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
