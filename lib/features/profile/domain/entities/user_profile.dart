import '../../../../core/monetization/ai_credit_policy.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.bio = '',
    this.location,
    this.website,
    this.socialLinks = const {},
    this.subscriptionTier = SubscriptionTier.free,
  });

  factory UserProfile.fromMap(String id, Map<String, dynamic> map) {
    final username = map['username']?.toString() ?? '';
    return UserProfile(
      id: id,
      username: username,
      displayName: map['displayName']?.toString().trim().isNotEmpty == true
          ? map['displayName'].toString()
          : username,
      avatarUrl: (map['avatarUrl']?.toString().isNotEmpty == true)
          ? map['avatarUrl'].toString()
          : null,
      bio: map['bio']?.toString() ?? '',
      location: map['location']?.toString(),
      website: map['website']?.toString(),
      socialLinks:
          (map['socialLinks'] as Map?)?.cast<String, String>() ?? const {},
      subscriptionTier: SubscriptionTier.fromId(
        map['subscriptionTier']?.toString() ?? map['tier']?.toString(),
      ),
    );
  }
  final String id;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String bio;
  final String? location;
  final String? website;
  final Map<String, String> socialLinks;
  final SubscriptionTier subscriptionTier;
}
