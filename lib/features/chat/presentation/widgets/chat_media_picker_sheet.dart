import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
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

            return FutureBuilder<int>(
              future: album.assetCountAsync,
              builder: (context, snapshot) {
                final count = snapshot.data ?? 0;
                return ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: const Icon(CupertinoIcons.folder_fill, color: AppColors.primary),
                  ),
                  title: Text(album.name, style: AppTypography.labelMedium),
                  subtitle: Text('$count items'),
                  trailing: isSelected
                      ? const Icon(CupertinoIcons.checkmark, color: AppColors.primary)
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

  Widget _buildRecipePickerView(AppLocalizations t, ThemeData theme) {
    return Consumer(
      builder: (context, ref, _) {
        final user = ref.watch(authStateProvider).value;
        if (user == null) return const Center(child: CupertinoActivityIndicator());
        final recipesAsync = ref.watch(userRecipesProvider(user.id));
        return recipesAsync.when(
          data: (recipes) {
            if (recipes.isEmpty) {
              return Center(child: Text(t.noRecipesFound));
            }
            return ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: recipes.length,
              itemBuilder: (context, index) {
                final recipe = recipes[index];
                return ListTile(
                  leading: RecipeImage(
                    url: recipe.mainImageUrl,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    width: 44,
                    height: 44,
                  ),
                  title: Text(recipe.title, style: AppTypography.labelMedium),
                  subtitle: Text(
                    '${recipe.servings} servings • ${recipe.ingredients.length} ingredients',
                    style: AppTypography.caption1,
                  ),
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
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        );
      },
    );
  }

  Widget _buildShoppingListView(AppLocalizations t, ThemeData theme) {
    return Consumer(
      builder: (context, ref, _) {
        final itemsAsync = ref.watch(shoppingListProvider);
        return itemsAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return Center(child: Text(t.chatEmptyShoppingList));
            }
            return Column(
              children: [
                if (items.length > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(CupertinoIcons.cart_badge_plus, size: 16),
                        label: Text(t.chatShoppingShareAll(items.length)),
                        onPressed: () {
                          if (widget.roomId != null) {
                            final allFormatted = items.map((i) {
                              final qty = i.quantityUnit.isNotEmpty
                                  ? '${i.quantity} ${i.quantityUnit}'
                                  : i.quantity;
                              return '$qty - ${i.name}';
                            }).toList();
                            ref.read(chatControllerProvider).shareShoppingList(
                                  roomId: widget.roomId!,
                                  title: 'Shopping List',
                                  items: allFormatted,
                                );
                            Navigator.of(context).pop();
                          }
                        },
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final qtyStr = item.quantityUnit.isNotEmpty
                          ? '${item.quantity} ${item.quantityUnit}'
                          : item.quantity;
                      return ListTile(
                        leading: Icon(
                          item.isChecked
                              ? CupertinoIcons.check_mark_circled_solid
                              : CupertinoIcons.circle,
                          color: item.isChecked ? AppColors.success : theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          item.name,
                          style: TextStyle(
                            decoration: item.isChecked ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Text(qtyStr),
                        onTap: () {
                          if (widget.roomId != null) {
                            ref.read(chatControllerProvider).shareShoppingList(
                                  roomId: widget.roomId!,
                                  title: item.name,
                                  items: ['$qtyStr - ${item.name}'],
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
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        );
      },
    );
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

  IconData _getFileIcon(AssetEntity asset) {
    if (asset.type == AssetType.video) return CupertinoIcons.film;
    if (asset.type == AssetType.audio) return CupertinoIcons.music_note_2;
    if (asset.type == AssetType.image) return CupertinoIcons.photo;
    return CupertinoIcons.doc_fill;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Top Header: Close, Album Dropdown ("Gallery ▾"), More Options ("⋮")
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(CupertinoIcons.xmark, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),

                  // Album Dropdown Button / Header Title
                  GestureDetector(
                    onTap: _selectedCategoryIndex == 0 ? _showAlbumPickerSheet : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedCategoryIndex == 0
                                ? (_selectedAlbum != null
                                    ? (_selectedAlbum!.name == 'Recent'
                                        ? 'Medias'
                                        : _selectedAlbum!.name)
                                    : 'Medias')
                                : (_selectedCategoryIndex == 1
                                    ? 'Files'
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
                              fontSize: 16,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          if (_selectedCategoryIndex == 0) ...[
                            const SizedBox(width: 4),
                            Icon(
                              CupertinoIcons.chevron_down,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),

                  // More Menu Popup
                  PopupMenuButton<String>(
                    icon: const Icon(CupertinoIcons.ellipsis_vertical, size: 20),
                    onSelected: (val) {
                      if (val == 'system') {
                        _pickWithSystemAppChooser();
                      } else if (val == 'quality') {
                        setState(() => _sendInHighQuality = !_sendInHighQuality);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _sendInHighQuality
                                  ? 'High quality sending enabled'
                                  : 'Standard compression enabled',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'system',
                        child: Row(
                          children: [
                            const Icon(CupertinoIcons.folder, size: 18),
                            const SizedBox(width: 10),
                            Text(t.chooseAppToOpen),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'quality',
                        child: Row(
                          children: [
                            Icon(
                              _sendInHighQuality
                                  ? CupertinoIcons.checkmark_seal_fill
                                  : CupertinoIcons.sparkles,
                              size: 18,
                              color: _sendInHighQuality ? AppColors.primary : null,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _sendInHighQuality
                                  ? 'High Quality (Active)'
                                  : 'Send in High Quality',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // In-App Device Media Area: GridView for Gallery, ListView for Files, or other in-sheet tools
            Expanded(
              child: _isLoading
                  ? const Center(child: AppleLoadingIndicator(size: 32))
                  : ((_selectedCategoryIndex <= 1 && (!_hasPermission || kIsWeb))
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                CupertinoIcons.photo_fill_on_rectangle_fill,
                                size: 52,
                                color: theme.colorScheme.primary.withValues(alpha: 0.8),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                kIsWeb
                                    ? 'Select media from your device'
                                    : 'Browse media or use system picker',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                kIsWeb
                                    ? 'Choose photos or videos to send to chat'
                                    : 'Permission needed for gallery grid, or use file chooser',
                                style: TextStyle(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _pickWithSystemAppChooser,
                                icon: const Icon(CupertinoIcons.folder_badge_plus, size: 18),
                                label: Text(t.choosePhotosVideos),
                              ),
                              if (!kIsWeb) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    TextButton(
                                      onPressed: _loadDeviceMedia,
                                      child: Text(t.grantPermission),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: PhotoManager.openSetting,
                                      child: Text(t.openAppSettings),
                                    ),
                                  ],
                                ),
                              ],
                            ],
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
                                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2),
                                ),
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return ListTile(
                                      leading: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          CupertinoIcons.folder_badge_plus,
                                          color: AppColors.primary,
                                          size: 24,
                                        ),
                                      ),
                                      title: Text(
                                        t.chooseAppToOpen,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      subtitle: Text(
                                        t.browseOtherAppsDesc,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                                      onTap: _pickWithSystemAppChooser,
                                    );
                                  }

                                  final asset = _assets[index - 1];
                                  final isSelected = _selectedAssets.contains(asset);
                                  final selectIndex = _selectedAssets.indexOf(asset);
                                  final icon = _getFileIcon(asset);
                                  final dur = _formatDuration(asset.duration);
                                  final dateStr = _formatDate(asset.createDateTime);

                                  return ListTile(
                                    leading: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                                        borderRadius: AppRadius.buttonRadius,
                                      ),
                                      child: Icon(
                                        icon,
                                        color: theme.colorScheme.primary,
                                        size: 22,
                                      ),
                                    ),
                                    title: Text(
                                      asset.title ?? 'Document $index',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                    subtitle: Text(
                                      dur.isNotEmpty ? '$dur • $dateStr' : dateStr,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    trailing: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.transparent,
                                        border: Border.all(
                                          color: isSelected ? AppColors.primary : theme.colorScheme.outline,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Center(
                                              child: Text(
                                                '${selectIndex + 1}',
                                                style: const TextStyle(
                                                  color: AppColors.textOnPrimary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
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
                              _buildRecipePickerView(t, theme)
                            else if (_selectedCategoryIndex == 4)
                              // SHOPPING TAB: Embedded into the same sheet
                              _buildShoppingListView(t, theme)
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
                                          color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                                          borderRadius: BorderRadius.circular(AppRadius.xs),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              CupertinoIcons.camera_fill,
                                              size: 36,
                                              color: theme.colorScheme.primary,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              t.chatCamera,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: theme.colorScheme.onSurface,
                                              ),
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
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.overlayMid,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    CupertinoIcons.play_fill,
                                                    size: 9,
                                                    color: AppColors.textOnDark,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    _formatDuration(asset.duration),
                                                    style: const TextStyle(
                                                      color: AppColors.textOnDark,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                    ),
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
                                              duration: const Duration(milliseconds: 180),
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
                                                        style: const TextStyle(
                                                          color: AppColors.textOnPrimary,
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.bold,
                                                        ),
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
                                bottom: 12,
                                right: 16,
                                left: 16,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppRadius.lg),
                                    ),
                                    elevation: 6,
                                  ),
                                  onPressed: _submitSelectedMedia,
                                  icon: const Icon(CupertinoIcons.paperplane_fill, size: 18),
                                  label: Text(
                                    'Attach ${_selectedAssets.length} ${_selectedAssets.length == 1 ? 'item' : 'items'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )),
            ),

            // Bottom Category Navigation Tabs (Medias, Files, Location, Recipe, Shopping, Checklist, Poll)
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Builder(
                builder: (context) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    clipBehavior: Clip.none,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        _BottomActionTab(
                          icon: CupertinoIcons.photo,
                          label: 'Medias',
                          isActive: _selectedCategoryIndex == 0,
                          onTap: () => _onCategoryTapped(0),
                        ),
                        const SizedBox(width: 14),
                        _BottomActionTab(
                          icon: CupertinoIcons.doc_fill,
                          label: 'Files',
                          isActive: _selectedCategoryIndex == 1,
                          onTap: () => _onCategoryTapped(1),
                        ),
                        const SizedBox(width: 14),
                        _BottomActionTab(
                          icon: CupertinoIcons.location_solid,
                          label: t.chatLocation,
                          isActive: _selectedCategoryIndex == 2,
                          onTap: () => _onCategoryTapped(2),
                        ),
                        const SizedBox(width: 14),
                        _BottomActionTab(
                          icon: CupertinoIcons.book_fill,
                          label: t.recipes,
                          isActive: _selectedCategoryIndex == 3,
                          onTap: () => _onCategoryTapped(3),
                        ),
                        const SizedBox(width: 14),
                        _BottomActionTab(
                          icon: CupertinoIcons.cart_fill,
                          label: t.shopping,
                          isActive: _selectedCategoryIndex == 4,
                          onTap: () => _onCategoryTapped(4),
                        ),
                        const SizedBox(width: 14),
                        _BottomActionTab(
                          icon: CupertinoIcons.checkmark_square_fill,
                          label: t.chatChecklist,
                          isActive: _selectedCategoryIndex == 5,
                          onTap: () => _onCategoryTapped(5),
                        ),
                        const SizedBox(width: 14),
                        _BottomActionTab(
                          icon: CupertinoIcons.chart_bar_fill,
                          label: t.chatPoll,
                          isActive: _selectedCategoryIndex == 6,
                          onTap: () => _onCategoryTapped(6),
                        ),
                      ],
                    ),
                  );
                },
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
      );
    }

    return FutureBuilder<Uint8List?>(
      future: asset.thumbnailDataWithSize(const ThumbnailSize(250, 250)),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.data != null) {
          cache[asset.id] = snapshot.data!;
          return Image.memory(
            snapshot.data!,
            fit: BoxFit.cover,
          );
        }
        return Container(
          color: AppColors.shimmerBase,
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

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const activeColor = AppColors.primary;
    final inactiveColor = theme.colorScheme.onSurfaceVariant;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isActive ? activeColor : inactiveColor,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
