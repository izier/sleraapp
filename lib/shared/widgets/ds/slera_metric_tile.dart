import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_typography.dart';

/// Compact KPI readout tile with mandatory `tabularFigures()` alignment.
class SleraMetricTile extends StatelessWidget {
  const SleraMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.sublabel,
    this.leading,
  });

  final String label;
  final String value;
  final String? sublabel;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ext.bgGrouped,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ext.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 5)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.title2Emphasized
                .copyWith(color: ext.textPrimary, letterSpacing: -0.6)
                .tabularFigures(),
          ),
          if (sublabel != null && sublabel!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              sublabel!,
              style: AppTypography.caption2
                  .copyWith(color: ext.textTertiary)
                  .tabularFigures(),
            ),
          ],
        ],
      ),
    );
  }
}
