import 'dart:math' as math;

class VenueLocation {
  const VenueLocation({
    required this.venueId,
    required this.venueName,
    required this.venueType,
    required this.latitude,
    required this.longitude,
    this.district,
    this.primaryTag,
    this.isBrand = false,
  });

  factory VenueLocation.fromMap(Map<String, dynamic> map) {
    final coords = map['coordinates'] as Map<String, dynamic>? ?? {};
    return VenueLocation(
      venueId: map['venueId']?.toString() ?? '',
      venueName: map['venueName']?.toString() ?? '',
      venueType: map['venueType']?.toString() ?? 'traditional_market',
      latitude: (coords['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (coords['longitude'] as num?)?.toDouble() ?? 0.0,
      district: map['district']?.toString(),
      primaryTag: map['primaryTag']?.toString(),
      isBrand: map['isBrand'] == true,
    );
  }

  final String venueId;
  final String venueName;
  final String venueType;
  final double latitude;
  final double longitude;
  final String? district;
  final String? primaryTag;
  final bool isBrand;
}

class SpatialVenueMatch {
  const SpatialVenueMatch({
    required this.venue,
    required this.distanceKm,
  });

  final VenueLocation venue;
  final double distanceKm;
}

class SpatialVenueResolver {
  const SpatialVenueResolver._();

  static const double earthRadiusKm = 6371.0;

  /// Calculates the great-circle distance between two points on Earth using the Haversine formula.
  static double calculateDistanceKm({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return double.parse((earthRadiusKm * c).toStringAsFixed(2));
  }

  /// Finds the nearest venue to the user coordinates, optionally filtered by preferred store type.
  static SpatialVenueMatch? findNearestVenue({
    required double userLat,
    required double userLon,
    required Iterable<VenueLocation> venues,
    double maxRadiusKm = 15.0,
    String? preferredStoreType,
  }) {
    SpatialVenueMatch? bestMatch;

    for (final venue in venues) {
      // Only match physical venues with real coordinates (skip brand-level retail entries)
      if (venue.isBrand || (venue.latitude == 0.0 && venue.longitude == 0.0)) {
        continue;
      }

      if (preferredStoreType != null &&
          preferredStoreType.isNotEmpty &&
          preferredStoreType != 'unknown' &&
          venue.venueType != preferredStoreType) {
        continue;
      }

      final dist = calculateDistanceKm(
        lat1: userLat,
        lon1: userLon,
        lat2: venue.latitude,
        lon2: venue.longitude,
      );

      if (dist <= maxRadiusKm) {
        if (bestMatch == null || dist < bestMatch.distanceKm) {
          bestMatch = SpatialVenueMatch(venue: venue, distanceKm: dist);
        }
      }
    }

    // Fallback: If no venue matched the preferred store type within radius, try any venue
    if (bestMatch == null && preferredStoreType != null) {
      return findNearestVenue(
        userLat: userLat,
        userLon: userLon,
        venues: venues,
        maxRadiusKm: maxRadiusKm,
        preferredStoreType: null,
      );
    }

    return bestMatch;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
}
