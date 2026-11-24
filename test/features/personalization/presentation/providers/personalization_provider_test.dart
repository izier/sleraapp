import 'dart:io';

import 'package:hive_flutter/hive_flutter.dart';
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

    test('toMap clamps bounds to satisfy Firestore security rules', () {
      final overLimit = UserPersonalization.empty(userId: 'u-bounds').copyWith(
        region: 'R' * 120,
        address: 'A' * 350,
        unitSystem: 'InvalidUnit',
        currency: 'USD_EXTRA_LONG',
        householdSize: 99,
        latitude: 120,
        longitude: -220,
        householdAudience: List.generate(30, (i) => 'member_$i'),
        shoppingHabits: List.generate(40, (i) => 'habit_$i'),
      );

      final mapped = overLimit.toMap(complete: true, skipped: false);
      expect((mapped['region'] as String).length, 80);
      expect((mapped['address'] as String).length, 300);
      expect(mapped['unitSystem'], '');
      expect((mapped['currency'] as String).length, 10);
      expect(mapped['householdSize'], 30);
      expect(mapped['latitude'], isNull);
      expect(mapped['longitude'], isNull);
      expect((mapped['householdAudience'] as List).length, 20);
      expect((mapped['shoppingHabits'] as List).length, 30);
      expect(mapped['wasSeen'], isTrue);
    });

    test('isPersonalizationMapDone recognizes complete, skipped, and seen', () {
      expect(isPersonalizationMapDone(null), isFalse);
      expect(isPersonalizationMapDone({}), isFalse);
      expect(isPersonalizationMapDone({'isComplete': true}), isTrue);
      expect(isPersonalizationMapDone({'wasSkipped': true}), isTrue);
      expect(isPersonalizationMapDone({'wasSeen': true}), isTrue);
    });
  });

  group('Personalization local Hive persistence', () {
    late Directory tempDir;
    late Box<dynamic> settingsBox;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('slera_pref_test_');
      Hive.init(tempDir.path);
      settingsBox = await Hive.openBox('settings_test');
    });

    tearDown(() async {
      await settingsBox.close();
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('preserves stored fields and completion across partial merges', () {
      mergeAndSavePersonalizationToBox(settingsBox, 'user-a', {
        'region': 'Indonesia',
        'dietaryPreferences': ['Halal'],
        'isComplete': true,
        'wasSkipped': false,
        'wasSeen': true,
      });

      // Simulate partial markAsSeen update
      mergeAndSavePersonalizationToBox(settingsBox, 'user-a', {'wasSeen': true});

      expect(settingsBox.get('personalization_completed_user-a'), isTrue);
      final cached = readCachedPersonalizationFromBox(settingsBox, 'user-a');
      expect(cached, isNotNull);
      expect(cached!.region, 'Indonesia');
      expect(cached.dietaryPreferences, ['Halal']);
      expect(cached.isComplete, isTrue);
      expect(cached.needsOnboarding, isFalse);
    });

    test('synthesizes seen state when only completion flag exists', () {
      settingsBox.put('personalization_completed_user-b', true);

      final cached = readCachedPersonalizationFromBox(settingsBox, 'user-b');
      expect(cached, isNotNull);
      expect(cached!.userId, 'user-b');
      expect(cached.wasSeen, isTrue);
      expect(cached.needsOnboarding, isFalse);
    });

    test('infers units and currency for region when fields are empty strings', () {
      final indonesia = UserPersonalization.fromMap(const {
        'region': 'Indonesia',
        'unitSystem': '',
        'currency': '',
      }, userId: 'user-id');
      expect(indonesia.unitSystem, 'Metric');
      expect(indonesia.currency, 'IDR');

      final usa = UserPersonalization.fromMap(const {
        'region': 'USA',
        'unitSystem': '',
        'currency': '',
      }, userId: 'user-us');
      expect(usa.unitSystem, 'Imperial');
      expect(usa.currency, 'USD');
    });
  });
}
