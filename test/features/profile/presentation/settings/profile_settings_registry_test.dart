import 'package:slera/app/router/route_names.dart';
import 'package:slera/features/profile/presentation/settings/profile_settings_page_factory.dart';
import 'package:slera/features/profile/presentation/settings/profile_settings_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('profileSettingsDestinations', () {
    test('has one destination for every settings pane', () {
      final panes = profileSettingsDestinations
          .map((destination) => destination.pane)
          .toSet();

      expect(panes, ProfileSettingsPane.values.toSet());
      expect(profileSettingsDestinations, hasLength(panes.length));
    });

    test('uses unique routes for every destination', () {
      final routes = profileSettingsDestinations
          .map((destination) => destination.route)
          .toList();

      expect(routes.toSet(), hasLength(routes.length));
    });

    test('matches the routed settings detail pages', () {
      final routes = profileSettingsDestinations
          .map((destination) => destination.route)
          .toSet();

      expect(routes, {
        RouteNames.accountSettings,
        RouteNames.householdSettings,
        RouteNames.preferencesSettings,
        RouteNames.notificationSettings,
        RouteNames.privacySafetySettings,
        RouteNames.billingPlansSettings,
        RouteNames.storageSettings,
        RouteNames.aiCreditsSettings,
        RouteNames.sleraPointsSettings,
      });
    });

    test('keeps quick cards separate from grouped settings rows', () {
      expect(
        profileSettingsDestinationsForSection(
          ProfileSettingsSection.quick,
        ).map((destination) => destination.pane),
        [ProfileSettingsPane.aiCredits, ProfileSettingsPane.sleraPoints],
      );
      expect(
        profileSettingsDestinationsForSection(
          ProfileSettingsSection.accountKitchen,
        ).map((destination) => destination.pane),
        [
          ProfileSettingsPane.account,
          ProfileSettingsPane.household,
          ProfileSettingsPane.preferences,
        ],
      );
      expect(
        profileSettingsDestinationsForSection(
          ProfileSettingsSection.trustPlan,
        ).map((destination) => destination.pane),
        [
          ProfileSettingsPane.notifications,
          ProfileSettingsPane.privacySafety,
          ProfileSettingsPane.billingPlans,
          ProfileSettingsPane.storageManagement,
        ],
      );
    });

    test('looks up destinations by pane', () {
      expect(
        profileSettingsDestinationFor(ProfileSettingsPane.preferences).route,
        RouteNames.preferencesSettings,
      );
    });

    test('looks up destinations by route', () {
      expect(
        profileSettingsDestinationForRoute(
          RouteNames.billingPlansSettings,
        )?.pane,
        ProfileSettingsPane.billingPlans,
      );
      expect(profileSettingsDestinationForRoute('/profile/unknown'), isNull);
    });

    test('uses the same page factory for pane and route destinations', () {
      for (final destination in profileSettingsDestinations) {
        expect(
          profileSettingsPageForRoute(destination.route).runtimeType,
          profileSettingsPageForPane(destination.pane).runtimeType,
        );
      }
    });

    test('rejects unknown settings routes', () {
      expect(
        () => profileSettingsPageForRoute('/profile/not-a-setting'),
        throwsArgumentError,
      );
    });
  });
}
