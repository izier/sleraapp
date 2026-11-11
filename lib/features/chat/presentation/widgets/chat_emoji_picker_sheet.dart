import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../domain/services/chat_emoji_dataset.dart';
import '../providers/chat_media_assets_provider.dart';

class ChatEmojiPickerSheet extends ConsumerStatefulWidget {
  const ChatEmojiPickerSheet({
    super.key,
    required this.onEmojiSelected,
    this.activeEmoji,
  });

  final ValueChanged<String> onEmojiSelected;
  final String? activeEmoji;

  static Future<String?> show(BuildContext context, {String? activeEmoji}) {
    return AppBottomSheet.show<String>(
      context: context,
      scrollable: false,
      maxHeightFactor: 0.72,
      contentPadding: EdgeInsets.zero,
      child: ChatEmojiPickerSheet(
        activeEmoji: activeEmoji,
        onEmojiSelected: (emoji) => Navigator.of(context).pop(emoji),
      ),
    );
  }

  @override
  ConsumerState<ChatEmojiPickerSheet> createState() =>
      _ChatEmojiPickerSheetState();
}

class _ChatEmojiPickerSheetState extends ConsumerState<ChatEmojiPickerSheet>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _searchController;
  late final TabController _tabController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    // 2 extra tabs: Favorites & Recents + Dataset categories
    _tabController = TabController(
      length: 2 + ChatEmojiDataset.categories.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSelect(String emoji) {
    HapticFeedback.lightImpact();
    ref.read(chatMediaAssetsProvider.notifier).recordRecentEmoji(emoji);
    widget.onEmojiSelected(emoji);
  }

  void _onToggleFavorite(String emoji) {
    HapticFeedback.mediumImpact();
    ref.read(chatMediaAssetsProvider.notifier).toggleFavoriteEmoji(emoji);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;
    final mediaAssets = ref.watch(chatMediaAssetsProvider);

    final isSearching = _searchQuery.trim().isNotEmpty;
    final searchResults = isSearching
        ? ChatEmojiDataset.search(_searchQuery)
        : const <String>[];

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.68,
      child: Column(
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.xs,
              0,
            ),
            child: Row(
              children: [
                Text(
                  t.reactions,
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: AppIcon(
                    AppIcons.close,
                    size: AppIconSize.inline,
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.7,
                    ),
                  ),
                  tooltip: t.cancel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Container(
              height: 38,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.6,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: TextField(
                controller: _searchController,
                style: AppTypography.subheadline,
                decoration: InputDecoration(
                  hintText:
                      AppLocalizations.of(context)?.searchEmoji ??
                      'Search emoji',
                  hintStyle: AppTypography.subheadline.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.6,
                    ),
                  ),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(9),
                    child: AppIcon(
                      AppIcons.search,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.7,
                      ),
                    ),
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(9),
                            child: AppIcon(
                              AppIcons.close,
                              size: 16,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 9),
                ),
                onChanged: (val) {
                  setState(() => _searchQuery = val);
                },
              ),
            ),
          ),

          // Category Bar (Hidden while actively searching)
          if (!isSearching) ...[
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: theme.colorScheme.primary,
              indicatorWeight: 2.5,
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              tabs: [
                // Favorites
                Tab(
                  icon: AppIcon(
                    AppIcons.star,
                    size: 18,
                    color: mediaAssets.favoriteEmojis.isNotEmpty
                        ? AppColors.warning
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  text: 'Favorites',
                ),
                // Recents
                Tab(
                  icon: AppIcon.svg(
                    SleraIcons.clock_expiry,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  text: 'Recent',
                ),
                // Core Categories
                ...ChatEmojiDataset.categories.map((cat) {
                  return Tab(
                    icon: AppIcon.svg(
                      cat.iconSvg,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    text: cat.title.split(' ').first,
                  );
                }),
              ],
            ),
            Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
            ),
          ],

          // Content Area
          Expanded(
            child: isSearching
                ? _buildSearchGrid(searchResults, isDark, theme)
                : TabBarView(
                    controller: _tabController,
                    children: [
                      // Favorites Tab
                      _buildEmojiGrid(
                        mediaAssets.favoriteEmojis.toList(),
                        isDark,
                        theme,
                        emptyMessage:
                            'No favorite emojis yet.\nLong-press any emoji to star it!',
                      ),
                      // Recents Tab
                      _buildEmojiGrid(
                        mediaAssets.recentEmojis,
                        isDark,
                        theme,
                        emptyMessage: 'No recent emojis yet.',
                      ),
                      // Standard Categories
                      ...ChatEmojiDataset.categories.map((cat) {
                        return _buildEmojiGrid(cat.emojis, isDark, theme);
                      }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchGrid(List<String> emojis, bool isDark, ThemeData theme) {
    if (emojis.isEmpty) {
      return Center(
        child: Text(
          'No emojis found matching "$_searchQuery"',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }
    return _buildEmojiGrid(emojis, isDark, theme);
  }

  Widget _buildEmojiGrid(
    List<String> emojis,
    bool isDark,
    ThemeData theme, {
    String? emptyMessage,
  }) {
    if (emojis.isEmpty && emptyMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    final favs = ref.watch(
      chatMediaAssetsProvider.select((s) => s.favoriteEmojis),
    );

    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.0,
      ),
      itemCount: emojis.length,
      itemBuilder: (context, index) {
        final emoji = emojis[index];
        final isActive = widget.activeEmoji == emoji;
        final isFav = favs.contains(emoji);

        return Stack(
          alignment: Alignment.center,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              onTap: () => _onSelect(emoji),
              onLongPress: () => _onToggleFavorite(emoji),
              child: Container(
                decoration: BoxDecoration(
                  color: isActive
                      ? theme.colorScheme.primary.withValues(alpha: 0.18)
                      : AppColors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: isActive
                      ? Border.all(color: theme.colorScheme.primary, width: 1.5)
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 28)),
              ),
            ),
            if (isFav)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.warning,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
