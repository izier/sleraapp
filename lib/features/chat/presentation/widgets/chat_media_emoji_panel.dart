import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../data/services/chat_sticker_gif_service.dart';
import '../../domain/entities/chat_gif.dart';
import '../../domain/entities/chat_sticker.dart';
import '../../domain/services/chat_emoji_dataset.dart';
import '../providers/chat_media_assets_provider.dart';

enum ChatMediaPanelTab { emojis, stickers, gifs }

class ChatMediaEmojiPanel extends ConsumerStatefulWidget {
  const ChatMediaEmojiPanel({
    super.key,
    required this.textController,
    required this.onStickerSelected,
    required this.onGifSelected,
    this.onClose,
    this.height = 320,
  });

  final TextEditingController textController;
  final ValueChanged<ChatSticker> onStickerSelected;
  final ValueChanged<ChatGif> onGifSelected;
  final VoidCallback? onClose;
  final double height;

  @override
  ConsumerState<ChatMediaEmojiPanel> createState() =>
      _ChatMediaEmojiPanelState();
}

class _ChatMediaEmojiPanelState extends ConsumerState<ChatMediaEmojiPanel> {
  ChatMediaPanelTab _currentTab = ChatMediaPanelTab.emojis;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _searchDebounce;

  // 'all' shows Telegram-style continuous scroll of Recent + Favorites + all categories
  String _emojiCategory = 'all';
  String _stickerCategory = 'all';
  String _gifCategory = 'Trending';

  static const List<({String query, String icon})> _quickMoodFilters = [
    (query: 'heart', icon: SleraIcons.heart),
    (query: 'thumbs up', icon: SleraIcons.hand_thumbsup),
    (query: 'party', icon: SleraIcons.sparkles),
    (query: 'fire', icon: SleraIcons.flame),
    (query: 'smile', icon: SleraIcons.smiley),
  ];

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchQueryChanged(String val) {
    setState(() => _searchQuery = val);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      final notifier = ref.read(chatMediaAssetsProvider.notifier);
      if (_currentTab == ChatMediaPanelTab.stickers) {
        notifier.loadRemoteStickers(val);
      } else if (_currentTab == ChatMediaPanelTab.gifs) {
        notifier.loadRemoteGifs(query: val, category: _gifCategory);
      }
    });
  }

  void _insertEmoji(String emoji) {
    HapticFeedback.lightImpact();
    ref.read(chatMediaAssetsProvider.notifier).recordRecentEmoji(emoji);

    final text = widget.textController.text;
    final selection = widget.textController.selection;
    if (selection.isValid && selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, emoji);
      widget.textController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: selection.start + emoji.length,
        ),
      );
    } else {
      final newText = '$text$emoji';
      widget.textController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    }
  }

  void _backspaceEmoji() {
    final text = widget.textController.text;
    if (text.isEmpty) return;
    HapticFeedback.selectionClick();

    final chars = text.characters;
    if (chars.isEmpty) return;

    final updated = chars.skipLast(1).toString();
    widget.textController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
  }

  Future<void> _pickAndAddSticker(AppLocalizations l10n) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 90,
      );
      if (picked == null || !mounted) return;

      final name = picked.name.split('.').first;
      final added = await ref
          .read(chatMediaAssetsProvider.notifier)
          .addCustomSticker(
            name: name.isNotEmpty ? name : l10n.customStickers,
            sourceFilePath: picked.path,
          );
      if (added != null && mounted) {
        SleraToast.success(context, l10n.stickerAddedToast);
      }
    } catch (e) {
      if (mounted) {
        SleraToast.error(context, l10n.failedToPickImage(e.toString()));
      }
    }
  }

  String _localizedEmojiCategoryTitle(AppLocalizations l10n, String id) {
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
        return l10n.emojiTab;
    }
  }

  String _searchPlaceholder(AppLocalizations l10n) {
    switch (_currentTab) {
      case ChatMediaPanelTab.emojis:
        return l10n.searchEmoji;
      case ChatMediaPanelTab.stickers:
        return l10n.searchStickers;
      case ChatMediaPanelTab.gifs:
        return l10n.searchGifs;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final l10n = AppLocalizations.of(context)!;
    final mediaAssets = ref.watch(chatMediaAssetsProvider);

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: ext.cardColor,
        border: Border(top: BorderSide(color: ext.dividerColor, width: 1)),
      ),
      child: Column(
        children: [
          // 1. Top 3-Column Tab Header (Telegram PC style)
          _buildTopTabBar(l10n, ext),

          // 2. Full-Width Search Bar with Quick Mood Filter Icons
          _buildFullWidthSearchBar(l10n, ext),

          // 3. Main Content Body
          Expanded(
            child: switch (_currentTab) {
              ChatMediaPanelTab.emojis => _buildEmojiBody(
                l10n,
                ext,
                mediaAssets,
              ),
              ChatMediaPanelTab.stickers => _buildStickerBody(
                l10n,
                ext,
                mediaAssets,
              ),
              ChatMediaPanelTab.gifs => _buildGifBody(
                l10n,
                ext,
                mediaAssets,
              ),
            },
          ),

          // 4. Bottom Category Dock Strip (for Emojis)
          if (_currentTab == ChatMediaPanelTab.emojis)
            _buildBottomEmojiDock(l10n, ext),
        ],
      ),
    );
  }

  Widget _buildTopTabBar(AppLocalizations l10n, AppThemeExtension ext) {
    final tabs = [
      (tab: ChatMediaPanelTab.emojis, label: l10n.emojiTab),
      (tab: ChatMediaPanelTab.stickers, label: l10n.stickers),
      (tab: ChatMediaPanelTab.gifs, label: l10n.gifs),
    ];

    return Container(
      height: 40,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ext.dividerColor, width: 0.5)),
      ),
      child: Row(
        children: tabs.map((item) {
          final isSelected = _currentTab == item.tab;
          return Expanded(
            child: InkWell(
              onTap: () {
                if (_currentTab == item.tab) return;
                HapticFeedback.selectionClick();
                _searchDebounce?.cancel();
                setState(() {
                  _currentTab = item.tab;
                  _searchController.clear();
                  _searchQuery = '';
                });
                final notifier = ref.read(chatMediaAssetsProvider.notifier);
                if (item.tab == ChatMediaPanelTab.gifs) {
                  notifier.loadRemoteGifs(category: _gifCategory);
                } else if (item.tab == ChatMediaPanelTab.stickers) {
                  notifier.loadRemoteStickers('');
                }
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    item.label,
                    style: AppTypography.labelMedium.copyWith(
                      color: isSelected ? ext.primaryText : ext.textSecondary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      bottom: 0,
                      child: Container(
                        width: 44,
                        height: 3,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppRadius.xs),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFullWidthSearchBar(
    AppLocalizations l10n,
    AppThemeExtension ext,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.base,
        AppSpacing.sm,
        AppSpacing.base,
        AppSpacing.xs,
      ),
      child: Container(
        height: 36,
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
                onChanged: _onSearchQueryChanged,
                style: AppTypography.footnote.copyWith(color: ext.textPrimary),
                decoration: InputDecoration(
                  hintText: _searchPlaceholder(l10n),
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
                  _onSearchQueryChanged('');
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
            else if (_currentTab == ChatMediaPanelTab.emojis)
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
    );
  }

  // ── 1. EMOJI BODY & BOTTOM DOCK ────────────────────────────────────

  Widget _buildEmojiBody(
    AppLocalizations l10n,
    AppThemeExtension ext,
    ChatMediaAssetsState mediaAssets,
  ) {
    // 1. Search Results Mode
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
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: AppSpacing.xs,
          crossAxisSpacing: AppSpacing.xs,
        ),
        itemCount: results.length,
        itemBuilder: (context, index) => _buildEmojiCell(results[index]),
      );
    }

    // 2. Single Category Filter Mode (if user selected a specific tab in dock)
    if (_emojiCategory != 'all') {
      final List<String> emojis;
      if (_emojiCategory == 'fav') {
        emojis = mediaAssets.favoriteEmojis.toList();
        if (emojis.isEmpty) {
          return AppEmptyState(
            svgAsset: SleraIcons.star,
            title: l10n.emojiEmptyFavorites,
            compact: true,
          );
        }
      } else if (_emojiCategory == 'recent') {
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
          (c) => c.id == _emojiCategory,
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
                AppSpacing.base,
                AppSpacing.xs,
                AppSpacing.base,
                AppSpacing.xs,
              ),
              child: Text(
                _localizedEmojiCategoryTitle(l10n, _emojiCategory),
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ),
          _buildSliverEmojiGrid(emojis),
        ],
      );
    }

    // 3. Default Telegram PC Sectioned Scroll ('all'):
    // Shows Recent (if any), Favorites (if any), then every Unicode Category with section headers.
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        if (mediaAssets.recentEmojis.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.base,
                AppSpacing.xs,
                AppSpacing.base,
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
          _buildSliverEmojiGrid(mediaAssets.recentEmojis.take(24).toList()),
        ],
        if (mediaAssets.favoriteEmojis.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.base,
                AppSpacing.sm,
                AppSpacing.base,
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
          _buildSliverEmojiGrid(mediaAssets.favoriteEmojis.toList()),
        ],
        for (final category in ChatEmojiDataset.categories) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.base,
                AppSpacing.sm,
                AppSpacing.base,
                AppSpacing.xs,
              ),
              child: Text(
                _localizedEmojiCategoryTitle(l10n, category.id),
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ),
          ),
          _buildSliverEmojiGrid(category.emojis),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
      ],
    );
  }

  Widget _buildSliverEmojiGrid(List<String> emojis) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: AppSpacing.xs,
          crossAxisSpacing: AppSpacing.xs,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildEmojiCell(emojis[index]),
          childCount: emojis.length,
        ),
      ),
    );
  }

  Widget _buildEmojiCell(String emoji) {
    return InkWell(
      borderRadius: AppRadius.smRadius,
      onTap: () => _insertEmoji(emoji),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        ref.read(chatMediaAssetsProvider.notifier).toggleFavoriteEmoji(emoji);
      },
      child: Center(
        child: Text(emoji, style: AppTypography.title1.copyWith(height: 1.1)),
      ),
    );
  }

  Widget _buildBottomEmojiDock(
    AppLocalizations l10n,
    AppThemeExtension ext,
  ) {
    final dockItems = [
      (id: 'all', icon: SleraIcons.clock_expiry),
      (id: 'fav', icon: SleraIcons.star),
      for (final cat in ChatEmojiDataset.categories)
        (id: cat.id, icon: cat.iconSvg),
    ];

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ext.dividerColor, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: dockItems.map((item) {
                  final isSelected =
                      _searchQuery.isEmpty && _emojiCategory == item.id;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: InkWell(
                      borderRadius: AppRadius.pillRadius,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                          _emojiCategory = item.id;
                        });
                      },
                      child: Container(
                        width: 32,
                        height: 32,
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
                            color: isSelected
                                ? ext.primaryText
                                : ext.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // Integrated Backspace Button on the Right
          InkWell(
            borderRadius: AppRadius.pillRadius,
            onTap: _backspaceEmoji,
            child: Container(
              width: 36,
              height: 32,
              margin: const EdgeInsets.only(left: AppSpacing.xs),
              decoration: BoxDecoration(
                color: ext.surfaceAltColor,
                borderRadius: AppRadius.pillRadius,
              ),
              child: Center(
                child: AppIcon.svg(
                  SleraIcons.arrow_left,
                  size: AppIconSize.inline,
                  color: ext.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. STICKER BODY ────────────────────────────────────────────────

  Widget _buildStickerBody(
    AppLocalizations l10n,
    AppThemeExtension ext,
    ChatMediaAssetsState mediaAssets,
  ) {
    final notifier = ref.read(chatMediaAssetsProvider.notifier);

    final List<ChatSticker> stickers;
    if (_searchQuery.trim().isNotEmpty) {
      stickers = notifier.searchStickers(_searchQuery);
    } else {
      stickers = notifier.getStickersByPack(_stickerCategory);
    }

    final showAddCard =
        _searchQuery.isEmpty &&
        (_stickerCategory == 'all' || _stickerCategory == 'custom');

    return Column(
      children: [
        // Sub-filter strip (Favorites, Recent, Custom + Open-Source Sticker Packs)
        SizedBox(
          height: 34,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildFilterChip(
                  label: l10n.stickerAllPacks,
                  isSelected: _stickerCategory == 'all',
                  ext: ext,
                  onTap: () => setState(() => _stickerCategory = 'all'),
                ),
                _buildFilterChip(
                  label: l10n.emojiCatFavorites,
                  iconSvg: SleraIcons.star,
                  isSelected: _stickerCategory == 'fav',
                  ext: ext,
                  onTap: () => setState(() => _stickerCategory = 'fav'),
                ),
                _buildFilterChip(
                  label: l10n.emojiCatRecent,
                  iconSvg: SleraIcons.clock_expiry,
                  isSelected: _stickerCategory == 'recent',
                  ext: ext,
                  onTap: () => setState(() => _stickerCategory = 'recent'),
                ),
                _buildFilterChip(
                  label: l10n.stickerMyStickersCount(
                    mediaAssets.customStickers.length,
                  ),
                  isSelected: _stickerCategory == 'custom',
                  ext: ext,
                  onTap: () => setState(() => _stickerCategory = 'custom'),
                ),
                ...ChatStickerGifService.stickerPacks.map(
                  (pack) => _buildFilterChip(
                    label: '${pack.iconEmoji} ${pack.title}',
                    isSelected: _stickerCategory == pack.id,
                    ext: ext,
                    onTap: () => setState(() => _stickerCategory = pack.id),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Expanded(
          child: (mediaAssets.isLoadingStickers && stickers.isEmpty)
              ? const Center(
                  child: AppleLoadingIndicator(size: AppIconSize.control),
                )
              : (stickers.isEmpty && !showAddCard)
              ? AppEmptyState(
                  svgAsset: _stickerCategory == 'fav'
                      ? SleraIcons.star
                      : SleraIcons.photo,
                  title: _stickerCategory == 'fav'
                      ? l10n.stickerEmptyFavorites
                      : _stickerCategory == 'recent'
                      ? l10n.stickerEmptyRecent
                      : l10n.stickerNoResults,
                  compact: true,
                )
              : GridView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.base,
                    vertical: AppSpacing.xs,
                  ),
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: stickers.length + (showAddCard ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (showAddCard && index == 0) {
                      return _buildAddStickerCard(l10n, ext);
                    }
                    final sticker = stickers[index - (showAddCard ? 1 : 0)];
                    final isFav = mediaAssets.favoriteStickerIds.contains(
                      sticker.id,
                    );
                    return _buildStickerTile(
                      sticker: sticker,
                      isFav: isFav,
                      ext: ext,
                      l10n: l10n,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAddStickerCard(AppLocalizations l10n, AppThemeExtension ext) {
    return InkWell(
      borderRadius: AppRadius.mdRadius,
      onTap: () => _pickAndAddSticker(l10n),
      child: Container(
        decoration: BoxDecoration(
          color: ext.surfaceAltColor,
          borderRadius: AppRadius.mdRadius,
          border: Border.all(color: ext.borderHairline, width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon.svg(
              SleraIcons.plus,
              size: AppIconSize.control,
              color: ext.primaryText,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.addSticker,
              style: AppTypography.caption2Emphasized.copyWith(
                color: ext.primaryText,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickerTile({
    required ChatSticker sticker,
    required bool isFav,
    required AppThemeExtension ext,
    required AppLocalizations l10n,
  }) {
    final notifier = ref.read(chatMediaAssetsProvider.notifier);

    return InkWell(
      borderRadius: AppRadius.mdRadius,
      onTap: () {
        HapticFeedback.lightImpact();
        notifier.recordRecentSticker(sticker.id, sticker: sticker);
        widget.onStickerSelected(sticker);
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        notifier.toggleFavoriteSticker(sticker.id, sticker: sticker);
        SleraToast.info(
          context,
          isFav
              ? l10n.stickerRemovedFromFavorites
              : l10n.stickerAddedToFavorites,
        );
      },
      child: ClipRRect(
        borderRadius: AppRadius.mdRadius,
        child: Container(
          color: ext.surfaceAltColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: _buildStickerImage(sticker, ext),
              ),
              if (isFav)
                Positioned(
                  top: AppSpacing.xs,
                  right: AppSpacing.xs,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: AppColors.warning,
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(
                      AppIcons.star,
                      size: 10,
                      color: AppColors.textOnPrimary,
                      selected: true,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStickerImage(ChatSticker sticker, AppThemeExtension ext) {
    final path = sticker.assetPath;
    if (sticker.localPath != null && sticker.localPath!.isNotEmpty) {
      return Image.file(
        File(sticker.localPath!),
        fit: BoxFit.contain,
        cacheWidth: 240,
        errorBuilder: (_, _, _) => _buildMediaFallback(SleraIcons.photo, ext),
      );
    }
    if (path.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: path,
        fit: BoxFit.contain,
        memCacheWidth: 240,
        placeholder: (_, _) => const Center(
          child: AppleLoadingIndicator(size: AppIconSize.inline),
        ),
        errorWidget: (_, _, _) => _buildMediaFallback(SleraIcons.photo, ext),
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => _buildMediaFallback(SleraIcons.photo, ext),
    );
  }

  // ── 3. GIF BODY ────────────────────────────────────────────────────

  Widget _buildGifBody(
    AppLocalizations l10n,
    AppThemeExtension ext,
    ChatMediaAssetsState mediaAssets,
  ) {
    final notifier = ref.read(chatMediaAssetsProvider.notifier);

    final List<ChatGif> gifs;
    if (_searchQuery.trim().isNotEmpty) {
      gifs = notifier.searchGifs(_searchQuery);
    } else if (_gifCategory == 'fav') {
      gifs = notifier.savedGifs;
    } else if (_gifCategory == 'recent') {
      gifs = notifier.recentGifs;
    } else {
      gifs = notifier.getGifsByCategory(_gifCategory);
    }

    final categories = [
      (id: 'Trending', label: l10n.gifTrending, icon: null),
      (id: 'fav', label: l10n.savedGifs, icon: SleraIcons.star),
      (id: 'recent', label: l10n.emojiCatRecent, icon: SleraIcons.clock_expiry),
      (id: 'Cooking', label: l10n.gifCatCooking, icon: null),
      (id: 'Food', label: l10n.gifCatFood, icon: null),
      (id: 'Reactions', label: l10n.gifCatReaction, icon: null),
      (id: 'Celebration', label: l10n.gifCatCelebration, icon: null),
    ];

    return Column(
      children: [
        SizedBox(
          height: 34,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: categories.map((cat) {
                return _buildFilterChip(
                  label: cat.label,
                  iconSvg: cat.icon,
                  isSelected: _gifCategory == cat.id,
                  ext: ext,
                  onTap: () {
                    setState(() => _gifCategory = cat.id);
                    if (cat.id != 'fav' && cat.id != 'recent') {
                      notifier.loadRemoteGifs(
                        query: _searchQuery,
                        category: cat.id,
                      );
                    }
                  },
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Expanded(
          child:
              (mediaAssets.isLoadingGifs &&
                  _gifCategory != 'fav' &&
                  _gifCategory != 'recent')
              ? const Center(
                  child: AppleLoadingIndicator(size: AppIconSize.control),
                )
              : gifs.isEmpty
              ? AppEmptyState(
                  svgAsset: _gifCategory == 'fav'
                      ? SleraIcons.star
                      : SleraIcons.play_circle,
                  title: _gifCategory == 'fav'
                      ? l10n.gifEmptySaved
                      : _gifCategory == 'recent'
                      ? l10n.gifEmptyRecent
                      : l10n.gifNoResults,
                  compact: true,
                )
              : GridView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.base,
                    vertical: AppSpacing.xs,
                  ),
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 1.45,
                  ),
                  itemCount: gifs.length,
                  itemBuilder: (context, index) {
                    final gif = gifs[index];
                    final isSaved = mediaAssets.savedGifIds.contains(gif.id);

                    return InkWell(
                      borderRadius: AppRadius.mdRadius,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        notifier.recordRecentGif(gif.id, gif: gif);
                        widget.onGifSelected(gif);
                      },
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        notifier.toggleSavedGif(gif.id, gif: gif);
                        SleraToast.info(
                          context,
                          isSaved
                              ? l10n.gifRemovedFromSaved
                              : l10n.gifAddedToSaved,
                        );
                      },
                      child: ClipRRect(
                        borderRadius: AppRadius.mdRadius,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: gif.effectivePreviewUrl,
                              fit: BoxFit.cover,
                              memCacheWidth: 320,
                              placeholder: (_, _) => Container(
                                color: ext.surfaceAltColor,
                                child: const Center(
                                  child: AppleLoadingIndicator(
                                    size: AppIconSize.inline,
                                  ),
                                ),
                              ),
                              errorWidget: (_, _, _) => _buildMediaFallback(
                                SleraIcons.play_circle,
                                ext,
                              ),
                            ),
                            if (isSaved)
                              Positioned(
                                top: AppSpacing.xs,
                                right: AppSpacing.xs,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: AppColors.warning,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const AppIcon(
                                    AppIcons.star,
                                    size: 10,
                                    color: AppColors.textOnPrimary,
                                    selected: true,
                                  ),
                                ),
                              ),
                            Positioned(
                              left: AppSpacing.xs,
                              bottom: AppSpacing.xs,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.overlayMid,
                                  borderRadius: AppRadius.xsRadius,
                                ),
                                child: Text(
                                  l10n.gifBadgeLabel,
                                  style: AppTypography.caption2Emphasized
                                      .copyWith(color: AppColors.textOnPrimary),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ── SHARED UI HELPERS ──────────────────────────────────────────────

  Widget _buildFilterChip({
    required String label,
    String? iconSvg,
    required bool isSelected,
    required AppThemeExtension ext,
    required VoidCallback onTap,
  }) {
    final bgColor = isSelected ? AppColors.primary : ext.surfaceAltColor;
    final fgColor = isSelected ? AppColors.textOnPrimary : ext.textSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs / 2),
      child: InkWell(
        borderRadius: AppRadius.pillRadius,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: AppRadius.pillRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (iconSvg != null) ...[
                AppIcon.svg(
                  iconSvg,
                  size: AppIconSize.micro,
                  color: fgColor,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                label,
                style: AppTypography.caption2.copyWith(
                  color: fgColor,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaFallback(String iconSvg, AppThemeExtension ext) {
    return Container(
      color: ext.surfaceAltColor,
      child: Center(
        child: AppIcon.svg(
          iconSvg,
          size: AppIconSize.control,
          color: ext.textSecondary,
        ),
      ),
    );
  }
}
