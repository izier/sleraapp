import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_typography.dart';

class SleraFilterChipOption<T> {
  const SleraFilterChipOption({
    required this.value,
    required this.label,
    this.count,
  });

  final T value;
  final String label;
  final int? count;
}

/// Clean wrapping pill chip strip for interactive filters.
class SleraFilterChipBar<T> extends StatelessWidget {
  const SleraFilterChipBar({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<SleraFilterChipOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final opt in options)
          _buildChip(
            context: context,
            opt: opt,
            selected: opt.value == value,
            ext: ext,
          ),
      ],
    );
  }

  Widget _buildChip({
    required BuildContext context,
    required SleraFilterChipOption<T> opt,
    required bool selected,
    required AppThemeExtension ext,
  }) {
    final label = opt.count != null ? '${opt.label} (${opt.count})' : opt.label;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: () => onChanged(opt.value),
          child: AnimatedContainer(
            duration: AppAnimations.resolve(context, AppAnimations.fast),
            curve: AppAnimations.springCurve,
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? ext.tonalBg : ext.surfaceAltColor,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(
                color: selected ? ext.tonalBorder : ext.borderHairline,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.footnoteEmphasized
                  .copyWith(
                    color: selected ? ext.primaryText : ext.textSecondary,
                  )
                  .tabularFigures(),
            ),
          ),
        ),
      ),
    );
  }
}
