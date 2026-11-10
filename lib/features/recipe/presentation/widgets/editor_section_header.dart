import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
        if (onNote != null) ...[
          IconButton.filledTonal(
            tooltip: noteTooltip ?? 'Paste or write as notes',
            onPressed: onNote,
            icon: const Icon(CupertinoIcons.doc_text, size: 18),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        if (tooltip != null)
          IconButton.filledTonal(
            tooltip: tooltip!,
            onPressed: onAdd,
            icon: const Icon(CupertinoIcons.add),
          ),
      ],
    );
  }
}
