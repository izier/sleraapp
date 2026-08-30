import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../services/media/media_cache_service.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';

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

class _StorageManagementPageState extends ConsumerState<StorageManagementPage> {
  bool _isClearing = false;

  Future<void> _handleClear(
    String label,
    Future<void> Function() clearAction,
  ) async {
    setState(() => _isClearing = true);
    try {
      await clearAction();
      ref.invalidate(storageBreakdownProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label cleared successfully'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to clear $label: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isClearing = false);
    }
  }

  void _confirmClearAll(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(CupertinoIcons.trash, color: Colors.redAccent, size: 22),
            SizedBox(width: 8),
            Text('Clear All Caches?'),
          ],
        ),
        content: const Text(
          'This will remove all downloaded media, cached recipe images, voice notes, and temporary preview files from your device. Data stored on the server will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(ctx);
              final cacheService = ref.read(mediaCacheServiceProvider);
              _handleClear('All caches', cacheService.clearAllCache);
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text('Storage & Data'),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.arrow_clockwise),
            tooltip: 'Refresh',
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
                  color: Colors.redAccent, size: 40),
              const SizedBox(height: 12),
              Text('Failed to calculate storage usage: $e'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(storageBreakdownProvider),
                child: const Text('Retry'),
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
                        color: Colors.black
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
                              ? Container(color: Colors.grey.withValues(alpha: 0.3))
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
                                        child: Container(color: Colors.deepPurpleAccent),
                                      ),
                                    if (breakdown.chatMediaBytes > 0)
                                      Expanded(
                                        flex: breakdown.chatMediaBytes,
                                        child: Container(color: Colors.teal),
                                      ),
                                    if (breakdown.tempBytes > 0)
                                      Expanded(
                                        flex: breakdown.tempBytes,
                                        child: Container(color: Colors.orangeAccent),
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
                          _buildLegendDot('Audio / Video', Colors.deepPurpleAccent),
                          _buildLegendDot('Chat Media', Colors.teal),
                          _buildLegendDot('Temporary Files', Colors.orangeAccent),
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
                        title: 'Cached Images & Recipes',
                        subtitle: 'Recipe photos, avatars, ingredient pictures',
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
                        iconColor: Colors.deepPurpleAccent,
                        title: 'Audio & Video Clips',
                        subtitle: 'Voice notes, recipe step audio, bites videos',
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
                        iconColor: Colors.teal,
                        title: 'Chat Media & Previews',
                        subtitle: 'Edited chat photos, voice note recordings',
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
                        iconColor: Colors.orangeAccent,
                        title: 'Temporary Files & Cache',
                        subtitle: 'App scratch files, offline cache records',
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
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.12),
                    foregroundColor: Colors.redAccent,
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
                      Icon(
                        CupertinoIcons.checkmark_shield_fill,
                        color: Colors.green.shade600,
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
          style: const TextStyle(fontSize: 11, color: Colors.grey),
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
            icon: const Icon(CupertinoIcons.trash, size: 16, color: Colors.redAccent),
            tooltip: 'Clear',
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}
