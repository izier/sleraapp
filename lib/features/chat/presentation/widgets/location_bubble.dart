import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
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
    final y =
        ((1.0 - math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
                2.0 *
                (1 << zoom))
            .floor();
    return math.Point(x, y);
  }

  Future<void> _openMap() async {
    final lat = message.locationLatitude;
    final lng = message.locationLongitude;
    if (lat == null || lng == null) return;

    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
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
    final tile = (lat != null && lng != null)
        ? _latLngToTile(lat, lng, 15)
        : null;
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Interactive Map Graphic / Tile Header
          GestureDetector(
            onTap: _openMap,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.card),
              ),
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
                            color: isDark
                                ? AppColors.surfaceDark
                                : AppColors.surfaceAlt,
                            child: const Center(
                              child: AppIcon.svg(
                                SleraIcons.mapFill,
                                size: AppIconSize.hero,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        color: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surfaceAlt,
                      ),

                    // Map Pin
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.card,
                      ),
                      child: const AppIcon.svg(
                        SleraIcons.locationFill,
                        color: AppColors.textOnPrimary,
                        size: AppIconSize.nav,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.locationName ?? t.chatLocation,
                  style: AppTypography.headline.copyWith(color: textPrimary),
                ),
                if (message.locationAddress != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message.locationAddress!,
                    style: AppTypography.caption1.copyWith(
                      color: textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                // Open in Maps Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: AppIcon.svg(
                      SleraIcons.map,
                      size: AppIconSize.control,
                      color: textPrimary,
                    ),
                    label: Text(
                      t.openInMapsAction,
                      style: AppTypography.footnote.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(
                        color: isDark
                            ? AppColors.dividerDark
                            : AppColors.dividerLight,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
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
