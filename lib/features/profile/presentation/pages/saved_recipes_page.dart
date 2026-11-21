import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../widgets/profile_saved_recipes_tab.dart';

/// A dedicated screen presenting saved recipes, bites, and collections.
/// Opened via the Bookmark action button in the Profile header.
class SavedRecipesPage extends StatelessWidget {
  const SavedRecipesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            backgroundColor: ext.bgColor,
            surfaceTintColor: AppColors.transparent,
            scrolledUnderElevation: 0,
            leadingWidth: SleraBackButton.appBarLeadingWidth,
            leading: const SleraBackButton(),
            title: Text(t.saved),
          ),
        ],
        body: const SavedRecipeListTab(),
      ),
    );
  }
}
