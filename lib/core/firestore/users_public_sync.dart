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
    if (private == null) return;
    final username = private['username']?.toString() ?? '';
    final displayName = private['displayName']?.toString() ?? '';
    final email = private['email']?.toString() ?? '';
    final avatarUrl = private['avatarUrl']?.toString();
    final bio = private['bio']?.toString();
    final location = private['location']?.toString();
    final website = private['website']?.toString();
    final socialLinks = private['socialLinks'] as Map?;

    await FirebaseFirestore.instance.collection(collection).doc(uid).set({
      'username': username,
      'displayName': displayName,
      'email': email,
      'avatarUrl': avatarUrl,
      'bio': bio,
      'location': location,
      'website': website,
      'socialLinks': socialLinks,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true),);
  }

  static Future<void> mergeFields({
    required String uid,
    required String username,
    required String displayName,
    required String email,
    String? avatarUrl,
    String? bio,
    String? location,
    String? website,
    Map<String, String>? socialLinks,
  }) async {
    await FirebaseFirestore.instance.collection(collection).doc(uid).set({
      'username': username,
      'displayName': displayName,
      'email': email,
      'avatarUrl': avatarUrl,
      'bio': bio,
      'location': location,
      'website': website,
      'socialLinks': socialLinks,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true),);
  }
}
