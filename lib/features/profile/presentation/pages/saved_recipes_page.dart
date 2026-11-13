import 'package:material_ui/material_ui.dart';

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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: theme.colorScheme.surface,
        scrolledUnderElevation: 3.0,
        leading: const SleraBackButton(),
        title: Text(t.saved),
      ),
      body: const SavedRecipeListTab(),
    );
  }
}
