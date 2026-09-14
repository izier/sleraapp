import 'package:cloud_firestore/cloud_firestore.dart';

/// Keeps `users_public/{uid}` in sync with searchable fields from `users/{uid}`.
/// Matches rules: public collection readable by any signed-in user for search.
class UsersPublicSync {
  UsersPublicSync._();

  static const collection = 'users_public';

  static Future<void> mergeFromPrivateMap(
    String uid,
    Map<String, dynamic>? private,
  ) async {
    if (private == null || uid.isEmpty) return;
    try {
      final Map<String, dynamic> data = {
        'username': private['username']?.toString() ?? '',
        'displayName': private['displayName']?.toString() ?? '',
        'email': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (private['subscriptionTier'] != null) {
        data['subscriptionTier'] = private['subscriptionTier'].toString();
      }

      if (private['avatarUrl'] != null) {
        data['avatarUrl'] = private['avatarUrl'].toString();
      }
      if (private['bio'] != null) {
        data['bio'] = private['bio'].toString();
      }
      if (private['location'] != null) {
        data['location'] = private['location'].toString();
      }
      if (private['website'] != null) {
        data['website'] = private['website'].toString();
      }

      final socialLinksRaw = private['socialLinks'];
      if (socialLinksRaw is Map && socialLinksRaw.isNotEmpty) {
        final Map<String, dynamic> socialLinks = {};
        socialLinksRaw.forEach((key, value) {
          if (value != null) {
            socialLinks[key.toString()] = value.toString();
          }
        });
        if (socialLinks.isNotEmpty) {
          data['socialLinks'] = socialLinks;
        }
      }

      if (private['allowChatFrom'] != null) {
        data['allowChatFrom'] = private['allowChatFrom'].toString();
      }

      await FirebaseFirestore.instance
          .collection(collection)
          .doc(uid)
          .set(data, SetOptions(merge: true));
    } catch (e) {
      // Defensive catch for any interop serialization issues
    }
  }

  static Future<void> mergeFields({
    required String uid,
    required String username,
    required String displayName,
    String? avatarUrl,
    String? bio,
    String? location,
    String? website,
    Map<String, dynamic>? socialLinks,
    String? allowChatFrom,
  }) async {
    if (uid.isEmpty) return;
    try {
      final Map<String, dynamic> data = {
        'username': username,
        'displayName': displayName,
        'email': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (avatarUrl != null) data['avatarUrl'] = avatarUrl;
      if (bio != null) data['bio'] = bio;
      if (location != null) data['location'] = location;
      if (website != null) data['website'] = website;
      if (allowChatFrom != null) data['allowChatFrom'] = allowChatFrom;
      if (socialLinks != null && socialLinks.isNotEmpty) {
        data['socialLinks'] = Map<String, dynamic>.from(socialLinks);
      }

      await FirebaseFirestore.instance
          .collection(collection)
          .doc(uid)
          .set(data, SetOptions(merge: true));
    } catch (e) {
      // Defensive catch
    }
  }
}
