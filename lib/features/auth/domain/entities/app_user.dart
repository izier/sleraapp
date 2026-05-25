import '../../../../../core/base/entity.dart';

class AppUser extends Entity {
  const AppUser({
    required this.id,
    required this.email,
    this.username = '',
    this.displayName = '',
    this.avatarUrl,
    this.bio,
    this.location,
    this.website,
    this.socialLinks = const {},
    this.dailyAiUsage = 0,
    this.lastQuotaReset,
    this.emailVerified = false,
    this.currentHouseholdId,
  });
  final String id;
  final String email;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String? bio;
  final String? location;
  final String? website;
  final Map<String, String> socialLinks;
  final int dailyAiUsage;
  final DateTime? lastQuotaReset;
  final bool emailVerified;
  final String? currentHouseholdId;
}
