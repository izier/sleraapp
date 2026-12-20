import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_names.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../features/plates/presentation/widgets/share_plate_sheet.dart';
import '../../../features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../../utils/auth_action_guard.dart';
import 'app_bottom_sheet.dart';

/// Shared "+" create menu sheet used identically by Home and Profile AppBars.
Future<void> showCreateContentSheet(BuildContext context, WidgetRef ref) {
  final t = AppLocalizations.of(context)!;
  return AppBottomSheet.showActionMenu(
    context: context,
    title: t.create,
    items: [
      SleraActionSheetItem(
        title: t.createNewPost,
        appIcon: AppIcons.edit,
        onTap: () {
          if (!requireSignedInUser(context, ref)) return;
          SharePlateSheet.show(context);
        },
      ),
      SleraActionSheetItem(
        title: t.recipeParser,
        appIcon: AppIcons.cloudDownload,
        onTap: () {
          if (!requireSignedInUser(context, ref)) return;
          RecipeImportSheet.show(context);
        },
      ),
      SleraActionSheetItem(
        title: t.createRecipe,
        appIcon: AppIcons.recipes,
        onTap: () {
          if (!requireSignedInUser(context, ref)) return;
          context.push(RouteNames.recipeEditor);
        },
      ),
    ],
  );
}
