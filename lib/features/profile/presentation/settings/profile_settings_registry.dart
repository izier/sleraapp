import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_icons.dart';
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
  final AppIconPair icon;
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
    icon: AppIcons.aiSparkles,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.sleraPoints,
    section: ProfileSettingsSection.quick,
    route: RouteNames.sleraPointsSettings,
    icon: AppIcons.gift,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.account,
    section: ProfileSettingsSection.accountKitchen,
    route: RouteNames.accountSettings,
    icon: AppIcons.profile,
    requiresUser: true,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.household,
    section: ProfileSettingsSection.accountKitchen,
    route: RouteNames.householdSettings,
    icon: AppIcons.home,
    requiresUser: true,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.preferences,
    section: ProfileSettingsSection.accountKitchen,
    route: RouteNames.preferencesSettings,
    icon: AppIcons.settings,
    requiresUser: true,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.notifications,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.notificationSettings,
    icon: AppIcons.bell,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.privacySafety,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.privacySafetySettings,
    icon: AppIcons.lockShield,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.billingPlans,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.billingPlansSettings,
    icon: AppIcons.creditCard,
    requiresUser: false,
  ),
  ProfileSettingsDestination(
    pane: ProfileSettingsPane.storageManagement,
    section: ProfileSettingsSection.trustPlan,
    route: RouteNames.storageSettings,
    icon: AppIcons.chartPie,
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
