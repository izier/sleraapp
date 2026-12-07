import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../home/presentation/providers/home_filter_provider.dart';
import '../../../recipe_parser/data/services/recipe_library_export_service.dart';
import '../widgets/profile_saved_recipes_tab.dart';

/// A dedicated screen presenting saved recipes, bites, and collections.
/// Opened via the Bookmark action button in the Profile header.
class SavedRecipesPage extends ConsumerWidget {
  const SavedRecipesPage({super.key});

  Future<void> _showExportSheet(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final recipesAsync = ref.read(homeSavedAndImportedRecipesProvider);
    if (recipesAsync.isLoading) return;
    if (recipesAsync.hasError && !recipesAsync.hasValue) {
      SleraToast.error(context, t.errorSomethingWentWrong);
      return;
    }
    final recipes = recipesAsync.asData?.value ?? const [];
    if (recipes.isEmpty) {
      SleraToast.info(context, t.exportEmptyLibraryError);
      return;
    }

    await AppBottomSheet.show<void>(
      context: context,
      title: t.exportLibraryTitle,
      child: Builder(
        builder: (sheetCtx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.exportLibrarySubtitle,
              style: AppTypography.footnote.copyWith(
                color: AppThemeExtension.of(sheetCtx).textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SleraButton.filled(
              label: t.exportAsJsonAction,
              icon: const AppIcon(AppIcons.docText, size: AppIconSize.control),
              onPressed: () async {
                Navigator.pop(sheetCtx);
                await RecipeLibraryExportService.exportAndShare(
                  recipes: recipes,
                  format: RecipeExportFormat.json,
                  subject: t.exportLibraryTitle,
                );
                if (context.mounted) {
                  SleraToast.success(
                    context,
                    t.exportSuccessToast(recipes.length),
                  );
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SleraButton.outlined(
              label: t.exportAsMarkdownAction,
              icon: const AppIcon(AppIcons.share, size: AppIconSize.control),
              onPressed: () async {
                Navigator.pop(sheetCtx);
                await RecipeLibraryExportService.exportAndShare(
                  recipes: recipes,
                  format: RecipeExportFormat.markdown,
                  subject: t.exportLibraryTitle,
                );
                if (context.mounted) {
                  SleraToast.success(
                    context,
                    t.exportSuccessToast(recipes.length),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final recipesAsync = ref.watch(homeSavedAndImportedRecipesProvider);

    return Scaffold(
      body: NestedScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            backgroundColor: ext.bgColor,
            surfaceTintColor: AppColors.transparent,
            scrolledUnderElevation: 0,
            leadingWidth: SleraBackButton.appBarLeadingWidth,
            leading: const SleraBackButton(),
            title: Text(
              t.saved,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              SleraIconButton.ghost(
                appIcon: AppIcons.share,
                tooltip: t.exportLibraryTitle,
                onPressed: recipesAsync.isLoading
                    ? null
                    : () => _showExportSheet(context, ref),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
          ),
        ],
        body: const SavedRecipeListTab(),
      ),
    );
  }
}
