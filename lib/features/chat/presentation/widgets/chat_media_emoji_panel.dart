import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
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

  String _emojiCategory = 'smileys';
  String _stickerCategory = 'all';
  String _gifCategory = 'Trending';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _insertEmoji(String emoji) {
    HapticFeedback.lightImpact();
    ref.read(chatMediaAssetsProvider.notifier).recordRecentEmoji(emoji);

    final text = widget.textController.text;
    final selection = widget.textController.selection;

    if (!selection.isValid || selection.baseOffset < 0) {
      widget.textController.text = text + emoji;
      widget.textController.selection = TextSelection.collapsed(
        offset: widget.textController.text.length,
      );
      return;
    }

    final newText = text.replaceRange(selection.start, selection.end, emoji);
    final newOffset = selection.start + emoji.length;
    widget.textController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }

  void _backspace() {
    HapticFeedback.lightImpact();
    final text = widget.textController.text;
    final selection = widget.textController.selection;
    if (text.isEmpty) return;

    if (!selection.isValid || selection.baseOffset <= 0) {
      final characters = text.characters;
      if (characters.isNotEmpty) {
        widget.textController.text = characters.skipLast(1).toString();
        widget.textController.selection = TextSelection.collapsed(
          offset: widget.textController.text.length,
        );
      }
      return;
    }

    if (selection.start != selection.end) {
      final newText = text.replaceRange(selection.start, selection.end, '');
      widget.textController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start),
      );
      return;
    }

    final prefix = text.substring(0, selection.start).characters;
    final suffix = text.substring(selection.end);
    if (prefix.isNotEmpty) {
      final updatedPrefix = prefix.skipLast(1).toString();
      widget.textController.value = TextEditingValue(
        text: updatedPrefix + suffix,
        selection: TextSelection.collapsed(offset: updatedPrefix.length),
      );
    }
  }

  Future<void> _pickAndAddCustomSticker() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 600,
    );

    if (picked == null || !mounted) return;

    final nameController = TextEditingController(text: 'My Sticker');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Custom Sticker'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Sticker Name',
            hintText: 'e.g. Delicious Meal',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final sticker = await ref
          .read(chatMediaAssetsProvider.notifier)
          .addCustomSticker(
            name: nameController.text,
            sourceFilePath: picked.path,
          );

      if (sticker != null && mounted) {
        SleraToast.success(context, 'Sticker added to collection!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context);

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
            width: 0.8,
          ),
        ),
      ),
      child: Column(
        children: [
          // Top Navigation Bar: Search + Tab Switcher (Emojis, Stickers, GIFs)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.2,
                  ),
                ),
              ),
            ),
            child: Row(
              children: [
                // 3 Mode Switchers (Telegram Style)
                _buildModePill(
                  tab: ChatMediaPanelTab.emojis,
                  title: 'Emoji',
                  icon: AppIcons.smiley,
                  theme: theme,
                ),
                const SizedBox(width: 6),
                _buildModePill(
                  tab: ChatMediaPanelTab.stickers,
                  title: t?.stickers ?? 'Stickers',
                  icon: AppIcons.sticker,
                  theme: theme,
                ),
                const SizedBox(width: 6),
                _buildModePill(
                  tab: ChatMediaPanelTab.gifs,
                  title: t?.gifs ?? 'GIFs',
                  icon: AppIcons.gif,
                  theme: theme,
                ),
                const Spacer(),

                // Search Bar Input Trigger
                Expanded(
                  flex: 3,
                  child: Container(
                    height: 32,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.6),
                      borderRadius: AppRadius.pillRadius,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        AppIcon(
                          AppIcons.search,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.7,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: AppTypography.caption1,
                            decoration: InputDecoration(
                              hintText: _currentTab == ChatMediaPanelTab.emojis
                                  ? (t?.searchEmoji ?? 'Search emoji...')
                                  : (_currentTab == ChatMediaPanelTab.stickers
                                        ? (t?.searchStickers ??
                                              'Search stickers...')
                                        : (t?.searchGifs ?? 'Search GIFs...')),
                              hintStyle: AppTypography.caption1.copyWith(
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.6),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (val) {
                              setState(() => _searchQuery = val);
                            },
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            child: AppIcon(
                              AppIcons.close,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main View by Tab
          Expanded(
            child: switch (_currentTab) {
              ChatMediaPanelTab.emojis => _buildEmojiView(theme, isDark),
              ChatMediaPanelTab.stickers => _buildStickersView(theme, isDark),
              ChatMediaPanelTab.gifs => _buildGifsView(theme, isDark),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModePill({
    required ChatMediaPanelTab tab,
    required String title,
    required AppIconPair icon,
    required ThemeData theme,
  }) {
    final isSelected = _currentTab == tab;

    return InkWell(
      borderRadius: AppRadius.pillRadius,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _currentTab = tab;
          _searchController.clear();
          _searchQuery = '';
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.16)
              : AppColors.transparent,
          borderRadius: AppRadius.pillRadius,
          border: isSelected
              ? Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.35),
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              icon,
              size: 15,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              title,
              style: AppTypography.caption1.copyWith(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── EMOJIS VIEW ───────────────────────────────────────────────────────────

  Widget _buildEmojiView(ThemeData theme, bool isDark) {
    final mediaAssets = ref.watch(chatMediaAssetsProvider);
    final isSearching = _searchQuery.trim().isNotEmpty;

    if (isSearching) {
      final results = ChatEmojiDataset.search(_searchQuery);
      if (results.isEmpty) {
        return Center(
          child: Text(
            'No emoji found for "$_searchQuery"',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        );
      }
      return _buildEmojiGrid(results, theme);
    }

    final List<String> currentEmojis;
    if (_emojiCategory == 'fav') {
      currentEmojis = mediaAssets.favoriteEmojis.toList();
    } else if (_emojiCategory == 'recent') {
      currentEmojis = mediaAssets.recentEmojis;
    } else {
      final cat = ChatEmojiDataset.categories.firstWhere(
        (c) => c.id == _emojiCategory,
        orElse: () => ChatEmojiDataset.categories.first,
      );
      currentEmojis = cat.emojis;
    }

    return Column(
      children: [
        // Category Navigation Row with Slera Icons
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildCategoryIconButton(
                  id: 'fav',
                  icon: AppIcon(
                    AppIcons.star,
                    size: 16,
                    color: _emojiCategory == 'fav' ? AppColors.warning : null,
                  ),
                  tooltip: 'Favorites',
                  isSelected: _emojiCategory == 'fav',
                  theme: theme,
                ),
                _buildCategoryIconButton(
                  id: 'recent',
                  icon: const AppIcon.svg(SleraIcons.clock_expiry, size: 16),
                  tooltip: 'Recent',
                  isSelected: _emojiCategory == 'recent',
                  theme: theme,
                ),
                ...ChatEmojiDataset.categories.map((cat) {
                  return _buildCategoryIconButton(
                    id: cat.id,
                    icon: AppIcon.svg(cat.iconSvg, size: 16),
                    tooltip: cat.title,
                    isSelected: _emojiCategory == cat.id,
                    theme: theme,
                  );
                }),
              ],
            ),
          ),
        ),

        // Emojis Grid + Fixed Backspace Button (Telegram Style)
        Expanded(
          child: Stack(
            children: [
              _buildEmojiGrid(
                currentEmojis,
                theme,
                emptyMessage: _emojiCategory == 'fav'
                    ? 'No favorite emojis yet.\nLong-press any emoji to star it!'
                    : (_emojiCategory == 'recent'
                          ? 'No recent emojis yet.'
                          : null),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: FloatingActionButton.small(
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  elevation: 4,
                  onPressed: _backspace,
                  child: AppIcon(
                    AppIcons.close,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryIconButton({
    required String id,
    required Widget icon,
    required String tooltip,
    required bool isSelected,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton(
        icon: icon,
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          backgroundColor: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.16)
              : AppColors.transparent,
          shape: const CircleBorder(),
        ),
        onPressed: () {
          HapticFeedback.selectionClick();
          setState(() => _emojiCategory = id);
        },
      ),
    );
  }

  Widget _buildEmojiGrid(
    List<String> emojis,
    ThemeData theme, {
    String? emptyMessage,
  }) {
    if (emojis.isEmpty && emptyMessage != null) {
      return Center(
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
      );
    }

    final favs = ref.watch(
      chatMediaAssetsProvider.select((s) => s.favoriteEmojis),
    );

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(10, 8, 54, 12),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1.0,
      ),
      itemCount: emojis.length,
      itemBuilder: (context, index) {
        final emoji = emojis[index];
        final isFav = favs.contains(emoji);

        return InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: () => _insertEmoji(emoji),
          onLongPress: () {
            HapticFeedback.mediumImpact();
            ref
                .read(chatMediaAssetsProvider.notifier)
                .toggleFavoriteEmoji(emoji);
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 26)),
              if (isFav)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: AppColors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── STICKERS VIEW ─────────────────────────────────────────────────────────

  Widget _buildStickersView(ThemeData theme, bool isDark) {
    final assetsNotifier = ref.read(chatMediaAssetsProvider.notifier);
    final mediaAssets = ref.watch(chatMediaAssetsProvider);

    final List<ChatSticker> stickers;
    if (_searchQuery.trim().isNotEmpty) {
      stickers = assetsNotifier.searchStickers(_searchQuery);
    } else if (_stickerCategory == 'fav') {
      stickers = assetsNotifier.favoriteStickers;
    } else if (_stickerCategory == 'recent') {
      stickers = assetsNotifier.recentStickers;
    } else if (_stickerCategory == 'custom') {
      stickers = mediaAssets.customStickers;
    } else {
      stickers = assetsNotifier.allStickers;
    }

    return Column(
      children: [
        // Sticker Pack Pills
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildPill(
                  id: 'all',
                  label: 'All Packs',
                  isSelected: _stickerCategory == 'all',
                  onTap: () => setState(() => _stickerCategory = 'all'),
                  theme: theme,
                ),
                _buildPill(
                  id: 'fav',
                  label: '⭐ Favorites',
                  isSelected: _stickerCategory == 'fav',
                  onTap: () => setState(() => _stickerCategory = 'fav'),
                  theme: theme,
                ),
                _buildPill(
                  id: 'recent',
                  label: 'Recent',
                  isSelected: _stickerCategory == 'recent',
                  onTap: () => setState(() => _stickerCategory = 'recent'),
                  theme: theme,
                ),
                _buildPill(
                  id: 'custom',
                  label: 'My Stickers (${mediaAssets.customStickers.length})',
                  isSelected: _stickerCategory == 'custom',
                  onTap: () => setState(() => _stickerCategory = 'custom'),
                  theme: theme,
                ),
              ],
            ),
          ),
        ),

        // Stickers Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(AppSpacing.sm),
            physics: const BouncingScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.95,
            ),
            itemCount: stickers.length + 1, // +1 for "Add Custom Sticker" card
            itemBuilder: (context, index) {
              if (index == 0) {
                // Add Sticker Card
                return InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: _pickAndAddCustomSticker,
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.4,
                        ),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(
                          AppIcons.add,
                          size: 26,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add Sticker',
                          style: AppTypography.caption2.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              final sticker = stickers[index - 1];
              final isFav = mediaAssets.favoriteStickerIds.contains(sticker.id);

              return InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () {
                  HapticFeedback.lightImpact();
                  assetsNotifier.recordRecentSticker(sticker.id);
                  widget.onStickerSelected(sticker);
                },
                onLongPress: () {
                  _showStickerOptions(sticker, isFav);
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: CachedNetworkImage(
                          imageUrl: sticker.imageUrl,
                          fit: BoxFit.contain,
                          placeholder: (_, _) => const Center(
                            child: AppleLoadingIndicator(size: 16),
                          ),
                          errorWidget: (_, _, _) => Center(
                            child: AppIcon(
                              AppIcons.sticker,
                              size: 32,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isFav)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: AppColors.warning,
                            shape: BoxShape.circle,
                          ),
                          child: const AppIcon(
                            AppIcons.star,
                            size: 10,
                            color: Colors.white,
                            selected: true,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showStickerOptions(ChatSticker sticker, bool isFav) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: AppIcon(
                AppIcons.star,
                color: isFav ? AppColors.warning : null,
              ),
              title: Text(isFav ? 'Remove from Favorites' : 'Add to Favorites'),
              onTap: () {
                Navigator.of(ctx).pop();
                ref
                    .read(chatMediaAssetsProvider.notifier)
                    .toggleFavoriteSticker(sticker.id);
              },
            ),
            if (sticker.isCustom)
              ListTile(
                leading: const AppIcon(AppIcons.delete, color: AppColors.error),
                title: const Text(
                  'Delete Custom Sticker',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ref
                      .read(chatMediaAssetsProvider.notifier)
                      .deleteCustomSticker(sticker.id);
                  SleraToast.info(context, 'Sticker deleted');
                },
              ),
          ],
        ),
      ),
    );
  }

  // ── GIFS VIEW ─────────────────────────────────────────────────────────────

  Widget _buildGifsView(ThemeData theme, bool isDark) {
    final assetsNotifier = ref.read(chatMediaAssetsProvider.notifier);
    final mediaAssets = ref.watch(chatMediaAssetsProvider);

    final List<ChatGif> gifs;
    if (_searchQuery.trim().isNotEmpty) {
      gifs = assetsNotifier.searchGifs(_searchQuery);
    } else if (_gifCategory == 'fav') {
      gifs = assetsNotifier.savedGifs;
    } else if (_gifCategory == 'recent') {
      gifs = assetsNotifier.recentGifs;
    } else {
      gifs = assetsNotifier.getGifsByCategory(_gifCategory);
    }

    return Column(
      children: [
        // Category Pills
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildPill(
                  id: 'fav',
                  label: '⭐ Saved GIFs',
                  isSelected: _gifCategory == 'fav',
                  onTap: () => setState(() => _gifCategory = 'fav'),
                  theme: theme,
                ),
                _buildPill(
                  id: 'recent',
                  label: 'Recent',
                  isSelected: _gifCategory == 'recent',
                  onTap: () => setState(() => _gifCategory = 'recent'),
                  theme: theme,
                ),
                ...[
                  'Trending',
                  'Cooking',
                  'Food',
                  'Reactions',
                  'Celebration',
                  'Memes',
                ].map(
                  (cat) => _buildPill(
                    id: cat,
                    label: cat,
                    isSelected: _gifCategory == cat,
                    onTap: () => setState(() => _gifCategory = cat),
                    theme: theme,
                  ),
                ),
              ],
            ),
          ),
        ),

        // GIFs Grid
        Expanded(
          child: gifs.isEmpty
              ? Center(
                  child: Text(
                    'No GIFs found.',
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.35,
                  ),
                  itemCount: gifs.length,
                  itemBuilder: (context, index) {
                    final gif = gifs[index];
                    final isSaved = mediaAssets.savedGifIds.contains(gif.id);

                    return InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        assetsNotifier.recordRecentGif(gif.id);
                        widget.onGifSelected(gif);
                      },
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        assetsNotifier.toggleSavedGif(gif.id);
                        SleraToast.info(
                          context,
                          isSaved
                              ? 'Removed from Saved GIFs'
                              : 'Added to Saved GIFs ⭐',
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: gif.effectivePreviewUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => Container(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                child: const Center(
                                  child: AppleLoadingIndicator(size: 16),
                                ),
                              ),
                              errorWidget: (_, _, _) => Container(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                child: Center(
                                  child: AppIcon(
                                    AppIcons.gif,
                                    size: 24,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            // Saved Star Badge
                            if (isSaved)
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: AppColors.warning,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const AppIcon(
                                    AppIcons.star,
                                    size: 11,
                                    color: Colors.white,
                                    selected: true,
                                  ),
                                ),
                              ),
                            // Title & GIF Pill
                            Positioned(
                              left: 6,
                              bottom: 6,
                              right: 6,
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.65,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'GIF',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      gif.title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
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

  Widget _buildPill({
    required String id,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: InkWell(
        borderRadius: AppRadius.pillRadius,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primary.withValues(alpha: 0.16)
                : theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
            borderRadius: AppRadius.pillRadius,
            border: isSelected
                ? Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.4),
                  )
                : null,
          ),
          child: Text(
            label,
            style: AppTypography.caption2.copyWith(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
