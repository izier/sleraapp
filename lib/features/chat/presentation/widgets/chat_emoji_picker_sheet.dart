import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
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

class _ChatEmojiPickerSheetState extends ConsumerState<ChatEmojiPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'all';

  static const List<({String query, String icon})> _quickMoodFilters = [
    (query: 'heart', icon: SleraIcons.heart),
    (query: 'thumbs up', icon: SleraIcons.hand_thumbsup),
    (query: 'party', icon: SleraIcons.sparkles),
    (query: 'fire', icon: SleraIcons.flame),
    (query: 'smile', icon: SleraIcons.smiley),
  ];

  @override
  void dispose() {
    _searchController.dispose();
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

  String _localizedCategoryTitle(AppLocalizations l10n, String id) {
    switch (id) {
      case 'recent':
        return l10n.emojiCatRecent;
      case 'fav':
        return l10n.emojiCatFavorites;
      case 'smileys':
        return l10n.emojiCatSmileys;
      case 'gestures':
        return l10n.emojiCatGestures;
      case 'food':
        return l10n.emojiCatFood;
      case 'animals':
        return l10n.emojiCatAnimals;
      case 'activities':
        return l10n.emojiCatActivities;
      case 'travel':
        return l10n.emojiCatTravel;
      case 'objects':
        return l10n.emojiCatObjects;
      default:
        return l10n.reactions;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final l10n = AppLocalizations.of(context)!;
    final mediaAssets = ref.watch(chatMediaAssetsProvider);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.66,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.reactions,
                    style: AppTypography.headline.copyWith(
                      color: ext.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SleraIconButton.ghost(
                  size: SleraIconButtonSize.small,
                  appIcon: AppIcons.close,
                  iconColor: ext.textSecondary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // 2. Full-Width Search Bar with Quick Mood Filters (Telegram PC style)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
              decoration: BoxDecoration(
                color: ext.surfaceAltColor,
                borderRadius: AppRadius.pillRadius,
              ),
              child: Row(
                children: [
                  AppIcon.svg(
                    SleraIcons.search,
                    size: AppIconSize.inline,
                    color: ext.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                      style: AppTypography.footnote.copyWith(
                        color: ext.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.searchEmoji,
                        hintStyle: AppTypography.footnote.copyWith(
                          color: ext.textSecondary,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.xs),
                        child: AppIcon.svg(
                          SleraIcons.xmark_circleFill,
                          size: AppIconSize.inline,
                          color: ext.textSecondary,
                        ),
                      ),
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: _quickMoodFilters.map((mood) {
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _searchController.text = mood.query;
                            setState(() => _searchQuery = mood.query);
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(left: AppSpacing.sm),
                            child: AppIcon.svg(
                              mood.icon,
                              size: AppIconSize.inline,
                              color: ext.textSecondary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),

          // 3. Sectioned Emoji Grid Body
          Expanded(child: _buildEmojiBody(l10n, ext, mediaAssets)),

          // 4. Bottom Category Dock Strip
          _buildBottomDock(ext),
        ],
      ),
    );
  }

  Widget _buildEmojiBody(
    AppLocalizations l10n,
    AppThemeExtension ext,
    ChatMediaAssetsState mediaAssets,
  ) {
    if (_searchQuery.trim().isNotEmpty) {
      final results = ChatEmojiDataset.search(_searchQuery);
      if (results.isEmpty) {
        return AppEmptyState(
          svgAsset: SleraIcons.search,
          title: l10n.emojiNoResults,
          compact: true,
        );
      }
      return GridView.builder(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: AppSpacing.xs,
        ),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: AppSpacing.xs,
          crossAxisSpacing: AppSpacing.xs,
        ),
        itemCount: results.length,
        itemBuilder: (context, index) => _buildEmojiCell(results[index], ext),
      );
    }

    if (_selectedCategory != 'all') {
      final List<String> emojis;
      if (_selectedCategory == 'fav') {
        emojis = mediaAssets.favoriteEmojis.toList();
        if (emojis.isEmpty) {
          return AppEmptyState(
            svgAsset: SleraIcons.star,
            title: l10n.emojiEmptyFavorites,
            compact: true,
          );
        }
      } else if (_selectedCategory == 'recent') {
        emojis = mediaAssets.recentEmojis;
        if (emojis.isEmpty) {
          return AppEmptyState(
            svgAsset: SleraIcons.clock_expiry,
            title: l10n.emojiEmptyRecent,
            compact: true,
          );
        }
      } else {
        final category = ChatEmojiDataset.categories.firstWhere(
          (c) => c.id == _selectedCategory,
          orElse: () => ChatEmojiDataset.categories.first,
        );
        emojis = category.emojis;
      }

      return CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Text(
                _localizedCategoryTitle(l10n, _selectedCategory),
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ),
          _buildSliverGrid(emojis, ext),
        ],
      );
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        if (mediaAssets.recentEmojis.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Text(
                l10n.emojiCatRecent,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ),
          _buildSliverGrid(mediaAssets.recentEmojis.take(24).toList(), ext),
        ],
        if (mediaAssets.favoriteEmojis.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Text(
                l10n.emojiCatFavorites,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ),
          _buildSliverGrid(mediaAssets.favoriteEmojis.toList(), ext),
        ],
        for (final category in ChatEmojiDataset.categories) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Text(
                _localizedCategoryTitle(l10n, category.id),
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ),
          _buildSliverGrid(category.emojis, ext),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
      ],
    );
  }

  Widget _buildSliverGrid(List<String> emojis, AppThemeExtension ext) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: AppSpacing.xs,
          crossAxisSpacing: AppSpacing.xs,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildEmojiCell(emojis[index], ext),
          childCount: emojis.length,
        ),
      ),
    );
  }

  Widget _buildEmojiCell(String emoji, AppThemeExtension ext) {
    final isSelected = widget.activeEmoji == emoji;
    return InkWell(
      borderRadius: AppRadius.smRadius,
      onTap: () => _onSelect(emoji),
      onLongPress: () => _onToggleFavorite(emoji),
      child: Container(
        decoration: isSelected
            ? BoxDecoration(
                color: ext.tonalBg,
                borderRadius: AppRadius.smRadius,
                border: Border.all(color: ext.primaryText, width: 1.5),
              )
            : null,
        alignment: Alignment.center,
        child: Text(emoji, style: AppTypography.title1.copyWith(height: 1.1)),
      ),
    );
  }

  Widget _buildBottomDock(AppThemeExtension ext) {
    final dockItems = [
      (id: 'all', icon: SleraIcons.clock_expiry),
      (id: 'fav', icon: SleraIcons.star),
      for (final cat in ChatEmojiDataset.categories)
        (id: cat.id, icon: cat.iconSvg),
    ];

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ext.dividerColor, width: 0.5)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: dockItems.map((item) {
            final isSelected =
                _searchQuery.isEmpty && _selectedCategory == item.id;
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs / 2,
              ),
              child: InkWell(
                borderRadius: AppRadius.pillRadius,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                    _selectedCategory = item.id;
                  });
                },
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? ext.surfaceAltColor
                        : AppColors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AppIcon.svg(
                      item.icon,
                      size: AppIconSize.inline,
                      color: isSelected ? ext.primaryText : ext.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
