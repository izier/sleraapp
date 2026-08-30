import 'package:flutter/widgets.dart';

import '../pages/household_settings_page.dart';
import '../pages/settings_detail_pages.dart';
import '../pages/storage_management_page.dart';
import 'profile_settings_registry.dart';

Widget profileSettingsPageForPane(ProfileSettingsPane pane) {
  return switch (pane) {
    ProfileSettingsPane.account => const AccountSettingsPage(),
    ProfileSettingsPane.household => const HouseholdSettingsPage(),
    ProfileSettingsPane.preferences => const PreferencesSettingsPage(),
    ProfileSettingsPane.notifications => const NotificationSettingsPage(),
    ProfileSettingsPane.privacySafety => const PrivacySafetySettingsPage(),
    ProfileSettingsPane.billingPlans => const BillingPlansSettingsPage(),
    ProfileSettingsPane.aiCredits => const AiCreditsSettingsPage(),
    ProfileSettingsPane.sleraPoints => const SleraPointsSettingsPage(),
    ProfileSettingsPane.storageManagement => const StorageManagementPage(),
  };
}

Widget profileSettingsPageForRoute(String route) {
  final destination = profileSettingsDestinationForRoute(route);
  if (destination == null) {
    throw ArgumentError.value(route, 'route', 'Unknown settings route');
  }
  return profileSettingsPageForPane(destination.pane);
}
