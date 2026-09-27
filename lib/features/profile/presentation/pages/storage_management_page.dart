import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/media/media_cache_service.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';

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
    setState(() => _isClearing = true);
    try {
      await clearFn();
      ref.invalidate(storageBreakdownProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label cleared'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.failedToClearCache(label, e.toString())),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isClearing = false);
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: AppLocalizations.of(context)!.clearAllCachesConfirm,
      message:
          'This will remove all downloaded media, cached recipe images, voice notes, and temporary preview files from your device. Data stored on the server will not be deleted.',
      confirmText: 'Clear All',
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      final cacheService = ref.read(mediaCacheServiceProvider);
      _handleClear('All caches', cacheService.clearAllCache);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final breakdownAsync = ref.watch(storageBreakdownProvider);
    final cacheService = ref.read(mediaCacheServiceProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.storageAndDataTitle),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.arrow_clockwise),
            tooltip: t.refreshAction,
            onPressed: () => ref.invalidate(storageBreakdownProvider),
          ),
        ],
      ),
      body: breakdownAsync.when(
        loading: () => const Center(
          child: AppleLoadingIndicator(size: 32),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(CupertinoIcons.exclamationmark_circle,
                  color: AppColors.error, size: 40),
              const SizedBox(height: 12),
              Text(t.failedToCalcStorage(e.toString())),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(storageBreakdownProvider),
                child: Text(t.retryAction),
              ),
            ],
          ),
        ),
        data: (breakdown) {
          final totalBytes = breakdown.totalBytes;
          final totalStr = breakdown.formatBytes(totalBytes);

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.base,
              vertical: AppSpacing.base,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // TOTAL USAGE CARD
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor
                            .withValues(alpha: isDark ? 0.3 : 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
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
                                'App Cache & Data',
                                style: AppTypography.subheadline.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                totalStr,
                                style: AppTypography.largeTitle.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              CupertinoIcons.folder_badge_plus,
                              color: theme.colorScheme.primary,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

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
                      const SizedBox(height: 12),

                      // LEGEND
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          _buildLegendDot('Images', AppColors.primary),
                          _buildLegendDot('Audio / Video', AppColors.aiMagic),
                          _buildLegendDot('Chat Media', AppColors.info),
                          _buildLegendDot('Temporary Files', AppColors.secondary),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // BREAKDOWN ITEMS LIST
                Text(
                  'Storage Categories',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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
                          'Image cache',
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
                          'Audio & video cache',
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
                          'Chat media cache',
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
                          'Temporary files',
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
                  label: const Text(
                    'Clear All Cached Media',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: _isClearing ? null : () => _confirmClearAll(context),
                ),
                const SizedBox(height: AppSpacing.xl),

                // OFFLINE CAPABILITY INFO CARD
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        CupertinoIcons.checkmark_shield_fill,
                        color: AppColors.success,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Offline Access Active',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Recipes, Pantry, Shopping, and Cooking Mode work automatically offline using local disk cache.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.huge),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLegendDot(String label, Color color) {
    return Builder(
      builder: (context) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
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
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sizeStr,
            style: AppTypography.subheadline.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 6),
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
