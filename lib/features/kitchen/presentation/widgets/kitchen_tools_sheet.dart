import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../nutrition/presentation/widgets/open_food_facts_search_sheet.dart';

class KitchenToolsSheet extends ConsumerWidget {
  const KitchenToolsSheet({super.key});

  static Future<void> show(BuildContext context) {
    if (!requireSignedInContext(context)) return Future.value();
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: t.kitchenToolsTitle,
      child: const KitchenToolsSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.kitchenToolsSubtitle,
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          dividerIndent: 68,
          children: [
            SleraListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ext.surfaceAltColor,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.search,
                    size: AppIconSize.control,
                    color: ext.textPrimary,
                  ),
                ),
              ),
              title: t.openFoodFactsSearch,
              subtitle: Localizations.localeOf(context).languageCode.startsWith('id')
                  ? 'Cari produk kemasan & informasi gizi'
                  : 'Search packaged foods & nutrition facts',
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                OpenFoodFactsSearchSheet.show(context);
              },
            ),
            SleraListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ext.surfaceAltColor,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: Center(
                  child: AppIcon.svg(
                    SleraIcons.person_2Fill,
                    size: AppIconSize.control,
                    color: ext.textPrimary,
                  ),
                ),
              ),
              title: t.householdSettings,
              subtitle: t.settingsHouseholdBoundary,
              showChevron: true,
              onTap: () {
                Navigator.pop(context);
                context.push(RouteNames.householdSettings);
              },
            ),
          ],
        ),
      ],
    );
  }
}
