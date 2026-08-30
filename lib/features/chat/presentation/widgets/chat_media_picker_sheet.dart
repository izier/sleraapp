import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../domain/entities/pending_chat_media.dart';
import 'chat_location_picker_sheet.dart';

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

class ChatMediaPickerSheet extends StatefulWidget {
  const ChatMediaPickerSheet({super.key});

  static Future<ChatMediaPickerResult?> show(BuildContext context) {
    return showModalBottomSheet<ChatMediaPickerResult>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (_) => const ChatMediaPickerSheet(),
    );
  }

  @override
  State<ChatMediaPickerSheet> createState() => _ChatMediaPickerSheetState();
}

class _ChatMediaPickerSheetState extends State<ChatMediaPickerSheet> {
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

  Future<void> _pickFromCamera() async {
    try {
      final XFile? photo = await _systemPicker.pickImage(
        source: ImageSource.camera,
        imageQuality: _sendInHighQuality ? 100 : 90,
      );
      if (photo != null && mounted) {
        final pending = PendingChatMedia(
          file: File(photo.path),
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
      if (picked.isNotEmpty && mounted) {
        final list = picked
            .map((x) => PendingChatMedia(
                  file: File(x.path),
                  isVideo: x.path.toLowerCase().endsWith('.mp4') ||
                      x.path.toLowerCase().endsWith('.mov'),
                ))
            .toList();
        Navigator.of(context).pop(ChatMediaPickerResult(mediaList: list));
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
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;

        return Container(
          height: MediaQuery.sizeOf(ctx).height * 0.6,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E20) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
          ),
          child: Column(
            children: [
              // Single drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
                child: Text('Select Album', style: AppTypography.title3Emphasized),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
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
                              color: Colors.grey.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(CupertinoIcons.photo_on_rectangle, size: 24),
                          ),
                          title: Text(
                            album.name == 'Recent' ? 'All media' : album.name,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? AppColors.primary : null,
                            ),
                          ),
                          subtitle: Text('$count items'),
                          trailing: isSelected
                              ? const Icon(CupertinoIcons.checkmark, color: AppColors.primary)
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            _selectAlbum(album);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _onCategoryTapped(int index) async {
    setState(() => _selectedCategoryIndex = index);
    if (index == 0) {
      // Gallery (tab 0)
    } else if (index == 1) {
      // File (tab 1 - now shows in-app list of files with app chooser option)
    } else if (index == 2) {
      // Location
      final locResult = await ChatLocationPickerSheet.show(context);
      if (locResult != null && mounted) {
        Navigator.of(context).pop(
          ChatMediaPickerResult(
            action: ChatAttachmentAction.location,
            locationResult: locResult,
          ),
        );
      }
    } else if (index == 3) {
      // Recipe
      Navigator.of(context).pop(
        const ChatMediaPickerResult(action: ChatAttachmentAction.recipe),
      );
    } else if (index == 4) {
      // Shopping List
      Navigator.of(context).pop(
        const ChatMediaPickerResult(action: ChatAttachmentAction.shoppingList),
      );
    } else if (index == 5) {
      // Checklist
      Navigator.of(context).pop(
        const ChatMediaPickerResult(action: ChatAttachmentAction.checklist),
      );
    } else if (index == 6) {
      // Poll
      Navigator.of(context).pop(
        const ChatMediaPickerResult(action: ChatAttachmentAction.poll),
      );
    }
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

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.85,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E20) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Single Top Drag Handle Line
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 8, bottom: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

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
                        color: isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedCategoryIndex == 1
                                ? 'Files & Documents'
                                : (_selectedAlbum != null
                                    ? (_selectedAlbum!.name == 'Recent'
                                        ? 'Gallery'
                                        : _selectedAlbum!.name)
                                    : 'Gallery'),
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
                      const PopupMenuItem(
                        value: 'system',
                        child: Row(
                          children: [
                            Icon(CupertinoIcons.folder, size: 18),
                            SizedBox(width: 10),
                            Text('Choose App to Open...'),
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

            // In-App Device Media Area: GridView for Gallery, ListView for Files
            Expanded(
              child: _isLoading
                  ? const Center(child: AppleLoadingIndicator(size: 32))
                  : (!_hasPermission
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(CupertinoIcons.photo_fill_on_rectangle_fill, size: 48, color: Colors.grey),
                              SizedBox(height: 12),
                              Text('Permission is required to browse media and files'),
                              SizedBox(height: 8),
                              FilledButton(
                                onPressed: PhotoManager.openSetting,
                                child: Text('Open Settings'),
                              ),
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
                                      title: const Text(
                                        'Browse with other apps...',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      subtitle: const Text(
                                        'Choose File Manager, Google Drive, Gallery...',
                                        style: TextStyle(fontSize: 12),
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
                                        color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
                                        borderRadius: BorderRadius.circular(10),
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
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: isSelected ? AppColors.primary : Colors.grey,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Center(
                                              child: Text(
                                                '${selectIndex + 1}',
                                                style: const TextStyle(
                                                  color: Colors.white,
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
                            else
                              // GALLERY TAB: GridView of latest media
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
                                          color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
                                          borderRadius: BorderRadius.circular(2),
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
                                              'Camera',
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
                                    onTap: () => _toggleAssetSelection(asset),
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
                                                color: Colors.black.withValues(alpha: 0.65),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    CupertinoIcons.play_fill,
                                                    size: 9,
                                                    color: Colors.white,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    _formatDuration(asset.duration),
                                                    style: const TextStyle(
                                                      color: Colors.white,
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
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 180),
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isSelected
                                                  ? AppColors.primary
                                                  : Colors.black.withValues(alpha: 0.3),
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: isSelected
                                                ? Center(
                                                    child: Text(
                                                      '${selectIndex + 1}',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  )
                                                : null,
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

            // Bottom Category Navigation Tabs (Screenshot 1: Gallery, File, Location, Recipe, Checklist, Poll)
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF161618) : const Color(0xFFF9F9F9),
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Builder(
                builder: (context) {
                  final t = AppLocalizations.of(context)!;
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
                          label: t.chatPhotosAndVideos,
                          isActive: _selectedCategoryIndex == 0,
                          onTap: () => _onCategoryTapped(0),
                        ),
                        const SizedBox(width: 14),
                        _BottomActionTab(
                          icon: CupertinoIcons.doc_fill,
                          label: t.chatAttach,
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
                          label: t.recipe,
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
          color: Colors.grey.withValues(alpha: 0.2),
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
