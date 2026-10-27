import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserPersonalization ownership', () {
    test('empty state can be associated with the current user', () {
      final personalization = UserPersonalization.empty(userId: 'user-1');

      expect(personalization.userId, 'user-1');
      expect(personalization.needsOnboarding, isTrue);
    });

    test('fromMap preserves the user that loaded the preferences', () {
      final personalization = UserPersonalization.fromMap(const {
        'isComplete': true,
        'region': 'Indonesia',
      }, userId: 'user-2');

      expect(personalization.userId, 'user-2');
      expect(personalization.isComplete, isTrue);
      expect(personalization.region, 'Indonesia');
    });

    test('copyWith can update completion without losing ownership', () {
      final personalization = UserPersonalization.empty(
        userId: 'user-3',
      ).copyWith(isComplete: true, wasSeen: true);

      expect(personalization.userId, 'user-3');
      expect(personalization.isComplete, isTrue);
      expect(personalization.wasSeen, isTrue);
      expect(personalization.needsOnboarding, isFalse);
    });

    test('serializes and deserializes detailed location fields', () {
      final data = {
        'region': 'Indonesia',
        'city': 'Surabaya',
        'district': 'Gubeng',
        'subdistrict': 'Baratajaya',
        'address': 'Jl. Barata Jaya XIX No. 12',
      };

      final personalization = UserPersonalization.fromMap(
        data,
        userId: 'user-4',
      );

      expect(personalization.district, 'Gubeng');
      expect(personalization.subdistrict, 'Baratajaya');
      expect(personalization.address, 'Jl. Barata Jaya XIX No. 12');

      final map = personalization.toMap(complete: true, skipped: false);
      expect(map['district'], 'Gubeng');
      expect(map['subdistrict'], 'Baratajaya');
      expect(map['address'], 'Jl. Barata Jaya XIX No. 12');

      final updated = personalization.copyWith(
        district: 'Wonokromo',
        subdistrict: 'Darmo',
      );
      expect(updated.district, 'Wonokromo');
      expect(updated.subdistrict, 'Darmo');
      expect(updated.address, 'Jl. Barata Jaya XIX No. 12');
    });

    test('displayLocation produces coherent breadcrumb strings', () {
      final p1 = UserPersonalization.empty(
        userId: 'u1',
      ).copyWith(region: 'Indonesia', city: 'Surabaya', district: 'Gubeng');
      expect(p1.displayLocation, 'Gubeng, Surabaya, Indonesia');

      final p2 = UserPersonalization.empty(
        userId: 'u2',
      ).copyWith(region: 'Indonesia', city: 'Jakarta');
      expect(p2.displayLocation, 'Jakarta, Indonesia');

      final p3 = UserPersonalization.empty(
        userId: 'u3',
      ).copyWith(region: 'Indonesia');
      expect(p3.displayLocation, 'Indonesia');
    });
  });
}
