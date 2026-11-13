import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/domain/entities/app_user.dart';

enum ProfileSettingsPane {
  account,
  household,
  preferences,
  notifications,
  privacySafety,
  billingPlans,
  aiCredits,
  sleraPoints,
  storageManagement,
}

enum ProfileSettingsSection { quick, accountKitchen, trustPlan }

class ProfileSettingsDestination {
  const ProfileSettingsDestination({
    required this.pane,
    required this.section,
    required this.route,
    required this.icon,
    required this.requiresUser,
  });

  final ProfileSettingsPane pane;
  final ProfileSettingsSection section;
  final String route;
  final IconData icon;
  final bool requiresUser;

  String title(AppLocalizations t) {
    return switch (pane) {
      ProfileSettingsPane.account => t.accountSettingsTitle,
      ProfileSettingsPane.household => t.householdSettings,
      ProfileSettingsPane.preferences => t.preferencesSettingsTitle,
      ProfileSettingsPane.notifications => t.notifications,
      ProfileSettingsPane.privacySafety => t.privacySafetySettingsTitle,
      ProfileSettingsPane.billingPlans => t.billingPlansSettingsTitle,
      ProfileSettingsPane.aiCredits => t.aiCreditMeterTitle,
      ProfileSettingsPane.sleraPoints => t.rewardsTitle,
      ProfileSettingsPane.storageManagement => t.storageAndDataTitle,
    };
  }

  String? subtitle(AppLocalizations t, AppUser? user) {
    return switch (pane) {
      ProfileSettingsPane.account => user?.email,
      ProfileSettingsPane.household =>
        user?.currentHouseholdId == null
            ? t.householdNoHousehold
            : t.settingsSharedKitchen,
      ProfileSettingsPane.preferences => t.personalizationSubtitle,
      ProfileSettingsPane.notifications => t.settingsNotificationSubtitle,
      ProfileSettingsPane.privacySafety => t.settingsPrivacySubtitle,
      ProfileSettingsPane.billingPlans => t.settingsBillingSubtitle,
      ProfileSettingsPane.aiCredits => t.aiCreditMeterSubtitle,
      ProfileSettingsPane.sleraPoints => null,
      ProfileSettingsPane.storageManagement =>
        t.settingsStorageManagementSubtitle,
    };
  }
}

const profileSettingsDestinations = <ProfileSettingsDestination>[
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.aiCredits,
    section: ProfileSettingsSection.quick,
    route: RouteNames.aiCreditsSettings,
    icon: CupertinoIcons.sparkles,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.sleraPoints,
    section: ProfileSettingsSection.quick,
    route: RouteNames.sleraPointsSettings,
    icon: CupertinoIcons.gift,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.account,
    section: ProfileSettingsSection.accountKitchen,
    route: RouteNames.accountSettings,
    icon: CupertinoIcons.person_crop_circle,
    requiresUser: true,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.household,
    section: ProfileSettingsSection.accountKitchen,
    route: RouteNames.householdSettings,
    icon: CupertinoIcons.house,
    requiresUser: true,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.preferences,
    section: ProfileSettingsSection.accountKitchen,
    route: RouteNames.preferencesSettings,
    icon: CupertinoIcons.slider_horizontal_3,
    requiresUser: true,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.notifications,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.notificationSettings,
    icon: CupertinoIcons.bell,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.privacySafety,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.privacySafetySettings,
    icon: CupertinoIcons.lock_shield,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.billingPlans,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.billingPlansSettings,
    icon: CupertinoIcons.creditcard,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.storageManagement,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.storageSettings,
    icon: CupertinoIcons.folder_badge_plus,
    requiresUser: false,
  ),
];

ProfileSettingsDestination profileSettingsDestinationFor(
  ProfileSettingsPane pane,
) {
  return profileSettingsDestinations.singleWhere(
    (destination) => destination.pane == pane,
  );
}

ProfileSettingsDestination? profileSettingsDestinationForRoute(String route) {
  for (final destination in profileSettingsDestinations) {
    if (destination.route == route) return destination;
  }
  return null;
}

List<ProfileSettingsDestination> profileSettingsDestinationsForSection(
  ProfileSettingsSection section,
) {
  return profileSettingsDestinations
      .where((destination) => destination.section == section)
      .toList(growable: false);
}
