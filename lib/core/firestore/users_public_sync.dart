import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../monetization/ai_credit_policy.dart';

/// Keeps `users_public/{uid}` in sync with searchable fields from `users/{uid}`.
/// Matches rules: public collection readable by any signed-in user for search.
class UsersPublicSync {
  UsersPublicSync._();

  static const collection = 'users_public';
  static final Map<String, String> _lastSyncedFingerprintByUid = {};

  /// Clears the in-memory sync fingerprint cache (used on logout and in tests).
  static void resetCache([String? uid]) {
    if (uid != null) {
      _lastSyncedFingerprintByUid.remove(uid);
    } else {
      _lastSyncedFingerprintByUid.clear();
    }
  }

  /// Builds the deterministic `users_public` sync payload from a private user map.
  @visibleForTesting
  static Map<String, dynamic> buildPublicDataFromPrivateMap(
    Map<String, dynamic> private,
  ) {
    final Map<String, dynamic> data = {
      'username': private['username']?.toString() ?? '',
      'displayName': private['displayName']?.toString() ?? '',
    };

    if (private['subscriptionTier'] != null ||
        private['subscriptiontier'] != null ||
        private['tier'] != null) {
      final rawTier = SubscriptionTier.fromUserMap(private);
      final status = SubscriptionStatus.fromId(
        private['subscriptionStatus']?.toString(),
      );
      final rawExpires = private['subscriptionExpiresAtMillis'];
      final expiresAtMillis = rawExpires == null
          ? null
          : (rawExpires is num
                ? rawExpires.toInt()
                : int.tryParse(rawExpires.toString()));
      data['subscriptionTier'] = AiCreditPolicy.resolveEffectiveTier(
        rawTier: rawTier,
        status: status,
        expiresAtMillis: expiresAtMillis,
      ).id;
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

    return data;
  }

  static String _fingerprint(Map<String, dynamic> data) {
    final socialLinks = data['socialLinks'] as Map?;
    final sortedLinks = socialLinks == null || socialLinks.isEmpty
        ? ''
        : (socialLinks.entries.toList()
                ..sort((a, b) => a.key.toString().compareTo(b.key.toString())))
              .map((e) => '${e.key}=${e.value}')
              .join('&');
    return [
      data['username'] ?? '',
      data['displayName'] ?? '',
      data['subscriptionTier'] ?? '',
      data['avatarUrl'] ?? '',
      data['bio'] ?? '',
      data['location'] ?? '',
      data['website'] ?? '',
      data['allowChatFrom'] ?? '',
      sortedLinks,
    ].join('\u0000');
  }

  static Future<void> mergeFromPrivateMap(
    String uid,
    Map<String, dynamic>? private, {
    FirebaseFirestore? firestore,
  }) async {
    if (private == null || uid.isEmpty) return;
    try {
      final data = buildPublicDataFromPrivateMap(private);
      final fp = _fingerprint(data);
      if (_lastSyncedFingerprintByUid[uid] == fp) {
        return;
      }

      data['updatedAt'] = FieldValue.serverTimestamp();
      final db = firestore ?? FirebaseFirestore.instance;
      await db.collection(collection).doc(uid).set(data, SetOptions(merge: true));
      if (_lastSyncedFingerprintByUid.length >= 32) {
        _lastSyncedFingerprintByUid.clear();
      }
      _lastSyncedFingerprintByUid[uid] = fp;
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

      // Invalidate cached private-map fingerprint so subsequent private reads reflect edits.
      _lastSyncedFingerprintByUid.remove(uid);

      await FirebaseFirestore.instance
          .collection(collection)
          .doc(uid)
          .set(data, SetOptions(merge: true));
    } catch (e) {
      // Defensive catch
    }
  }
}
