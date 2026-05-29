import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/firestore/users_public_sync.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/errors/auth_error_mapper.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../core/utils/logger.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../domain/entities/app_user.dart';

final authStateProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<AppUser?>>((ref) {
      return AuthNotifier(ref);
    });

class AuthNotifier extends StateNotifier<AsyncValue<AppUser?>> {
  AuthNotifier(this._ref) : super(const AsyncLoading()) {
    _init();
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Ref _ref;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _userDocSubscription;
  bool _isInitializing = false;
  Completer<void>? _syncTask;

  void _init() {
    _authSubscription = _auth.authStateChanges().listen((user) async {
      _userDocSubscription?.cancel();

      if (user == null) {
        state = const AsyncData(null);
        _isInitializing = false;
        return;
      }

      if (_isInitializing) return;
      _isInitializing = true;

      try {
        if (kIsWeb) await Future.delayed(const Duration(milliseconds: 500));

        // Wait for any existing refresh/sync task to complete
        if (_syncTask != null) await _syncTask!.future;
        _syncTask = Completer<void>();

        final docRef = _firestore.collection('users').doc(user.uid);

        // Initial setup and ensuring doc exists
        final doc = await docRef.get();
        if (!doc.exists) {
          await _createInitialUserDocument(user);
        }

        _userDocSubscription = docRef.snapshots().listen(
          (snapshot) async {
            if (!snapshot.exists || !mounted) return;
            final data = snapshot.data()!;

            final rawReset = data['lastQuotaReset'];
            final lastReset = _dateTimeFromAny(rawReset);
            var usage = data['dailyAiUsage'] is int
                ? data['dailyAiUsage'] as int
                : 0;

            // Daily Reset Logic
            final now = DateTime.now();
            if (lastReset == null ||
                lastReset.year != now.year ||
                lastReset.month != now.month ||
                lastReset.day != now.day) {
              usage = 0;
              unawaited(
                docRef.update({
                  'dailyAiUsage': 0,
                  'lastQuotaReset': FieldValue.serverTimestamp(),
                }),
              );
            }

            final appUser = _appUserFromPrivateMap(
              user,
              data,
              dailyAiUsage: usage,
              lastQuotaReset: lastReset,
            );

            // Auto-setup private household if missing
            if (appUser.currentHouseholdId == null ||
                appUser.currentHouseholdId!.isEmpty) {
              unawaited(_ensurePrivateHousehold(appUser));
            }

            state = AsyncData(appUser);
            if (FirebaseAuth.instance.currentUser != null) {
              unawaited(UsersPublicSync.mergeFromPrivateMap(user.uid, data));
            }
          },
          onError: (e, st) {
            Logger.error('User doc subscription error', e, st);
            state = AsyncError(e, st);
          },
        );
      } catch (e, st) {
        Logger.error('Auth state change error', e, st);
        state = AsyncError(e, st);
      } finally {
        _syncTask?.complete();
        _syncTask = null;
        _isInitializing = false;
      }
    });
  }

  Future<Map<String, dynamic>> _createInitialUserDocument(User user) async {
    final doc = _firestore.collection('users').doc(user.uid);
    final email = user.email ?? '';
    final fallbackUsername = email.contains('@')
        ? email.split('@').first
        : 'user${user.uid.substring(0, 6)}';

    final payload = {
      'email': email,
      'username': fallbackUsername.toLowerCase(),
      'displayName': user.displayName ?? fallbackUsername,
      'createdAt': FieldValue.serverTimestamp(),
      'dailyAiUsage': 0,
      'lastQuotaReset': FieldValue.serverTimestamp(),
      'subscriptionTier': SubscriptionTier.free.id,
    };

    await doc.set(payload);
    return payload;
  }

  Future<void> logout() async {
    state = const AsyncData(null);
    _ref.invalidate(signInStateProvider);

    if (!kIsWeb) {
      try {
        final googleSignIn = GoogleSignIn.instance;
        await googleSignIn.initialize();
        await googleSignIn.signOut();
      } catch (e) {
        Logger.error('Google sign out failed during logout', e);
      }
    }
    await _auth.signOut();
  }

  /// Re-read Firestore profile after local edits.
  Future<void> refreshProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (_syncTask != null) await _syncTask!.future;
    _syncTask = Completer<void>();

    try {
      final docRef = _firestore.collection('users').doc(user.uid);
      final doc = await docRef.get();

      Map<String, dynamic>? data;
      if (!doc.exists) {
        data = await _createInitialUserDocument(user);
      } else {
        data = doc.data();
      }

      final appUser = _appUserFromPrivateMap(user, data);
      state = AsyncData(appUser);
      unawaited(UsersPublicSync.mergeFromPrivateMap(user.uid, data));
    } catch (e, st) {
      state = AsyncError(e, st);
    } finally {
      _syncTask?.complete();
      _syncTask = null;
    }
  }

  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;

    state = const AsyncLoading();
    try {
      final uid = user.uid;
      final appUser = state.value;

      // Retrieve the user's active household ID (with direct Firestore fallback)
      String? householdId = appUser?.currentHouseholdId;
      if (householdId == null || householdId.isEmpty) {
        try {
          final userDoc = await _firestore.collection('users').doc(uid).get();
          householdId = userDoc.data()?['currentHouseholdId']?.toString();
        } catch (_) {}
      }

      // 1. Delete User's Recipes and Storage Files
      try {
        final recipeSnapshot = await _firestore
            .collection('recipes')
            .where('authorId', isEqualTo: uid)
            .get();
        final recipeController = _ref.read(recipeControllerProvider.notifier);
        for (final doc in recipeSnapshot.docs) {
          try {
            await recipeController.delete(doc.id);
          } catch (_) {}
          try {
            await _firestore.collection('recipes').doc(doc.id).delete();
          } catch (_) {}
        }
      } catch (e, st) {
        Logger.error('Error during recipes deletion in account cleanup', e, st);
      }

      // 2. Delete Avatar if exists
      try {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        final avatarUrl = userDoc.data()?['avatarUrl'] as String?;
        if (avatarUrl != null &&
            avatarUrl.startsWith('https://firebasestorage')) {
          await _ref.read(storageServiceProvider).deleteFile(avatarUrl);
        }
      } catch (e, st) {
        Logger.error('Error during avatar deletion in account cleanup', e, st);
      }

      // 3. Delete Private Households, Pantries, & Shared Lists
      if (householdId != null && householdId.isNotEmpty) {
        // Delete pantry lines subcollection
        try {
          final lines = await _firestore
              .collection('households')
              .doc(householdId)
              .collection('pantry_lines')
              .get();
          for (final doc in lines.docs) {
            await doc.reference.delete();
          }
        } catch (e, st) {
          Logger.error(
            'Error deleting pantry lines in household cleanup',
            e,
            st,
          );
        }

        // Delete pantry events subcollection
        try {
          final events = await _firestore
              .collection('households')
              .doc(householdId)
              .collection('pantry_events')
              .get();
          for (final doc in events.docs) {
            await doc.reference.delete();
          }
        } catch (e, st) {
          Logger.error(
            'Error deleting pantry events in household cleanup',
            e,
            st,
          );
        }

        // 3.5 Delete shopping list associated with the household
        // IMPORTANT: Must happen BEFORE deleting the household document due to rule dependencies
        try {
          await _firestore
              .collection('shopping_lists')
              .doc(householdId)
              .delete();
        } catch (e, st) {
          Logger.error(
            'Error deleting shopping list in household cleanup',
            e,
            st,
          );
        }

        // Delete household document itself
        try {
          await _firestore.collection('households').doc(householdId).delete();
        } catch (e, st) {
          Logger.error('Error deleting household document in cleanup', e, st);
        }
      }

      // 4. Delete Social Follows
      try {
        final followerSnapshot = await _firestore
            .collection('follows')
            .where('followerId', isEqualTo: uid)
            .get();
        for (final doc in followerSnapshot.docs) {
          await doc.reference.delete();
        }
      } catch (e, st) {
        Logger.error('Error deleting follower follows in cleanup', e, st);
      }
      try {
        final followingSnapshot = await _firestore
            .collection('follows')
            .where('followingId', isEqualTo: uid)
            .get();
        for (final doc in followingSnapshot.docs) {
          await doc.reference.delete();
        }
      } catch (e, st) {
        Logger.error('Error deleting following follows in cleanup', e, st);
      }

      // 5. Delete Personal History & social records
      final logCollections = [
        'shopping_history',
        'cooking_history',
        'activities',
        'notifications',
      ];
      for (final col in logCollections) {
        try {
          final docs = await _firestore
              .collection(col)
              .where('userId', isEqualTo: uid)
              .get();
          for (final doc in docs.docs) {
            await doc.reference.delete();
          }
        } catch (e, st) {
          Logger.error('Error deleting user logs in $col', e, st);
        }
      }

      // 6. Delete Legacy subcollections in users/{uid}
      final subcollections = [
        'pantry_lines',
        'pantry_events',
        'cooking_plans',
        'active_cooking_sessions',
      ];
      for (final col in subcollections) {
        try {
          final docs = await _firestore
              .collection('users')
              .doc(uid)
              .collection(col)
              .get();
          for (final doc in docs.docs) {
            await doc.reference.delete();
          }
        } catch (e, st) {
          Logger.error(
            'Error deleting legacy subcollection $col in cleanup',
            e,
            st,
          );
        }
      }

      // 7. Delete Core Profile Docs
      try {
        await _firestore.collection('users').doc(uid).delete();
      } catch (e, st) {
        Logger.error('Error deleting users doc in cleanup', e, st);
      }
      try {
        await _firestore.collection('users_public').doc(uid).delete();
      } catch (e, st) {
        Logger.error('Error deleting users_public doc in cleanup', e, st);
      }
      try {
        await _firestore.collection('preferences').doc(uid).delete();
      } catch (e, st) {
        Logger.error('Error deleting preferences doc in cleanup', e, st);
      }
      try {
        await _firestore.collection('shopping_lists').doc(uid).delete();
      } catch (e, st) {
        Logger.error(
          'Error deleting shopping_lists legacy doc in cleanup',
          e,
          st,
        );
      }

      // Delete top-level pantry lines that query matches
      try {
        final legacyLines = await _firestore
            .collection('pantry_lines')
            .where('householdId', isEqualTo: uid)
            .get();
        for (final doc in legacyLines.docs) {
          await doc.reference.delete();
        }
      } catch (e, st) {
        Logger.error('Error deleting top-level pantry lines in cleanup', e, st);
      }

      // 8. Delete Firebase Auth account
      try {
        await user.delete();
      } on FirebaseAuthException catch (e) {
        if (e.code == 'requires-recent-login') {
          // Propagate this specific error to the UI
          throw const AuthException(AuthErrorType.requiresRecentLogin);
        }
        rethrow;
      }

      state = const AsyncData(null);
    } catch (e, st) {
      Logger.error('Account deletion error', e, st);
      state = AsyncError(e, st);
      rethrow;
    }
  }

  AppUser _appUserFromPrivateMap(
    User user,
    Map<String, dynamic>? data, {
    int? dailyAiUsage,
    DateTime? lastQuotaReset,
  }) {
    final map = data ?? const <String, dynamic>{};
    return AppUser(
      id: user.uid,
      email: user.email ?? '',
      username: map['username']?.toString() ?? '',
      displayName: map['displayName']?.toString() ?? user.displayName ?? '',
      avatarUrl: map['avatarUrl']?.toString(),
      bio: map['bio']?.toString(),
      location: map['location']?.toString(),
      website: map['website']?.toString(),
      socialLinks: _stringMapFromAny(map['socialLinks']),
      dailyAiUsage: dailyAiUsage ?? _intFromAny(map['dailyAiUsage']),
      lastQuotaReset: lastQuotaReset ?? _dateTimeFromAny(map['lastQuotaReset']),
      emailVerified: user.emailVerified,
      currentHouseholdId: map['currentHouseholdId']?.toString(),
      points: _intFromAny(map['points']),
      subscriptionTier: SubscriptionTier.fromId(
        map['subscriptionTier']?.toString() ?? map['tier']?.toString(),
      ),
    );
  }

  Map<String, String> _stringMapFromAny(dynamic value) {
    if (value is! Map) return const {};
    final result = <String, String>{};
    for (final entry in value.entries) {
      result[entry.key.toString()] = entry.value?.toString() ?? '';
    }
    return result;
  }

  int _intFromAny(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  DateTime? _dateTimeFromAny(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Future<void> incrementAiUsage() async {
    final user = state.value;
    if (user == null) return;

    final nextUsage = user.dailyAiUsage + 1;
    await _firestore.collection('users').doc(user.id).update({
      'dailyAiUsage': nextUsage,
    });

    // Update local state for immediate feedback without dropping profile fields.
    state = AsyncData(user.copyWith(dailyAiUsage: nextUsage));
  }

  Future<void> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.reload();
    final updatedUser = _auth.currentUser;
    if (updatedUser != null && updatedUser.emailVerified) {
      await refreshProfile();
    }
  }

  Future<void> _ensurePrivateHousehold(AppUser user) async {
    final householdId = 'private_${user.id}';
    final householdRef = _firestore.collection('households').doc(householdId);
    final userRef = _firestore.collection('users').doc(user.id);

    try {
      final doc = await householdRef.get();
      if (doc.exists &&
          (doc.data()?['memberIds'] as List?)?.contains(user.id) == true) {
        // Household already exists and user is a member, just update the user doc if needed
        if (user.currentHouseholdId == null ||
            user.currentHouseholdId!.isEmpty) {
          await userRef.update({'currentHouseholdId': householdId});
          await refreshProfile();
        }
        return;
      }

      final batch = _firestore.batch();

      batch.set(householdRef, {
        'name': 'My Kitchen',
        'memberIds': [user.id],
        'ownerId': user.id,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      batch.update(userRef, {'currentHouseholdId': householdId});

      await batch.commit();

      // Refresh local state
      await refreshProfile();
    } catch (e, st) {
      Logger.error('Failed to ensure private household', e, st);
    }
  }

  Future<void> rewardPoints(int amount) async {
    final user = state.value;
    if (user == null) return;

    await _firestore.collection('users').doc(user.id).update({
      'points': FieldValue.increment(amount),
    });

    // Update local state
    state = AsyncData(user.copyWithPoints(user.points + amount));
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _userDocSubscription?.cancel();
    if (_syncTask != null && !_syncTask!.isCompleted) {
      _syncTask!.complete();
    }
    super.dispose();
  }
}

final signInStateProvider =
    StateNotifierProvider<SignInNotifier, AsyncValue<void>>((ref) {
      return SignInNotifier(ref);
    });

class SignInNotifier extends StateNotifier<AsyncValue<void>> {
  SignInNotifier(Ref _) : super(const AsyncData(null));

  static const _resolveUsernameUrl =
      'https://asia-southeast2-bumbu-351fc.cloudfunctions.net/resolveusername';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> signInEmail(String identifier, String password) async {
    state = const AsyncLoading();
    try {
      final email = await _emailForIdentifier(identifier);
      if (!email.contains('@')) {
        throw const AuthException(AuthErrorType.invalidEmail);
      }

      if (password.length < 6) {
        throw const AuthException(AuthErrorType.weakPassword);
      }

      await _auth.signInWithEmailAndPassword(email: email, password: password);
      state = const AsyncData(null);
    } catch (e, st) {
      Logger.error('Auth sign-in failed', e, st);
      state = AsyncError(mapFirebaseAuthException(e), st);
    }
  }

  Future<void> registerEmail({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    state = const AsyncLoading();
    User? createdUser;
    try {
      if (!email.contains('@')) {
        throw const AuthException(AuthErrorType.invalidEmail);
      }

      if (password.length < 6) {
        throw const AuthException(AuthErrorType.weakPassword);
      }

      final normalizedUsername = username.trim().toLowerCase();
      if (normalizedUsername.length < 3 || normalizedUsername.contains('@')) {
        throw const AuthException(AuthErrorType.invalidCredential);
      }

      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw const AuthException(AuthErrorType.unknown);
      }

      // Check username while authenticated so Firestore rules can allow the query.
      final usernameTaken = await _firestore
          .collection(UsersPublicSync.collection)
          .where('username', isEqualTo: normalizedUsername)
          .limit(1)
          .get();
      if (usernameTaken.docs.isNotEmpty) {
        await createdUser.delete();
        throw const AuthException(AuthErrorType.usernameAlreadyInUse);
      }

      final trimmedDisplay = displayName.trim();
      final resolvedDisplay = trimmedDisplay.isEmpty
          ? normalizedUsername
          : trimmedDisplay;
      await createdUser.updateDisplayName(resolvedDisplay);

      // Auto-send verification email
      unawaited(createdUser.sendEmailVerification());

      final privateUser = {
        'email': email,
        'username': normalizedUsername,
        'displayName': resolvedDisplay,
        'createdAt': FieldValue.serverTimestamp(),
        'dailyAiUsage': 0,
        'lastQuotaReset': FieldValue.serverTimestamp(),
        'subscriptionTier': SubscriptionTier.free.id,
      };
      await _firestore
          .collection('users')
          .doc(createdUser.uid)
          .set(privateUser);
      await UsersPublicSync.mergeFromPrivateMap(createdUser.uid, privateUser);
      state = const AsyncData(null);
    } on AuthException catch (e, st) {
      state = AsyncError(e, st);
    } catch (e, st) {
      Logger.error('Auth register failed', e, st);
      try {
        await createdUser?.delete();
      } catch (_) {}
      state = AsyncError(_mapRegistrationError(e), st);
    }
  }

  AuthException _mapRegistrationError(Object e) {
    if (e is FirebaseAuthException) {
      return mapFirebaseAuthException(e);
    }
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
        case 'unavailable':
          return const AuthException(AuthErrorType.network);
        default:
          return const AuthException(AuthErrorType.unknown);
      }
    }
    return mapFirebaseAuthException(e);
  }

  Future<String> _emailForIdentifier(String identifier) async {
    final value = identifier.trim();
    if (value.contains('@')) return value;

    try {
      final appCheckToken = await FirebaseAppCheck.instance.getToken();
      final response = await Dio().post<Map<String, dynamic>>(
        _resolveUsernameUrl,
        data: {'username': value.toLowerCase()},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            if (appCheckToken != null && appCheckToken.isNotEmpty)
              'X-Firebase-AppCheck': appCheckToken,
          },
        ),
      );

      final email = response.data?['email']?.toString() ?? '';
      if (!email.contains('@')) {
        throw const AuthException(AuthErrorType.userNotFound);
      }
      return email;
    } on AuthException {
      rethrow;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw const AuthException(AuthErrorType.userNotFound);
      }
      throw const AuthException(AuthErrorType.network);
    }
  }

  Future<void> signInGoogle() async {
    state = const AsyncLoading();
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        // Force account selection on Web
        provider.setCustomParameters({'prompt': 'select_account'});
        await _auth.signInWithPopup(provider);
      } else {
        final googleSignIn = GoogleSignIn.instance;
        await googleSignIn.initialize();

        // Force sign out first to ensure the account picker is shown
        try {
          await googleSignIn.signOut();
        } catch (_) {}

        try {
          final account = await googleSignIn.authenticate();
          final auth = account.authentication;
          final credential = GoogleAuthProvider.credential(
            idToken: auth.idToken,
          );
          await _auth.signInWithCredential(credential);
        } catch (_) {
          throw const AuthException(AuthErrorType.cancelled);
        }
      }
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(mapFirebaseAuthException(e), st);
    }
  }

  Future<void> signInApple() async {
    state = const AsyncLoading();
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      await _auth.signInWithCredential(oauthCredential);
      state = const AsyncData(null);
    } on SignInWithAppleAuthorizationException catch (e, st) {
      if (e.code == AuthorizationErrorCode.canceled) {
        state = const AsyncData(null);
      } else {
        state = AsyncError(e, st);
      }
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    state = const AsyncLoading();
    try {
      await _auth.sendPasswordResetEmail(email: email);
      state = const AsyncData(null);
    } catch (e, st) {
      Logger.error('Auth reset password failed', e, st);
      state = AsyncError(mapFirebaseAuthException(e), st);
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.sendEmailVerification();
    } catch (e, st) {
      Logger.error('Send email verification failed', e, st);
    }
  }

  void clearError() => state = const AsyncData(null);
}
