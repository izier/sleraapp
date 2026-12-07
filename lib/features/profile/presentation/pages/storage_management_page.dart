import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/media/media_cache_service.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../home/presentation/providers/home_filter_provider.dart';
import '../../../recipe_parser/data/services/recipe_library_export_service.dart';
import 'settings_detail_pages.dart';

final storageBreakdownProvider = FutureProvider.autoDispose<CacheSizeBreakdown>(
  (ref) async {
    final cacheService = ref.watch(mediaCacheServiceProvider);
    return await cacheService.calculateCacheSizes();
  },
);

class StorageManagementPage extends ConsumerStatefulWidget {
  const StorageManagementPage({super.key});

  @override
  ConsumerState<StorageManagementPage> createState() =>
      _StorageManagementPageState();
}

class _StorageManagementPageState extends ConsumerState<StorageManagementPage> {
  bool _isClearing = false;

  Future<void> _handleClear(
    String label,
    Future<void> Function() clearFn,
  ) async {
    final t = AppLocalizations.of(context)!;
    setState(() => _isClearing = true);
    try {
      await clearFn();
      ref.invalidate(storageBreakdownProvider);
      if (mounted) {
        SleraToast.success(context, t.storageClearedSuccess(label));
      }
    } catch (e) {
      if (mounted) {
        SleraToast.error(context, t.failedToClearCache(label, e.toString()));
      }
    } finally {
      if (mounted) setState(() => _isClearing = false);
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.clearAllCachesConfirm,
      message: t.storageClearAllConfirmDesc,
      confirmText: t.storageClearAllConfirmAction,
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      final cacheService = ref.read(mediaCacheServiceProvider);
      _handleClear(t.storageAllCachesLabel, cacheService.clearAllCache);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final breakdownAsync = ref.watch(storageBreakdownProvider);
    final cacheService = ref.read(mediaCacheServiceProvider);

    final refreshAction = SleraIconButton.tonal(
      appIcon: AppIcons.refresh,
      tooltip: t.refreshAction,
      onPressed: () => ref.invalidate(storageBreakdownProvider),
    );

    return breakdownAsync.when(
      loading: () => SettingsDetailScaffold(
        title: t.storageAndDataTitle,
        actions: [refreshAction],
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.huge),
            child: Center(child: AppleLoadingIndicator.large()),
          ),
        ],
      ),
      error: (e, _) => SettingsDetailScaffold(
        title: t.storageAndDataTitle,
        actions: [refreshAction],
        children: [
          AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: t.failedToCalcStorage(e.toString()),
            action: SleraButton.filled(
              label: t.retryAction,
              onPressed: () => ref.invalidate(storageBreakdownProvider),
            ),
          ),
        ],
      ),
      data: (breakdown) {
        final totalBytes = breakdown.totalBytes;
        final totalStr = breakdown.formatBytes(totalBytes);

        return SettingsDetailScaffold(
          title: t.storageAndDataTitle,
          actions: [refreshAction],
          children: [
            SleraCard.elevated(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.storageAppCacheAndData,
                              style: AppTypography.subheadline.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              totalStr,
                              style: AppTypography.largeTitleEmphasized
                                  .copyWith(color: ext.primaryText),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.base),
                        decoration: BoxDecoration(
                          color: ext.tonalBg,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(
                          AppIcons.chartPie,
                          color: ext.primaryText,
                          size: AppIconSize.nav,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: AppRadius.smRadius,
                    child: SizedBox(
                      height: 10,
                      child: totalBytes == 0
                          ? Container(color: ext.borderHairline)
                          : Row(
                              children: [
                                if (breakdown.imageBytes > 0)
                                  Expanded(
                                    flex: breakdown.imageBytes,
                                    child: Container(color: AppColors.primary),
                                  ),
                                if (breakdown.audioVideoBytes > 0)
                                  Expanded(
                                    flex: breakdown.audioVideoBytes,
                                    child: Container(color: ext.aiText),
                                  ),
                                if (breakdown.chatMediaBytes > 0)
                                  Expanded(
                                    flex: breakdown.chatMediaBytes,
                                    child: Container(color: ext.infoText),
                                  ),
                                if (breakdown.tempBytes > 0)
                                  Expanded(
                                    flex: breakdown.tempBytes,
                                    child: Container(color: ext.warningText),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Wrap(
                    spacing: AppSpacing.base,
                    runSpacing: AppSpacing.xs,
                    children: [
                      _buildLegendDot(
                        context,
                        t.storageLegendImages,
                        AppColors.primary,
                      ),
                      _buildLegendDot(
                        context,
                        t.storageLegendAudioVideo,
                        ext.aiText,
                      ),
                      _buildLegendDot(
                        context,
                        t.storageLegendChatMedia,
                        ext.infoText,
                      ),
                      _buildLegendDot(
                        context,
                        t.storageLegendTempFiles,
                        ext.warningText,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SleraGroupedSection(
              header: t.storageCategoriesTitle,
              children: [
                _buildStorageRow(
                  context,
                  icon: AppIcons.gallery,
                  iconColor: ext.primaryText,
                  title: t.cachedImagesAndRecipes,
                  subtitle: t.cachedImagesDesc,
                  sizeStr: breakdown.formatBytes(breakdown.imageBytes),
                  onClear: () => _handleClear(
                    t.storageImageCacheLabel,
                    cacheService.clearImageCache,
                  ),
                ),
                _buildStorageRow(
                  context,
                  icon: AppIcons.video,
                  iconColor: ext.aiText,
                  title: t.audioAndVideoClips,
                  subtitle: t.audioAndVideoDesc,
                  sizeStr: breakdown.formatBytes(breakdown.audioVideoBytes),
                  onClear: () => _handleClear(
                    t.storageAudioVideoCacheLabel,
                    cacheService.clearAudioVideoCache,
                  ),
                ),
                _buildStorageRow(
                  context,
                  icon: AppIcons.chat,
                  iconColor: ext.infoText,
                  title: t.chatMediaAndPreviews,
                  subtitle: t.chatMediaDesc,
                  sizeStr: breakdown.formatBytes(breakdown.chatMediaBytes),
                  onClear: () => _handleClear(
                    t.storageChatMediaCacheLabel,
                    cacheService.clearChatMediaCache,
                  ),
                ),
                _buildStorageRow(
                  context,
                  icon: AppIcons.pantry,
                  iconColor: ext.warningText,
                  title: t.tempFilesAndCache,
                  subtitle: t.tempFilesDesc,
                  sizeStr: breakdown.formatBytes(breakdown.tempBytes),
                  onClear: () => _handleClear(
                    t.storageTempFilesLabel,
                    cacheService.clearAllCache,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SleraButton.destructive(
              label: t.storageClearAllButton,
              width: double.infinity,
              icon: const AppIcon(
                AppIcons.delete,
                size: AppIconSize.control,
              ),
              isLoading: _isClearing,
              onPressed: _isClearing ? null : () => _confirmClearAll(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            Builder(
              builder: (context) {
                final libraryAsync = ref.watch(
                  homeSavedAndImportedRecipesProvider,
                );
                final isLibraryLoading = libraryAsync.isLoading;
                final hasLibraryError =
                    libraryAsync.hasError && !libraryAsync.hasValue;
                final libraryRecipes = libraryAsync.asData?.value ?? const [];
                return SleraCard.elevated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.exportLibraryTitle,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        t.exportLibrarySubtitle,
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          SleraButton.tonal(
                            size: SleraButtonSize.small,
                            label: t.exportAsJsonAction,
                            isLoading: isLibraryLoading,
                            icon: const AppIcon(
                              AppIcons.docText,
                              size: AppIconSize.inline,
                            ),
                            onPressed: isLibraryLoading
                                ? null
                                : () async {
                                    if (hasLibraryError) {
                                      SleraToast.error(
                                        context,
                                        t.errorSomethingWentWrong,
                                      );
                                      return;
                                    }
                                    if (libraryRecipes.isEmpty) {
                                      SleraToast.info(
                                        context,
                                        t.exportEmptyLibraryError,
                                      );
                                      return;
                                    }
                                    await RecipeLibraryExportService.exportAndShare(
                                      recipes: libraryRecipes,
                                      format: RecipeExportFormat.json,
                                      subject: t.exportLibraryTitle,
                                    );
                                    if (context.mounted) {
                                      SleraToast.success(
                                        context,
                                        t.exportSuccessToast(
                                          libraryRecipes.length,
                                        ),
                                      );
                                    }
                                  },
                          ),
                          SleraButton.outlined(
                            size: SleraButtonSize.small,
                            label: t.exportAsMarkdownAction,
                            isLoading: isLibraryLoading,
                            icon: const AppIcon(
                              AppIcons.share,
                              size: AppIconSize.inline,
                            ),
                            onPressed: isLibraryLoading
                                ? null
                                : () async {
                                    if (hasLibraryError) {
                                      SleraToast.error(
                                        context,
                                        t.errorSomethingWentWrong,
                                      );
                                      return;
                                    }
                                    if (libraryRecipes.isEmpty) {
                                      SleraToast.info(
                                        context,
                                        t.exportEmptyLibraryError,
                                      );
                                      return;
                                    }
                                    await RecipeLibraryExportService.exportAndShare(
                                      recipes: libraryRecipes,
                                      format: RecipeExportFormat.markdown,
                                      subject: t.exportLibraryTitle,
                                    );
                                    if (context.mounted) {
                                      SleraToast.success(
                                        context,
                                        t.exportSuccessToast(
                                          libraryRecipes.length,
                                        ),
                                      );
                                    }
                                  },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            SleraCard.elevated(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.shieldCheck,
                    color: ext.successText,
                    size: AppIconSize.nav,
                    selected: true,
                  ),
                  const SizedBox(width: AppSpacing.base),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.storageOfflineActiveTitle,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: ext.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          t.storageOfflineActiveDesc,
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        );
      },
    );
  }

  Widget _buildLegendDot(BuildContext context, String label, Color color) {
    final ext = AppThemeExtension.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSpacing.sm,
          height: AppSpacing.sm,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.caption2.copyWith(color: ext.textSecondary),
        ),
      ],
    );
  }

  Widget _buildStorageRow(
    BuildContext context, {
    required AppIconPair icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String sizeStr,
    required VoidCallback onClear,
  }) {
    final ext = AppThemeExtension.of(context);

    return SleraListTile(
      leadingIcon: icon,
      leadingTone: iconColor,
      title: title,
      subtitle: subtitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sizeStr,
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: ext.primaryText,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraIconButton.ghost(
            appIcon: AppIcons.delete,
            size: SleraIconButtonSize.small,
            iconColor: ext.errorText,
            tooltip: AppLocalizations.of(context)!.clearAction,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}
