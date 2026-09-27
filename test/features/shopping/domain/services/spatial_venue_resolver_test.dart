import 'package:slera/features/shopping/domain/services/spatial_venue_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SpatialVenueResolver', () {
    // Known South Jakarta Venues
    final venues = [
      const VenueLocation(
        venueId: 'pasar_minggu',
        venueName: 'Pasar Minggu',
        venueType: 'traditional_market',
        latitude: -6.2847,
        longitude: 106.8436,
        district: 'pasar_minggu',
        primaryTag: 'BEST_BULK',
      ),
      const VenueLocation(
        venueId: 'pasar_santa',
        venueName: 'Pasar Santa',
        venueType: 'traditional_market',
        latitude: -6.2407,
        longitude: 106.8142,
        district: 'kebayoran_baru',
        primaryTag: 'DAILY_FRESH',
      ),
      const VenueLocation(
        venueId: 'superindo_duren_tiga',
        venueName: 'Super Indo Duren Tiga',
        venueType: 'supermarket',
        latitude: -6.2523,
        longitude: 106.8398,
        district: 'pancoran',
        primaryTag: 'CONSISTENT_QUALITY',
      ),
      const VenueLocation(
        venueId: 'alfamart_tebet_raya',
        venueName: 'Alfamart Tebet Raya',
        venueType: 'minimarket',
        latitude: -6.2269,
        longitude: 106.8524,
        district: 'tebet',
        primaryTag: 'CONVENIENCE',
      ),
    ];

    test('calculates Haversine distance accurately', () {
      // Distance from Tebet Raya to Super Indo Duren Tiga: ~3.1 km
      final dist = SpatialVenueResolver.calculateDistanceKm(
        lat1: -6.2269,
        lon1: 106.8524,
        lat2: -6.2523,
        lon2: 106.8398,
      );

      expect(dist, greaterThan(2.8));
      expect(dist, lessThan(3.4));
    });

    test('finds nearest venue to user coordinates (Tebet resident)', () {
      // User is in Tebet Barat (-6.2300, 106.8500)
      final match = SpatialVenueResolver.findNearestVenue(
        userLat: -6.2300,
        userLon: 106.8500,
        venues: venues,
        maxRadiusKm: 10.0,
      );

      expect(match, isNotNull);
      // Alfamart Tebet Raya should be closest (~400-500m)
      expect(match!.venue.venueId, 'alfamart_tebet_raya');
      expect(match.distanceKm, lessThan(1.0));
    });

    test('finds nearest venue of specific preferred store type', () {
      // User is in Tebet Barat (-6.2300, 106.8500) but wants a supermarket
      final match = SpatialVenueResolver.findNearestVenue(
        userLat: -6.2300,
        userLon: 106.8500,
        venues: venues,
        preferredStoreType: 'supermarket',
      );

      expect(match, isNotNull);
      expect(match!.venue.venueId, 'superindo_duren_tiga');
      expect(match.venue.venueType, 'supermarket');
    });

    test('returns null if no venue exists within max radius', () {
      // User is far away in Bandung (-6.9175, 107.6191)
      final match = SpatialVenueResolver.findNearestVenue(
        userLat: -6.9175,
        userLon: 107.6191,
        venues: venues,
        maxRadiusKm: 15.0,
      );

      expect(match, isNull);
    });

    test('parses VenueLocation from JSON map correctly', () {
      final jsonMap = {
        'venueId': 'pasar_minggu',
        'venueName': 'Pasar Minggu',
        'venueType': 'traditional_market',
        'coordinates': {'latitude': -6.2847, 'longitude': 106.8436},
        'district': 'pasar_minggu',
        'primaryTag': 'BEST_BULK',
      };

      final loc = VenueLocation.fromMap(jsonMap);
      expect(loc.venueId, 'pasar_minggu');
      expect(loc.latitude, -6.2847);
      expect(loc.longitude, 106.8436);
      expect(loc.primaryTag, 'BEST_BULK');
    });
  });
}
