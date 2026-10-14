import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/media/media_cache_service.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import 'settings_detail_pages.dart';

final storageBreakdownProvider =
    FutureProvider.autoDispose<CacheSizeBreakdown>((ref) async {
  final cacheService = ref.watch(mediaCacheServiceProvider);
  return await cacheService.calculateCacheSizes();
});

class StorageManagementPage extends ConsumerStatefulWidget {
  const StorageManagementPage({super.key});

  @override
  ConsumerState<StorageManagementPage> createState() =>
      _StorageManagementPageState();
}

class _StorageManagementPageState
    extends ConsumerState<StorageManagementPage> {
  bool _isClearing = false;

  Future<void> _handleClear(String label, Future<void> Function() clearFn) async {
    final t = AppLocalizations.of(context)!;
    setState(() => _isClearing = true);
    try {
      await clearFn();
      ref.invalidate(storageBreakdownProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.storageClearedSuccess(label)),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.failedToClearCache(label, e.toString())),
            behavior: SnackBarBehavior.floating,
          ),
        );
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
    final theme = Theme.of(context);
    final breakdownAsync = ref.watch(storageBreakdownProvider);
    final cacheService = ref.read(mediaCacheServiceProvider);

    final refreshAction = IconButton(
      icon: const Icon(CupertinoIcons.arrow_clockwise),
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
            child: Center(child: AppleLoadingIndicator(size: 32)),
          ),
        ],
      ),
      error: (e, _) => SettingsDetailScaffold(
        title: t.storageAndDataTitle,
        actions: [refreshAction],
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    CupertinoIcons.exclamationmark_circle,
                    color: AppColors.error,
                    size: 40,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    t.failedToCalcStorage(e.toString()),
                    textAlign: TextAlign.center,
                    style: AppTypography.subheadline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: () => ref.invalidate(storageBreakdownProvider),
                    child: Text(t.retryAction),
                  ),
                ],
              ),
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
            // TOTAL USAGE CARD
            SettingsSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.storageAppCacheAndData,
                            style: AppTypography.subheadline.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            totalStr,
                            style: AppTypography.largeTitleEmphasized.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.base),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.folder_badge_plus,
                          color: theme.colorScheme.primary,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // STORAGE PROGRESS BAR GAUGE
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 10,
                      child: totalBytes == 0
                          ? Container(color: theme.colorScheme.outlineVariant)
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
                                    child: Container(color: AppColors.aiMagic),
                                  ),
                                if (breakdown.chatMediaBytes > 0)
                                  Expanded(
                                    flex: breakdown.chatMediaBytes,
                                    child: Container(color: AppColors.info),
                                  ),
                                if (breakdown.tempBytes > 0)
                                  Expanded(
                                    flex: breakdown.tempBytes,
                                    child: Container(color: AppColors.secondary),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),

                  // LEGEND
                  Wrap(
                    spacing: AppSpacing.base,
                    runSpacing: AppSpacing.xs,
                    children: [
                      _buildLegendDot(context, t.storageLegendImages, AppColors.primary),
                      _buildLegendDot(context, t.storageLegendAudioVideo, AppColors.aiMagic),
                      _buildLegendDot(context, t.storageLegendChatMedia, AppColors.info),
                      _buildLegendDot(context, t.storageLegendTempFiles, AppColors.secondary),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // BREAKDOWN ITEMS LIST
            Text(
              t.storageCategoriesTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            SettingsSurface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildStorageRow(
                    context,
                    icon: CupertinoIcons.photo,
                    iconColor: AppColors.primary,
                    title: t.cachedImagesAndRecipes,
                    subtitle: t.cachedImagesDesc,
                    sizeStr: breakdown.formatBytes(breakdown.imageBytes),
                    onClear: () => _handleClear(
                      t.storageImageCacheLabel,
                      cacheService.clearImageCache,
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildStorageRow(
                    context,
                    icon: CupertinoIcons.music_note_2,
                    iconColor: AppColors.aiMagic,
                    title: t.audioAndVideoClips,
                    subtitle: t.audioAndVideoDesc,
                    sizeStr: breakdown.formatBytes(breakdown.audioVideoBytes),
                    onClear: () => _handleClear(
                      t.storageAudioVideoCacheLabel,
                      cacheService.clearAudioVideoCache,
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildStorageRow(
                    context,
                    icon: CupertinoIcons.chat_bubble_2,
                    iconColor: AppColors.info,
                    title: t.chatMediaAndPreviews,
                    subtitle: t.chatMediaDesc,
                    sizeStr: breakdown.formatBytes(breakdown.chatMediaBytes),
                    onClear: () => _handleClear(
                      t.storageChatMediaCacheLabel,
                      cacheService.clearChatMediaCache,
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _buildStorageRow(
                    context,
                    icon: CupertinoIcons.archivebox,
                    iconColor: AppColors.secondary,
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
            ),
            const SizedBox(height: AppSpacing.lg),

            // CLEAR ALL BUTTON
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: AppColors.error.withValues(alpha: 0.12),
                foregroundColor: AppColors.error,
              ),
              icon: _isClearing
                  ? const AppleLoadingIndicator(size: 16)
                  : const Icon(CupertinoIcons.trash, size: 20),
              label: Text(
                t.storageClearAllButton,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: _isClearing ? null : () => _confirmClearAll(context),
            ),
            const SizedBox(height: AppSpacing.lg),

            // OFFLINE CAPABILITY INFO CARD
            SettingsSurface(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.checkmark_shield_fill,
                    color: AppColors.success,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.base),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.storageOfflineActiveTitle,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t.storageOfflineActiveDesc,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.caption2.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildStorageRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String sizeStr,
    required VoidCallback onClear,
  }) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: AppTypography.subheadline.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTypography.caption1.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sizeStr,
            style: AppTypography.subheadlineEmphasized.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(CupertinoIcons.trash, size: 16, color: AppColors.error),
            tooltip: AppLocalizations.of(context)!.clearAction,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}
