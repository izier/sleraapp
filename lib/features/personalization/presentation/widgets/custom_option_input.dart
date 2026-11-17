import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';

class CustomOptionInput extends StatefulWidget {
  const CustomOptionInput({
    super.key,
    required this.onAdd,
    required this.hintText,
  });

  final ValueChanged<String> onAdd;
  final String hintText;

  @override
  State<CustomOptionInput> createState() => _CustomOptionInputState();
}

class _CustomOptionInputState extends State<CustomOptionInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final val = _controller.text.trim();
    if (val.isNotEmpty) {
      widget.onAdd(val);
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              style: AppTypography.subheadline,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: AppTypography.subheadline.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: SleraIconButton.ghost(
              appIcon: AppIcons.addCircle,
              selected: true,
              iconColor: theme.colorScheme.primary,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
