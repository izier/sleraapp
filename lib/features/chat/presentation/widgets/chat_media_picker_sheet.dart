import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/ingredient_name_cleaner.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/pending_chat_media.dart';
import '../pages/chat_image_editor_page.dart';
import '../providers/chat_provider.dart';
import 'chat_location_picker_sheet.dart';
import 'create_checklist_sheet.dart';
import 'create_poll_sheet.dart';

enum ChatAttachmentAction {
  poll,
  recipe,
  shoppingList,
  checklist,
  pantryItem,
  location,
  bite,
}

class ChatMediaPickerResult {
  const ChatMediaPickerResult({
    this.mediaList = const [],
    this.action,
    this.locationResult,
  });

  final List<PendingChatMedia> mediaList;
  final ChatAttachmentAction? action;
  final ChatLocationResult? locationResult;
}

class ChatMediaPickerSheet extends ConsumerStatefulWidget {
  const ChatMediaPickerSheet({
    super.key,
    this.roomId,
  });

  final String? roomId;

  static Future<ChatMediaPickerResult?> show(BuildContext context, {String? roomId}) {
    return AppBottomSheet.show<ChatMediaPickerResult>(
      context: context,
      scrollable: false,
      maxHeightFactor: 0.88,
      child: ChatMediaPickerSheet(roomId: roomId),
    );
  }

  @override
  ConsumerState<ChatMediaPickerSheet> createState() => _ChatMediaPickerSheetState();
}

class _ChatMediaPickerSheetState extends ConsumerState<ChatMediaPickerSheet> {
  final ImagePicker _systemPicker = ImagePicker();

  List<AssetPathEntity> _albums = [];
  AssetPathEntity? _selectedAlbum;
  List<AssetEntity> _assets = [];

  final List<AssetEntity> _selectedAssets = [];
  final Map<String, Uint8List> _thumbnailCache = {};
  bool _isLoading = true;
  bool _hasPermission = false;
  bool _sendInHighQuality = false;

  int _selectedCategoryIndex = 0; // 0: Gallery, 1: File, 2: Location, 3: Recipe, 4: Shopping, 5: Poll

  @override
  void initState() {
    super.initState();
    _loadDeviceMedia();
  }

  Future<void> _loadDeviceMedia() async {
    if (kIsWeb) {
      if (mounted) {
        setState(() {
          _hasPermission = true;
          _isLoading = false;
        });
      }
      return;
    }
    setState(() => _isLoading = true);
    try {
      final PermissionState ps = await PhotoManager.requestPermissionExtend();
      if (!ps.isAuth && !ps.hasAccess) {
        if (mounted) {
          setState(() {
            _hasPermission = false;
            _isLoading = false;
          });
        }
        return;
      }

      _hasPermission = true;
      final filterOption = FilterOptionGroup(
        orders: [
          const OrderOption(
            type: OrderOptionType.createDate,
            asc: false,
          ),
        ],
      );

      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.all,
        hasAll: true,
        filterOption: filterOption,
      );

      if (albums.isNotEmpty) {
        _albums = albums;
        _selectedAlbum = albums.first;
        final count = await _selectedAlbum!.assetCountAsync;
        final items = await _selectedAlbum!.getAssetListRange(
          start: 0,
          end: count > 300 ? 300 : count,
        );
        items.sort((a, b) => b.createDateTime.compareTo(a.createDateTime));
        _assets = items;
      }

      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('[ChatMediaPickerSheet] Error loading media: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectAlbum(AssetPathEntity album) async {
    setState(() {
      _selectedAlbum = album;
      _isLoading = true;
    });

    try {
      final count = await album.assetCountAsync;
      final items = await album.getAssetListRange(
        start: 0,
        end: count > 300 ? 300 : count,
      );
      items.sort((a, b) => b.createDateTime.compareTo(a.createDateTime));
      if (mounted) {
        setState(() {
          _assets = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _toggleAssetSelection(AssetEntity asset) {
    setState(() {
      if (_selectedAssets.contains(asset)) {
        _selectedAssets.remove(asset);
      } else {
        _selectedAssets.add(asset);
      }
    });
  }

  Future<void> _handleMediaTap(AssetEntity asset) async {
    if (_selectedAssets.isNotEmpty) {
      _toggleAssetSelection(asset);
      return;
    }

    final file = await asset.file;
    if (file == null || !mounted) return;

    if (asset.type == AssetType.video) {
      Navigator.of(context).pop(
        ChatMediaPickerResult(
          mediaList: [
            PendingChatMedia(
              file: file,
              isVideo: true,
              durationSeconds: asset.duration > 0 ? asset.duration.toDouble() : null,
            ),
          ],
        ),
      );
      return;
    }

    // Photo -> 1 tap to open editor then attach
    final result = await Navigator.of(context).push<EditedImageResult>(
      MaterialPageRoute(
        builder: (_) => ChatImageEditorPage(imageFile: file),
      ),
    );

    if (result != null && mounted) {
      Navigator.of(context).pop(
        ChatMediaPickerResult(
          mediaList: [
            PendingChatMedia(
              file: File(result.filePath),
              isVideo: false,
              isViewOnce: result.isViewOnce,
              ephemeralSeconds: result.ephemeralSeconds,
            ),
          ],
        ),
      );
    }
  }

  void _handleMediaLongPress(AssetEntity asset) {
    _toggleAssetSelection(asset);
  }

  Future<void> _pickFromCamera() async {
    try {
      final XFile? photo = await _systemPicker.pickImage(
        source: ImageSource.camera,
        imageQuality: _sendInHighQuality ? 100 : 90,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        if (!mounted) return;
        final pending = PendingChatMedia(
          file: kIsWeb ? null : File(photo.path),
          bytes: bytes,
          fileName: photo.name,
          isVideo: false,
        );
        Navigator.of(context).pop(ChatMediaPickerResult(mediaList: [pending]));
      }
    } catch (e) {
      debugPrint('[ChatMediaPickerSheet] Camera error: $e');
    }
  }

  Future<void> _pickWithSystemAppChooser() async {
    try {
      final List<XFile> picked = await _systemPicker.pickMultipleMedia(
        imageQuality: _sendInHighQuality ? 100 : 90,
      );
      if (picked.isNotEmpty) {
        final list = <PendingChatMedia>[];
        for (final x in picked) {
          final bytes = await x.readAsBytes();
          list.add(
            PendingChatMedia(
              file: kIsWeb ? null : File(x.path),
              bytes: bytes,
              fileName: x.name,
              isVideo: x.path.toLowerCase().endsWith('.mp4') ||
                  x.path.toLowerCase().endsWith('.mov') ||
                  x.name.toLowerCase().endsWith('.mp4') ||
                  x.name.toLowerCase().endsWith('.mov'),
            ),
          );
        }
        if (mounted) {
          Navigator.of(context).pop(ChatMediaPickerResult(mediaList: list));
        }
      }
    } catch (e) {
      debugPrint('[ChatMediaPickerSheet] System app chooser error: $e');
    }
  }

  Future<void> _submitSelectedMedia() async {
    if (_selectedAssets.isEmpty) return;
    setState(() => _isLoading = true);

    final List<PendingChatMedia> resultMedia = [];
    for (final asset in _selectedAssets) {
      final file = await asset.file;
      if (file != null) {
        final isVideo = asset.type == AssetType.video;
        resultMedia.add(
          PendingChatMedia(
            file: file,
            isVideo: isVideo,
            durationSeconds: asset.duration > 0 ? asset.duration.toDouble() : null,
          ),
        );
      }
    }

    if (mounted) {
      Navigator.of(context).pop(ChatMediaPickerResult(mediaList: resultMedia));
    }
  }

  void _showAlbumPickerSheet() {
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show<void>(
      context: context,
      title: t.selectAlbum,
      scrollable: false,
      maxHeightFactor: 0.65,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.5,
        child: ListView.builder(
          physics: const BouncingScrollPhysics(),
          itemCount: _albums.length,
          itemBuilder: (context, index) {
            final album = _albums[index];
            final isSelected = album.id == _selectedAlbum?.id;
            final ext = AppThemeExtension.of(context);

            return FutureBuilder<int>(
              future: album.assetCountAsync,
              builder: (context, snapshot) {
                final count = snapshot.data ?? 0;
                return SleraListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: ext.surfaceAltColor,
                      borderRadius: AppRadius.xsRadius,
                    ),
                    child: AppIcon(
                      AppIcons.folder,
                      selected: true,
                      color: ext.primaryText,
                    ),
                  ),
                  title: album.name,
                  subtitle: '$count items',
                  trailing: isSelected
                      ? AppIcon(AppIcons.check, color: ext.primaryText)
                      : null,
                  onTap: () {
                    Navigator.pop(context);
                    _selectAlbum(album);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _onCategoryTapped(int index) {
    setState(() => _selectedCategoryIndex = index);
  }

  Widget _buildRecipePickerView(AppLocalizations t) {
    return Consumer(
      builder: (context, ref, _) {
        final user = ref.watch(authStateProvider).value;
        if (user == null) return const Center(child: AppleLoadingIndicator());
        final myRecipesAsync = ref.watch(userRecipesProvider(user.id));
        final allRecipesAsync = ref.watch(allSearchableRecipesProvider);
        return myRecipesAsync.when(
          data: (myRecipes) {
            final allRecipes = allRecipesAsync.asData?.value ?? const [];
            final seen = <String>{};
            final recipes = [
              for (final r in myRecipes)
                if (seen.add(r.id)) r,
              for (final r in allRecipes)
                if (seen.add(r.id)) r,
            ];
            if (recipes.isEmpty) {
              return AppEmptyState.empty(
                iconPair: AppIcons.recipes,
                title: t.noRecipesFound,
                compact: true,
              );
            }
            return ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: recipes.length,
              itemBuilder: (context, index) {
                final recipe = recipes[index];
                return SleraListTile(
                  leading: RecipeImage(
                    url: recipe.mainImageUrl,
                    borderRadius: AppRadius.xsRadius,
                    width: 44,
                    height: 44,
                  ),
                  title: recipe.title,
                  subtitle:
                      '${recipe.servings} servings • ${recipe.ingredients.length} ingredients',
                  onTap: () {
                    if (widget.roomId != null) {
                      ref.read(chatControllerProvider).sendRecipe(
                            roomId: widget.roomId!,
                            recipe: recipe,
                          );
                      Navigator.of(context).pop();
                    } else {
                      Navigator.of(context).pop(
                        const ChatMediaPickerResult(action: ChatAttachmentAction.recipe),
                      );
                    }
                  },
                );
              },
            );
          },
          loading: () => const Center(child: AppleLoadingIndicator()),
          error: (e, _) => AppEmptyState.error(title: e.toString(), compact: true),
        );
      },
    );
  }

  Widget _buildShoppingListView(AppLocalizations t) {
    return Consumer(
      builder: (context, ref, _) {
        final ext = AppThemeExtension.of(context);
        final itemsAsync = ref.watch(shoppingListProvider);
        return itemsAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return AppEmptyState.empty(
                iconPair: AppIcons.shopping,
                title: t.chatEmptyShoppingList,
                compact: true,
              );
            }
            return Column(
              children: [
                if (items.length > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: SleraButton.filled(
                      size: SleraButtonSize.small,
                      width: double.infinity,
                      icon: const AppIcon(
                        AppIcons.addToCart,
                        size: AppIconSize.inline,
                        color: AppColors.textOnPrimary,
                      ),
                      label: t.chatShoppingShareAll(items.length),
                      onPressed: () {
                        if (widget.roomId != null) {
                          final allFormatted = items.map((i) {
                            final qty = _formatChatShoppingQty(
                              i.quantity,
                              i.quantityUnit,
                            );
                            final name = IngredientNameCleaner.displayName(
                              i.name,
                            );
                            return qty.isNotEmpty ? '$qty $name' : name;
                          }).toList();
                          ref.read(chatControllerProvider).shareShoppingList(
                                roomId: widget.roomId!,
                                title: t.shopping,
                                items: allFormatted,
                              );
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final qtyStr = _formatChatShoppingQty(
                        item.quantity,
                        item.quantityUnit,
                      );
                      final displayName = IngredientNameCleaner.displayName(
                        item.name,
                      );
                      return SleraListTile(
                        leading: item.isChecked
                            ? AppIcon(
                                AppIcons.checkCircle,
                                selected: true,
                                color: ext.successText,
                              )
                            : AppIcon(
                                AppIcons.circle,
                                color: ext.textTertiary,
                              ),
                        title: displayName,
                        subtitle: qtyStr,
                        onTap: () {
                          if (widget.roomId != null) {
                            ref.read(chatControllerProvider).shareShoppingList(
                                  roomId: widget.roomId!,
                                  title: displayName,
                                  items: [
                                    qtyStr.isNotEmpty
                                        ? '$qtyStr $displayName'
                                        : displayName,
                                  ],
                                );
                            Navigator.of(context).pop();
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: AppleLoadingIndicator()),
          error: (e, _) => AppEmptyState.error(title: e.toString(), compact: true),
        );
      },
    );
  }

  String _formatChatShoppingQty(String rawQty, String rawUnit) {
    final qty = rawQty.trim();
    final unit = rawUnit.trim();
    if (qty.isEmpty) return unit;
    if (unit.isEmpty) return qty;
    final lowerQty = qty.toLowerCase();
    final lowerUnit = unit.toLowerCase();
    if (lowerQty.endsWith(' $lowerUnit') || lowerQty == lowerUnit) {
      return qty;
    }
    return '$qty $unit';
  }

  String _formatDuration(int seconds) {
    if (seconds <= 0) return '';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  AppIconPair _getFileIcon(AssetEntity asset) {
    if (asset.type == AssetType.video) return AppIcons.video;
    if (asset.type == AssetType.audio) return AppIcons.musicNote;
    if (asset.type == AssetType.image) return AppIcons.gallery;
    return AppIcons.docText;
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Album Dropdown ("Gallery ▾") and More Options ("⋮")
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
              child: Row(
                children: [
                  const SizedBox(width: 40),
                  const Spacer(),

                  // Album Dropdown Button / Header Title
                  GestureDetector(
                    onTap: _selectedCategoryIndex == 0 ? _showAlbumPickerSheet : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
                      decoration: BoxDecoration(
                        color: ext.surfaceAltColor,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedCategoryIndex == 0
                                ? (_selectedAlbum != null
                                    ? (_selectedAlbum!.name == 'Recent'
                                        ? t.chatMediaTab
                                        : _selectedAlbum!.name)
                                    : t.chatMediaTab)
                                : (_selectedCategoryIndex == 1
                                    ? t.chatFilesTab
                                    : (_selectedCategoryIndex == 2
                                        ? t.chatLocation
                                        : (_selectedCategoryIndex == 3
                                            ? t.recipes
                                            : (_selectedCategoryIndex == 4
                                                ? t.shopping
                                                : (_selectedCategoryIndex == 5
                                                    ? t.chatChecklist
                                                    : t.chatPoll))))),
                            style: AppTypography.title3Emphasized.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                          if (_selectedCategoryIndex == 0) ...[
                            const SizedBox(width: AppSpacing.xs),
                            AppIcon(
                              AppIcons.chevronDown,
                              size: AppIconSize.xs,
                              color: ext.textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),

                  if (_selectedCategoryIndex <= 1)
                    SleraIconButton.ghost(
                      appIcon: AppIcons.more,
                      tooltip: t.moreOptionsTooltip,
                      onPressed: () {
                        AppBottomSheet.showActionMenu(
                          context: context,
                          items: [
                            SleraActionSheetItem(
                              title: t.chooseAppToOpen,
                              appIcon: AppIcons.folder,
                              onTap: _pickWithSystemAppChooser,
                            ),
                            SleraActionSheetItem(
                              title: _sendInHighQuality
                                  ? t.highQualityActive
                                  : t.sendInHighQuality,
                              appIcon: _sendInHighQuality
                                  ? AppIcons.verifiedSeal
                                  : AppIcons.aiSparkles,
                              selected: _sendInHighQuality,
                              iconColor: _sendInHighQuality
                                  ? ext.primaryText
                                  : null,
                              onTap: () {
                                setState(
                                  () =>
                                      _sendInHighQuality = !_sendInHighQuality,
                                );
                                SleraToast.info(
                                  context,
                                  _sendInHighQuality
                                      ? t.highQualitySendingEnabled
                                      : t.standardCompressionEnabled,
                                );
                              },
                            ),
                          ],
                        );
                      },
                    )
                  else
                    const SizedBox(width: 40),
                ],
              ),
            ),

            // In-App Device Media Area: GridView for Gallery, ListView for Files, or other in-sheet tools
            Expanded(
              child: _isLoading
                  ? const Center(child: AppleLoadingIndicator.large())
                  : ((_selectedCategoryIndex <= 1 && (!_hasPermission || kIsWeb))
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AppIcon(
                                  AppIcons.gallery,
                                  selected: true,
                                  size: 52,
                                  color: ext.primaryText.withValues(alpha: 0.8),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  kIsWeb
                                      ? 'Select media from your device'
                                      : 'Browse media or use system picker',
                                  style: AppTypography.title3Emphasized.copyWith(
                                    color: ext.textPrimary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  kIsWeb
                                      ? 'Choose photos or videos to send to chat'
                                      : 'Permission needed for gallery grid, or use file chooser',
                                  style: AppTypography.footnote.copyWith(
                                    color: ext.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                SleraButton.filled(
                                  onPressed: _pickWithSystemAppChooser,
                                  icon: const AppIcon(
                                    AppIcons.folderAdd,
                                    selected: true,
                                    size: AppIconSize.inline,
                                    color: AppColors.textOnPrimary,
                                  ),
                                  label: t.choosePhotosVideos,
                                ),
                                if (!kIsWeb) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SleraButton.ghost(
                                        size: SleraButtonSize.small,
                                        onPressed: _loadDeviceMedia,
                                        label: t.grantPermission,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      SleraButton.ghost(
                                        size: SleraButtonSize.small,
                                        onPressed: PhotoManager.openSetting,
                                        label: t.openAppSettings,
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : Stack(
                          children: [
                            if (_selectedCategoryIndex == 1)
                              // FILE TAB: Vertical List View of latest files + Browse External Apps Tile
                              ListView.separated(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.only(bottom: 80),
                                itemCount: _assets.length + 1,
                                separatorBuilder: (_, _) => Divider(
                                  height: 1,
                                  indent: 64,
                                  color: ext.dividerColor,
                                ),
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return SleraListTile(
                                      leading: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: ext.tonalBg,
                                          borderRadius: AppRadius.smRadius,
                                        ),
                                        child: AppIcon(
                                          AppIcons.folderAdd,
                                          selected: true,
                                          color: ext.primaryText,
                                          size: AppIconSize.nav,
                                        ),
                                      ),
                                      title: t.chooseAppToOpen,
                                      subtitle: t.browseOtherAppsDesc,
                                      showChevron: true,
                                      onTap: _pickWithSystemAppChooser,
                                    );
                                  }

                                  final asset = _assets[index - 1];
                                  final isSelected = _selectedAssets.contains(asset);
                                  final selectIndex = _selectedAssets.indexOf(asset);
                                  final icon = _getFileIcon(asset);
                                  final dur = _formatDuration(asset.duration);
                                  final dateStr = _formatDate(asset.createDateTime);

                                  return SleraListTile(
                                    leading: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: ext.surfaceAltColor,
                                        borderRadius: AppRadius.mdRadius,
                                      ),
                                      child: AppIcon(
                                        icon,
                                        selected: asset.type != AssetType.image,
                                        color: ext.primaryText,
                                        size: AppIconSize.control,
                                      ),
                                    ),
                                    title: asset.title ?? 'Document $index',
                                    subtitle: dur.isNotEmpty
                                        ? '$dur • $dateStr'
                                        : dateStr,
                                    trailing: AnimatedContainer(
                                      duration: AppAnimations.fast,
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.transparent,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : ext.borderHairline,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Center(
                                              child: Text(
                                                '${selectIndex + 1}',
                                                style: AppTypography
                                                    .caption2Emphasized
                                                    .copyWith(
                                                      color: AppColors
                                                          .textOnPrimary,
                                                    )
                                                    .tabularFigures(),
                                              ),
                                            )
                                          : null,
                                    ),
                                    onTap: () => _toggleAssetSelection(asset),
                                  );
                                },
                              )
                            else if (_selectedCategoryIndex == 2)
                              // LOCATION TAB: Embedded into the same sheet
                              ChatLocationPickerSheet(
                                embedded: true,
                                onLocationSelected: (loc) {
                                  if (widget.roomId != null) {
                                    ref.read(chatControllerProvider).shareLocation(
                                          roomId: widget.roomId!,
                                          latitude: loc.latitude,
                                          longitude: loc.longitude,
                                          name: loc.name,
                                          address: loc.address,
                                        );
                                    Navigator.of(context).pop();
                                  } else {
                                    Navigator.of(context).pop(
                                      ChatMediaPickerResult(
                                        action: ChatAttachmentAction.location,
                                        locationResult: loc,
                                      ),
                                    );
                                  }
                                },
                              )
                            else if (_selectedCategoryIndex == 3)
                              // RECIPES TAB: Embedded into the same sheet
                              _buildRecipePickerView(t)
                            else if (_selectedCategoryIndex == 4)
                              // SHOPPING TAB: Embedded into the same sheet
                              _buildShoppingListView(t)
                            else if (_selectedCategoryIndex == 5)
                              // CHECKLIST TAB: Embedded into the same sheet
                              (widget.roomId != null
                                  ? CreateChecklistSheet(roomId: widget.roomId!, embedded: true)
                                  : Center(child: Text(t.chatChecklist)))
                            else if (_selectedCategoryIndex == 6)
                              // POLL TAB: Embedded into the same sheet
                              (widget.roomId != null
                                  ? SingleChildScrollView(
                                      padding: const EdgeInsets.all(AppSpacing.md),
                                      child: CreatePollSheet(roomId: widget.roomId!),
                                    )
                                  : Center(child: Text(t.chatPoll)))
                            else
                              // GALLERY TAB (Medias): GridView of latest media
                              GridView.builder(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(2, 2, 2, 80),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 3,
                                  mainAxisSpacing: 3,
                                ),
                                itemCount: _assets.length + 1,
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return GestureDetector(
                                      onTap: _pickFromCamera,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: ext.surfaceAltColor,
                                          borderRadius: AppRadius.xsRadius,
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            AppIcon(
                                              AppIcons.camera,
                                              selected: true,
                                              size: 36,
                                              color: ext.primaryText,
                                            ),
                                            const SizedBox(height: AppSpacing.xs),
                                            Text(
                                              t.chatCamera,
                                              style: AppTypography.caption1Emphasized
                                                  .copyWith(color: ext.textPrimary),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }

                                  final asset = _assets[index - 1];
                                  final isSelected = _selectedAssets.contains(asset);
                                  final selectIndex = _selectedAssets.indexOf(asset);
                                  final isVideo = asset.type == AssetType.video;

                                  return GestureDetector(
                                    onTap: () => _handleMediaTap(asset),
                                    onLongPress: () => _handleMediaLongPress(asset),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        // Flicker-free Cached Thumbnail Image
                                        _AssetThumbnailView(
                                          asset: asset,
                                          cache: _thumbnailCache,
                                        ),

                                        // Video Duration Badge
                                        if (isVideo)
                                          Positioned(
                                            right: 6,
                                            bottom: 6,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: AppSpacing.xs,
                                                vertical: 2,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: AppColors.overlayMid,
                                                borderRadius: AppRadius.xsRadius,
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const AppIcon(
                                                    AppIcons.play,
                                                    selected: true,
                                                    size: 9,
                                                    color: AppColors.textOnDark,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    _formatDuration(asset.duration),
                                                    style: AppTypography
                                                        .caption2Emphasized
                                                        .copyWith(
                                                          color: AppColors.textOnDark,
                                                        )
                                                        .tabularFigures(),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),

                                        // Top-Right Selection Circle Badge
                                        Positioned(
                                          top: 6,
                                          right: 6,
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () => _toggleAssetSelection(asset),
                                            child: AnimatedContainer(
                                              duration: AppAnimations.micro,
                                              width: 24,
                                              height: 24,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: isSelected
                                                    ? AppColors.primary
                                                    : AppColors.overlayMid,
                                                border: Border.all(
                                                  color: AppColors.textOnDark,
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: isSelected
                                                  ? Center(
                                                      child: Text(
                                                        '${selectIndex + 1}',
                                                        style: AppTypography
                                                            .caption2Emphasized
                                                            .copyWith(
                                                              color: AppColors
                                                                  .textOnPrimary,
                                                            )
                                                            .tabularFigures(),
                                                      ),
                                                    )
                                                  : null,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),

                            // Floating "Attach (N)" button when items selected
                            if (_selectedAssets.isNotEmpty)
                              Positioned(
                                bottom: AppSpacing.md,
                                right: AppSpacing.lg,
                                left: AppSpacing.lg,
                                child: SleraButton.filled(
                                  size: SleraButtonSize.large,
                                  width: double.infinity,
                                  onPressed: _submitSelectedMedia,
                                  icon: const AppIcon(
                                    AppIcons.send,
                                    selected: true,
                                    size: AppIconSize.inline,
                                    color: AppColors.textOnPrimary,
                                  ),
                                  label: t.attachSelectedItems(_selectedAssets.length),
                                ),
                              ),
                          ],
                        )),
            ),

            // Bottom Category Navigation Tabs (pill-styled matching Slera DS)
            Container(
              decoration: BoxDecoration(
                color: ext.cardColor,
                border: Border(
                  top: BorderSide(color: ext.borderHairline),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                        _BottomActionTab(
                          icon: AppIcons.gallery,
                          label: t.chatMediaTab,
                          isActive: _selectedCategoryIndex == 0,
                          onTap: () => _onCategoryTapped(0),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _BottomActionTab(
                          icon: AppIcons.docText,
                          label: t.chatFilesTab,
                          isActive: _selectedCategoryIndex == 1,
                          onTap: () => _onCategoryTapped(1),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _BottomActionTab(
                          icon: AppIcons.location,
                          label: t.chatLocation,
                          isActive: _selectedCategoryIndex == 2,
                          onTap: () => _onCategoryTapped(2),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _BottomActionTab(
                          icon: AppIcons.recipes,
                          label: t.recipes,
                          isActive: _selectedCategoryIndex == 3,
                          onTap: () => _onCategoryTapped(3),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _BottomActionTab(
                          icon: AppIcons.shopping,
                          label: t.shopping,
                          isActive: _selectedCategoryIndex == 4,
                          onTap: () => _onCategoryTapped(4),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _BottomActionTab(
                          icon: AppIcons.checkSquare,
                          label: t.chatChecklist,
                          isActive: _selectedCategoryIndex == 5,
                          onTap: () => _onCategoryTapped(5),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _BottomActionTab(
                          icon: AppIcons.chartBar,
                          label: t.chatPoll,
                          isActive: _selectedCategoryIndex == 6,
                          onTap: () => _onCategoryTapped(6),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
  }
}

class _AssetThumbnailView extends StatelessWidget {
  const _AssetThumbnailView({
    required this.asset,
    required this.cache,
  });

  final AssetEntity asset;
  final Map<String, Uint8List> cache;

  @override
  Widget build(BuildContext context) {
    final cachedData = cache[asset.id];
    if (cachedData != null) {
      return Image.memory(
        cachedData,
        fit: BoxFit.cover,
        cacheWidth: 250,
      );
    }

    final placeholderColor = AppThemeExtension.of(context).surfaceAltColor;
    return FutureBuilder<Uint8List?>(
      future: asset.thumbnailDataWithSize(const ThumbnailSize(250, 250)),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.data != null) {
          if (cache.length >= 150 && !cache.containsKey(asset.id)) {
            cache.remove(cache.keys.first);
          }
          cache[asset.id] = snapshot.data!;
          return Image.memory(
            snapshot.data!,
            fit: BoxFit.cover,
            cacheWidth: 250,
          );
        }
        return Container(
          color: placeholderColor,
        );
      },
    );
  }
}

class _BottomActionTab extends StatelessWidget {
  const _BottomActionTab({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final AppIconPair icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final activeColor = ext.primaryText;
    final inactiveColor = ext.textSecondary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppAnimations.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: isActive ? ext.tonalBg : AppColors.transparent,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(
            color: isActive ? ext.tonalBorder : AppColors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              icon,
              selected: isActive,
              size: AppIconSize.inline,
              color: isActive ? activeColor : inactiveColor,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: (isActive
                      ? AppTypography.caption1Emphasized
                      : AppTypography.caption1)
                  .copyWith(color: isActive ? activeColor : inactiveColor),
            ),
          ],
        ),
      ),
    );
  }
}
