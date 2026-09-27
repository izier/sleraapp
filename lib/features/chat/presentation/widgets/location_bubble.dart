import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/chat_message.dart';

class LocationBubble extends StatelessWidget {
  const LocationBubble({
    super.key,
    required this.message,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final bool isCurrentUser;

  math.Point<int> _latLngToTile(double lat, double lon, int zoom) {
    final x = ((lon + 180.0) / 360.0 * (1 << zoom)).floor();
    final latRad = lat * math.pi / 180.0;
    final y = ((1.0 - math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
            2.0 *
            (1 << zoom))
        .floor();
    return math.Point(x, y);
  }

  Future<void> _openMap() async {
    final lat = message.locationLatitude;
    final lng = message.locationLongitude;
    if (lat == null || lng == null) return;

    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lat = message.locationLatitude;
    final lng = message.locationLongitude;
    final tile = (lat != null && lng != null) ? _latLngToTile(lat, lng, 15) : null;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Interactive Map Graphic / Tile Header
          GestureDetector(
            onTap: _openMap,
            child: ClipRRect(
              borderRadius: AppRadius.sheetRadius,
              child: SizedBox(
                height: 120,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (tile != null)
                      Positioned.fill(
                        child: Image.network(
                          'https://tile.openstreetmap.org/15/${tile.x}/${tile.y}.png',
                          fit: BoxFit.cover,
                          headers: const {
                            'User-Agent': 'SleraApp/1.0 (flutter)',
                          },
                          errorBuilder: (_, _, _) => Container(
                            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                            child: Center(
                              child: Icon(
                                CupertinoIcons.map_fill,
                                size: 36,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                      ),

                    // Map Pin with glow
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor.withValues(alpha: 0.3),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: const Icon(
                        CupertinoIcons.location_solid,
                        color: AppColors.textOnPrimary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.locationName ?? 'Shared Location',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (message.locationAddress != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    message.locationAddress!,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // Open in Maps Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(CupertinoIcons.map, size: 16),
                    label: Text(t.openInMapsAction),
                    style: OutlinedButton.styleFrom(
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    onPressed: _openMap,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
