import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens/app_spacing.dart';

class EditorSectionHeader extends StatelessWidget {
  const EditorSectionHeader({
    super.key,
    required this.title,
    this.count,
    this.tooltip,
    this.onAdd,
    this.onNote,
    this.noteTooltip,
  });
  final String title;
  final int? count;
  final String? tooltip;
  final VoidCallback? onAdd;
  final VoidCallback? onNote;
  final String? noteTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actionCallback = onAdd ?? onNote;
    final actionTooltip = tooltip ?? noteTooltip;

    return Row(
      children: [
        Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
        if (count != null) ...[
          Text(
            count.toString(),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        if (actionCallback != null)
          IconButton.filledTonal(
            tooltip: actionTooltip ?? 'Add from notes',
            onPressed: actionCallback,
            icon: const Icon(CupertinoIcons.plus),
          ),
      ],
    );
  }
}
