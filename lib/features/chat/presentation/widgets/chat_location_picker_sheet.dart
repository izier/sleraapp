import 'dart:async';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';

class ChatLocationResult {
  const ChatLocationResult({
    required this.latitude,
    required this.longitude,
    required this.name,
    this.address,
  });

  final double latitude;
  final double longitude;
  final String name;
  final String? address;
}

class _PlaceSearchResult {
  const _PlaceSearchResult({
    required this.name,
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final String displayName;
  final double latitude;
  final double longitude;
}

class ChatLocationPickerSheet extends StatefulWidget {
  const ChatLocationPickerSheet({
    super.key,
    this.embedded = false,
    this.onLocationSelected,
  });

  final bool embedded;
  final ValueChanged<ChatLocationResult>? onLocationSelected;

  static Future<ChatLocationResult?> show(BuildContext context) {
    return AppBottomSheet.show<ChatLocationResult>(
      context: context,
      scrollable: false,
      maxHeightFactor: 0.9,
      showDragHandle: false,
      contentPadding: EdgeInsets.zero,
      child: const ChatLocationPickerSheet(),
    );
  }

  @override
  State<ChatLocationPickerSheet> createState() => _ChatLocationPickerSheetState();
}

class _ChatLocationPickerSheetState extends State<ChatLocationPickerSheet> {
  final Dio _dio = Dio(
    BaseOptions(
      headers: {'User-Agent': 'SleraApp/1.0 (flutter; contact@slera.app)'},
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  double _latitude = -6.2088; // Default fallback (e.g. Jakarta center)
  double _longitude = 106.8456;
  int _zoom = 15;

  bool _isLocatingGps = false;
  bool _isSearching = false;
  bool _isReverseGeocoding = false;
  String? _infoBanner;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<_PlaceSearchResult> _searchResults = [];
  Timer? _searchDebounceTimer;
  Timer? _reverseGeocodeDebounceTimer;

  @override
  void initState() {
    super.initState();
    _nameController.text = 'Picked Location';
    _addressController.text = '${_latitude.toStringAsFixed(5)}, ${_longitude.toStringAsFixed(5)}';

    // Attempt GPS detection in the background, but do not block UI if off
    _tryAcquireGpsLocation(silent: true);
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _reverseGeocodeDebounceTimer?.cancel();
    _searchController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _searchFocusNode.dispose();
    _dio.close(force: true);
    super.dispose();
  }

  Future<void> _tryAcquireGpsLocation({bool silent = false}) async {
    if (!mounted) return;
    setState(() {
      _isLocatingGps = true;
      _infoBanner = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _isLocatingGps = false;
            if (!silent) {
              _infoBanner = AppLocalizations.of(context)?.chatLocationNoGpsHint ??
                  'Location services disabled. You can still drag the map or search.';
            }
          });
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _isLocatingGps = false;
              if (!silent) {
                _infoBanner = AppLocalizations.of(context)?.chatLocationNoGpsHint ??
                    'Location permission denied. You can still drag the map or search.';
              }
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _isLocatingGps = false;
            if (!silent) {
              _infoBanner = AppLocalizations.of(context)?.chatLocationNoGpsHint ??
                  'Location permission permanently denied. You can still drag the map or search.';
            }
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 4),
        ),
      );

      if (mounted) {
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
          _zoom = 16;
          _isLocatingGps = false;
          _infoBanner = null;
        });
        _scheduleReverseGeocoding();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLocatingGps = false;
          if (!silent) {
            _infoBanner = AppLocalizations.of(context)?.chatLocationNoGpsHint ??
                'GPS signal unavailable. You can still drag the map or search.';
          }
        });
      }
    }
  }

  void _onSearchQueryChanged(String query) {
    _searchDebounceTimer?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    _searchDebounceTimer = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _isSearching = true);
      try {
        final response = await _dio.get(
          'https://nominatim.openstreetmap.org/search',
          queryParameters: {
            'format': 'json',
            'q': trimmed,
            'limit': 6,
            'addressdetails': 1,
          },
        );

        if (!mounted) return;
        final list = response.data as List<dynamic>? ?? [];
        final parsed = list.map((item) {
          final lat = double.tryParse(item['lat']?.toString() ?? '') ?? 0.0;
          final lon = double.tryParse(item['lon']?.toString() ?? '') ?? 0.0;
          final displayName = item['display_name']?.toString() ?? '';
          final name = item['name']?.toString().isNotEmpty == true
              ? item['name'].toString()
              : displayName.split(',').first.trim();

          return _PlaceSearchResult(
            name: name,
            displayName: displayName,
            latitude: lat,
            longitude: lon,
          );
        }).toList();

        setState(() {
          _searchResults = parsed;
          _isSearching = false;
        });
      } catch (_) {
        if (mounted) {
          setState(() => _isSearching = false);
        }
      }
    });
  }

  void _selectSearchResult(_PlaceSearchResult result) {
    _searchDebounceTimer?.cancel();
    _searchFocusNode.unfocus();
    setState(() {
      _latitude = result.latitude;
      _longitude = result.longitude;
      _zoom = 16;
      _nameController.text = result.name;
      _addressController.text = result.displayName;
      _searchResults = [];
      _searchController.text = result.name;
    });
  }

  void _scheduleReverseGeocoding() {
    _reverseGeocodeDebounceTimer?.cancel();
    _reverseGeocodeDebounceTimer = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      setState(() => _isReverseGeocoding = true);
      try {
        final response = await _dio.get(
          'https://nominatim.openstreetmap.org/reverse',
          queryParameters: {
            'format': 'json',
            'lat': _latitude,
            'lon': _longitude,
            'zoom': 18,
            'addressdetails': 1,
          },
        );

        if (!mounted) return;
        final data = response.data;
        if (data is Map<String, dynamic>) {
          final displayName = data['display_name']?.toString() ?? '';
          final addressMap = data['address'] as Map<String, dynamic>? ?? {};
          final name = data['name']?.toString().isNotEmpty == true
              ? data['name'].toString()
              : (addressMap['road'] ??
                  addressMap['suburb'] ??
                  addressMap['city'] ??
                  displayName.split(',').first.trim());

          setState(() {
            _nameController.text = name.toString();
            _addressController.text = displayName.isNotEmpty
                ? displayName
                : '${_latitude.toStringAsFixed(5)}, ${_longitude.toStringAsFixed(5)}';
            _isReverseGeocoding = false;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _addressController.text =
                '${_latitude.toStringAsFixed(5)}, ${_longitude.toStringAsFixed(5)}';
            _isReverseGeocoding = false;
          });
        }
      }
    });
  }

  void _zoomIn() {
    if (_zoom < 18) {
      setState(() => _zoom += 1);
    }
  }

  void _zoomOut() {
    if (_zoom > 3) {
      setState(() => _zoom -= 1);
    }
  }

  void _handleMapPan(DragUpdateDetails details) {
    // 256 pixels per tile at current zoom
    final totalPixels = 256.0 * math.pow(2, _zoom);
    final lonDegreesPerPixel = 360.0 / totalPixels;

    // Approximate latitude conversion based on current latitude cos factor
    final latRad = _latitude * math.pi / 180.0;
    final latDegreesPerPixel = (360.0 * math.cos(latRad)) / totalPixels;

    final newLon = (_longitude - (details.delta.dx * lonDegreesPerPixel))
        .clamp(-180.0, 180.0);
    final newLat = (_latitude + (details.delta.dy * latDegreesPerPixel))
        .clamp(-85.0511, 85.0511);

    setState(() {
      _latitude = newLat;
      _longitude = newLon;
    });
  }

  math.Point<int> _latLngToTile(double lat, double lon, int zoom) {
    final x = ((lon + 180.0) / 360.0 * (1 << zoom)).floor();
    final latRad = lat * math.pi / 180.0;
    final y = ((1.0 - math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
            2.0 *
            (1 << zoom))
        .floor();
    return math.Point(x, y);
  }

  void _sendLocation() {
    final name = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Shared Location';
    final address = _addressController.text.trim().isNotEmpty
        ? _addressController.text.trim()
        : '${_latitude.toStringAsFixed(5)}, ${_longitude.toStringAsFixed(5)}';

    final result = ChatLocationResult(
      latitude: _latitude,
      longitude: _longitude,
      name: name,
      address: address,
    );

    if (widget.onLocationSelected != null) {
      widget.onLocationSelected!(result);
    } else {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;
    final centerTile = _latLngToTile(_latitude, _longitude, _zoom);

    final content = Column(
      children: [
        // Header Bar (only if not embedded)
        if (!widget.embedded)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                SleraIconButton.ghost(
                  appIcon: AppIcons.close,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                Text(
                  t.chatShareLocation,
                  style: AppTypography.title3Emphasized.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 40),
              ],
            ),
          ),

          // Search Bar for Finding Any Global Location
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: _onSearchQueryChanged,
              decoration: InputDecoration(
                hintText: t.chatSearchLocationHint,
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(AppSpacing.sm),
                  child: AppIcon(AppIcons.search, size: 18),
                ),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: AppleLoadingIndicator(size: 14),
                      )
                    : (_searchController.text.isNotEmpty
                        ? SleraIconButton.ghost(
                            size: SleraIconButtonSize.small,
                            appIcon: AppIcons.close,
                            selected: true,
                            onPressed: () {
                              _searchController.clear();
                              _onSearchQueryChanged('');
                            },
                          )
                        : null),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Map Area + Floating Search Suggestions Overlay
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Interactive Drag & Pan Map
                Positioned.fill(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: GestureDetector(
                        onPanUpdate: _handleMapPan,
                        onPanEnd: (_) => _scheduleReverseGeocoding(),
                        child: Stack(
                          fit: StackFit.expand,
                          alignment: Alignment.center,
                          children: [
                            // 3x3 Tile Grid from OpenStreetMap
                            Positioned.fill(
                              child: GridView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  childAspectRatio: 1.0,
                                ),
                                itemCount: 9,
                                itemBuilder: (context, index) {
                                  final row = (index ~/ 3) - 1;
                                  final col = (index % 3) - 1;
                                  final tileX = centerTile.x + col;
                                  final tileY = centerTile.y + row;
                                  final url =
                                      'https://tile.openstreetmap.org/$_zoom/$tileX/$tileY.png';

                                  return Image.network(
                                    url,
                                    fit: BoxFit.cover,
                                    headers: kIsWeb
                                        ? null
                                        : const {
                                            'User-Agent':
                                                'SleraApp/1.0 (flutter; contact@slera.app)',
                                          },
                                    errorBuilder: (_, _, _) => Container(
                                      color: isDark
                                          ? AppColors.surfaceAltDark
                                          : AppColors.surfaceAlt,
                                      child: Center(
                                        child: AppIcon(
                                          AppIcons.location,
                                          size: 18,
                                          color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                            // Center Map Pin Marker
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.4),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: const AppIcon(
                                  AppIcons.location,
                                  selected: true,
                                  color: AppColors.textOnPrimary,
                                  size: 22,
                                ),
                              ),
                              Container(
                                width: 3,
                                height: 8,
                                color: AppColors.primary,
                              ),
                                Container(
                                  width: 8,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.overlayDark : AppColors.overlayMid,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Zoom and Location Controls (Bottom-Right)
                          Positioned(
                            right: AppSpacing.md,
                            bottom: AppSpacing.md,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Material(
                                  color: theme.colorScheme.surface.withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(AppRadius.xxl),
                                  elevation: 3,
                                  child: SleraIconButton.ghost(
                                    appIcon: _isLocatingGps
                                        ? AppIcons.viewfinder
                                        : AppIcons.location,
                                    selected: true,
                                    iconColor: AppColors.primary,
                                    tooltip: t.chatCurrentLocation,
                                    onPressed: _isLocatingGps
                                        ? null
                                        : () => _tryAcquireGpsLocation(silent: false),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Material(
                                  color: theme.colorScheme.surface.withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                  elevation: 3,
                                  child: Column(
                                    children: [
                                      SleraIconButton.ghost(
                                        size: SleraIconButtonSize.small,
                                        appIcon: AppIcons.add,
                                        tooltip: t.chatZoomIn,
                                        onPressed: _zoomIn,
                                      ),
                                      const Divider(height: 1, indent: 4, endIndent: 4),
                                      SleraIconButton.ghost(
                                        size: SleraIconButtonSize.small,
                                        appIcon: AppIcons.remove,
                                        tooltip: t.chatZoomOut,
                                        onPressed: _zoomOut,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Reverse geocoding loading badge (Top-Left)
                          if (_isReverseGeocoding)
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.overlayMid,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const AppleLoadingIndicator(size: 12),
                                    const SizedBox(width: 6),
                                    Text(
                                      t.locating,
                                      style: const TextStyle(color: AppColors.textOnDark, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                ),

                // Search Results Dropdown List
                if (_searchResults.isNotEmpty)
                  Positioned(
                    top: 0,
                    left: AppSpacing.md,
                    right: AppSpacing.md,
                    bottom: 0,
                    child: Material(
                      elevation: 8,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      color: theme.colorScheme.surface,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, index) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _searchResults[index];
                          return ListTile(
                            dense: true,
                            leading: const AppIcon(
                              AppIcons.location,
                              color: AppColors.primary,
                              size: AppIconSize.control,
                            ),
                            title: Text(
                              item.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              item.displayName,
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => _selectSearchResult(item),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Informational Banner if GPS is off (non-blocking)
          if (_infoBanner != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.warningSurfaceDark : AppColors.warningSurface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const AppIcon(AppIcons.info, size: 14, color: AppColors.warning),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        _infoBanner!,
                        style: AppTypography.caption2.copyWith(
                          color: isDark ? AppColors.secondaryLight : AppColors.secondaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Form Inputs & Share Action
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: t.chatLocationPinName,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: AppIcon(AppIcons.bookmark, size: 18),
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: AppRadius.inputRadius,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: t.chatLocationAddress,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: AppIcon(AppIcons.location, size: 18),
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: AppRadius.inputRadius,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SleraButton.filled(
                  size: SleraButtonSize.large,
                  width: double.infinity,
                  icon: const AppIcon(
                    AppIcons.location,
                    selected: true,
                    size: 18,
                    color: AppColors.textOnPrimary,
                  ),
                  label: t.chatShareLocation,
                  onPressed: _sendLocation,
                ),
              ],
            ),
          ),
        ],
      );

    if (widget.embedded) {
      return content;
    }

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.88,
      child: content,
    );
  }
}
