import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' hide Step;

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/utils/step_timer_parser.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';

enum RecipeBulkNoteMode { ingredients, steps }

class RecipeBulkNoteSheet extends StatefulWidget {
  const RecipeBulkNoteSheet({
    super.key,
    required this.mode,
    this.startStepIndex = 0,
  });

  final RecipeBulkNoteMode mode;
  final int startStepIndex;

  static Future<List<Ingredient>?> showIngredients(
    BuildContext context,
  ) async {
    return AppBottomSheet.show<List<Ingredient>>(
      context: context,
      title: 'Note / Paste Ingredients',
      child: const RecipeBulkNoteSheet(mode: RecipeBulkNoteMode.ingredients),
    );
  }

  static Future<List<Step>?> showSteps(
    BuildContext context, {
    int startStepIndex = 0,
  }) async {
    return AppBottomSheet.show<List<Step>>(
      context: context,
      title: 'Note / Paste Steps',
      child: RecipeBulkNoteSheet(
        mode: RecipeBulkNoteMode.steps,
        startStepIndex: startStepIndex,
      ),
    );
  }

  @override
  State<RecipeBulkNoteSheet> createState() => _RecipeBulkNoteSheetState();
}

class _RecipeBulkNoteSheetState extends State<RecipeBulkNoteSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {});
  }

  List<({double quantity, String unit, String name, bool isRemove, double? price})>
      get _parsedIngredients {
    if (_controller.text.trim().isEmpty) return const [];
    return UnitConverter.parseSmartBatch(_controller.text);
  }

  List<String> get _parsedSteps {
    if (_controller.text.trim().isEmpty) return const [];
    final lines = _controller.text.split('\n');
    final steps = <String>[];
    for (final raw in lines) {
      var line = raw.trim();
      if (line.isEmpty) continue;
      line = line
          .replaceFirst(
            RegExp(
              r'^(?:step\s*\d+[\s:.-]*|\d+[\s:.-]+|[-*•]\s*)',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      if (line.isNotEmpty) {
        steps.add(line);
      }
    }
    return steps;
  }

  void _submitIngredients() {
    final parsed = _parsedIngredients;
    if (parsed.isEmpty) return;

    final now = DateTime.now().microsecondsSinceEpoch;
    final results = <Ingredient>[];
    for (var i = 0; i < parsed.length; i++) {
      final item = parsed[i];
      final name = item.name.trim();
      final quantity = item.quantity;
      final unit = item.unit.trim();
      final qtyStr = quantity == quantity.toInt()
          ? quantity.toInt().toString()
          : quantity.toString();
      final displayName = unit.isNotEmpty
          ? '$qtyStr $unit $name'
          : '$qtyStr $name';

      results.add(
        Ingredient(
          id: '${now}_$i',
          name: name.toLowerCase(),
          displayName: displayName,
          quantity: quantity,
          unit: unit,
          ingredientId: PantryIngredientIds.localFromDisplayName(name),
        ),
      );
    }

    Navigator.of(context).pop(results);
  }

  void _submitSteps() {
    final parsed = _parsedSteps;
    if (parsed.isEmpty) return;

    final results = <Step>[];
    for (var i = 0; i < parsed.length; i++) {
      final text = parsed[i];
      final timers = StepTimerParser.detectTimers(text);
      results.add(
        Step(
          index: widget.startStepIndex + i,
          instruction: text,
          timers: timers,
        ),
      );
    }

    Navigator.of(context).pop(results);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIngredients = widget.mode == RecipeBulkNoteMode.ingredients;

    final parsedCount =
        isIngredients ? _parsedIngredients.length : _parsedSteps.length;

    final hintText = isIngredients
        ? '2 cups flour\n3 eggs\n100 ml whole milk\n1 tsp vanilla extract\npinch of salt'
        : '1. Preheat oven to 180°C and grease baking pan\n2. Whisk eggs and milk in a medium bowl\n3. Gradually fold in flour and stir until smooth\n4. Bake for 25 minutes until golden brown';

    final helperText = isIngredients
        ? 'Type or paste ingredients as a note. Each line or comma will be parsed into quantity, unit, and item automatically.'
        : 'Type or paste preparation instructions. Each line or paragraph will become a step.';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        MediaQuery.paddingOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            helperText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 9,
            autofocus: true,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: AppTypography.subheadline.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.5,
                ),
              ),
              border: const OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
              ),
              contentPadding: const EdgeInsets.all(AppSpacing.md),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (parsedCount > 0) ...[
            Row(
              children: [
                const Icon(
                  CupertinoIcons.checkmark_alt_circle_fill,
                  size: 16,
                  color: AppColors.success,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  isIngredients
                      ? '$parsedCount ingredient${parsedCount == 1 ? '' : 's'} recognized'
                      : '$parsedCount step${parsedCount == 1 ? '' : 's'} recognized',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            SleraCard.filled(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.35,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 120),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isIngredients)
                        for (final item in _parsedIngredients)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                                Expanded(
                                  child: Text(
                                    item.unit.isNotEmpty
                                        ? '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity} ${item.unit} ${item.name}'
                                        : '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity} ${item.name}',
                                    style: theme.textTheme.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          )
                      else
                        for (var i = 0; i < _parsedSteps.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${widget.startStepIndex + i + 1}. ${_parsedSteps[i]}',
                                    style: theme.textTheme.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Builder(
                                  builder: (context) {
                                    final timers = StepTimerParser.detectTimers(_parsedSteps[i]);
                                    if (timers.isEmpty) return const SizedBox.shrink();
                                    return Container(
                                      margin: const EdgeInsets.only(left: 4),
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(AppRadius.button),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(CupertinoIcons.timer, size: 11, color: theme.colorScheme.primary),
                                          const SizedBox(width: 2),
                                          Text(
                                            timers.map(StepTimerParser.formatDuration).join(', '),
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: parsedCount > 0
                      ? (isIngredients ? _submitIngredients : _submitSteps)
                      : null,
                  icon: const Icon(CupertinoIcons.plus, size: 16),
                  label: Text(
                    isIngredients
                        ? (parsedCount > 0
                            ? 'Add $parsedCount Ingredients'
                            : 'Add Ingredients')
                        : (parsedCount > 0
                            ? 'Add $parsedCount Steps'
                            : 'Add Steps'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
