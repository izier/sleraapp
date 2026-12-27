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
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/errors/auth_error_mapper.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../core/utils/logger.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../services/offline/offline_recipe_cache_service.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/services/password_policy.dart';
import '../../domain/services/username_policy.dart';

const String _kGoogleServerClientId =
    '1021653153978-c371dt063m239nto7upnmk5doqe9e7v4.apps.googleusercontent.com';
bool _googleSignInInitialized = false;

Future<void> _ensureGoogleSignInInitialized() async {
  if (_googleSignInInitialized) return;
  try {
    await GoogleSignIn.instance.initialize(
      serverClientId: _kGoogleServerClientId,
    );
    _googleSignInInitialized = true;
  } catch (e, st) {
    Logger.error('GoogleSignIn initialize failed', e, st);
  }
}

final authStateProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<AppUser?>>((ref) {
      return AuthNotifier(ref);
    });

/// Lightweight auth selectors that isolate downstream providers from unrelated
/// user-document field mutations (points, dailyAiUsage, bio, etc.).
typedef UserHouseholdKey = ({String userId, String? currentHouseholdId});

final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider.select((s) => s.asData?.value?.id));
});

final currentUserHouseholdKeyProvider = Provider<UserHouseholdKey?>((ref) {
  return ref.watch(
    authStateProvider.select((s) {
      final user = s.asData?.value;
      if (user == null || user.id.isEmpty) return null;
      return (userId: user.id, currentHouseholdId: user.currentHouseholdId);
    }),
  );
});

final authIsLoadingProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider.select((s) => s.isLoading));
});

class _EmailRegistrationBootstrap {
  _EmailRegistrationBootstrap._();

  static Completer<void>? _pending;

  static void begin() {
    _pending = Completer<void>();
  }

  static void complete() {
    final pending = _pending;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
    _pending = null;
  }

  static Future<void> waitIfPending() async {
    final pending = _pending;
    if (pending == null) return;
    try {
      await pending.future.timeout(const Duration(seconds: 8));
    } catch (_) {
      _pending = null;
    }
  }
}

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
  int _authEventGeneration = 0;
  Completer<void>? _syncTask;
  final Set<String> _trialClaimAttemptedUids = <String>{};

  void _init() {
    if (kIsWeb) {
      _auth.getRedirectResult().then<void>((_) {}).catchError((e, st) {
        Logger.error('Google redirect result error on Web init', e, st);
      });
    }

    _authSubscription = _auth.authStateChanges().listen((user) async {
      final generation = ++_authEventGeneration;
      _userDocSubscription?.cancel();

      if (user == null) {
        _trialClaimAttemptedUids.clear();
        UsersPublicSync.resetCache();
        RecipeSocialStateHydrator.clearCache();
        if (state.asData?.value != null || state.isLoading || state.hasError) {
          state = const AsyncData(null);
        }
        _isInitializing = false;
        return;
      }

      if (_isInitializing) return;
      _isInitializing = true;

      try {
        if (kIsWeb) await Future.delayed(const Duration(milliseconds: 500));
        if (_authEventGeneration != generation || !mounted) return;

        // Wait for any existing refresh/sync task to complete
        if (_syncTask != null) await _syncTask!.future;
        if (_authEventGeneration != generation ||
            !mounted ||
            _auth.currentUser?.uid != user.uid) {
          return;
        }
        _syncTask = Completer<void>();

        final docRef = _firestore.collection('users').doc(user.uid);

        // Initial setup and ensuring doc exists
        var doc = await docRef.get();
        if (_authEventGeneration != generation ||
            !mounted ||
            _auth.currentUser?.uid != user.uid) {
          return;
        }
        if (!doc.exists) {
          await _EmailRegistrationBootstrap.waitIfPending();
          if (_authEventGeneration != generation ||
              !mounted ||
              _auth.currentUser?.uid != user.uid) {
            return;
          }
          doc = await docRef.get();
          if (!doc.exists) {
            if (_requiresUsernameSetup(user)) {
              state = AsyncData(_appUserFromPrivateMap(user, null));
              return;
            }
            await _createInitialUserDocument(user);
          }
        }
        if (_authEventGeneration != generation ||
            !mounted ||
            _auth.currentUser?.uid != user.uid) {
          return;
        }

        _startUserDocSubscription(user, docRef);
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

  void _startUserDocSubscription(
    User user,
    DocumentReference<Map<String, dynamic>> docRef,
  ) {
    _userDocSubscription?.cancel();
    _userDocSubscription = docRef.snapshots().listen(
      (snapshot) async {
        if (!mounted) return;
        if (!snapshot.exists) {
          if (state.isLoading) {
            final fallbackAuthUser = _auth.currentUser?.uid == user.uid
                ? _auth.currentUser!
                : user;
            state = AsyncData(_appUserFromPrivateMap(fallbackAuthUser, null));
          }
          return;
        }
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
        }

        final activeAuthUser = _auth.currentUser?.uid == user.uid
            ? _auth.currentUser!
            : user;
        final appUser = _appUserFromPrivateMap(
          activeAuthUser,
          data,
          dailyAiUsage: usage,
          lastQuotaReset: lastReset,
        );

        // Auto-setup private household if missing
        if (appUser.currentHouseholdId == null ||
            appUser.currentHouseholdId!.isEmpty) {
          unawaited(_ensurePrivateHousehold(appUser));
        }

        if (state.asData?.value != appUser || state.isLoading || state.hasError) {
          state = AsyncData(appUser);
        }
        if (FirebaseAuth.instance.currentUser != null) {
          unawaited(UsersPublicSync.mergeFromPrivateMap(user.uid, data));
        }
        unawaited(_claimReverseTrialIfEligible(activeAuthUser, data));
      },
      onError: (e, st) {
        Logger.error('User doc subscription error', e, st);
        state = AsyncError(e, st);
      },
    );
  }

  Future<Map<String, dynamic>> _createInitialUserDocument(User user) async {
    final doc = _firestore.collection('users').doc(user.uid);
    final email = user.email ?? '';
    final usernameSeed = email.contains('@')
        ? email.split('@').first
        : (user.displayName ?? 'user');
    final username = UsernamePolicy.fallbackFromSeed(
      seed: usernameSeed,
      uid: user.uid,
    );

    final payload = {
      'email': email,
      'username': username,
      'displayName': user.isAnonymous ? 'Guest' : (user.displayName ?? username),
      'createdAt': FieldValue.serverTimestamp(),
      'lastActiveAt': FieldValue.serverTimestamp(),
      'dailyAiUsage': 0,
      'lastQuotaReset': FieldValue.serverTimestamp(),
      'subscriptionTier': SubscriptionTier.free.id,
    };

    final reservationRef = _firestore.collection('usernames').doc(username);

    return _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(doc);
      if (userSnapshot.exists) {
        return userSnapshot.data() ?? payload;
      }

      final reservationSnapshot = await transaction.get(reservationRef);
      final ownerId = reservationSnapshot.data()?['userId']?.toString();
      if (reservationSnapshot.exists && ownerId != user.uid) {
        throw const AuthException(AuthErrorType.usernameAlreadyInUse);
      }

      if (!reservationSnapshot.exists) {
        transaction.set(reservationRef, {
          'userId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(doc, payload);
      return payload;
    });
  }

  bool _requiresUsernameSetup(User user) {
    final providerIds = user.providerData
        .map((info) => info.providerId)
        .toSet();
    return providerIds.contains('google.com') ||
        providerIds.contains('apple.com');
  }

  Future<void> completeOAuthUsername(String value) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final username = UsernamePolicy.normalize(value);
    if (!UsernamePolicy.isValid(username)) {
      throw const AuthException(AuthErrorType.invalidCredential);
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final usernameRef = _firestore.collection('usernames').doc(username);
    final payload = {
      'email': user.email ?? '',
      'username': username,
      'displayName': user.displayName ?? username,
      'createdAt': FieldValue.serverTimestamp(),
      'dailyAiUsage': 0,
      'lastQuotaReset': FieldValue.serverTimestamp(),
      'subscriptionTier': SubscriptionTier.free.id,
    };

    try {
      await _firestore.runTransaction((transaction) async {
        final userSnapshot = await transaction.get(userRef);
        if (userSnapshot.exists) return;

        final reservationSnapshot = await transaction.get(usernameRef);
        final ownerId = reservationSnapshot.data()?['userId']?.toString();
        if (reservationSnapshot.exists && ownerId != user.uid) {
          throw const AuthException(AuthErrorType.usernameAlreadyInUse);
        }

        if (!reservationSnapshot.exists) {
          transaction.set(usernameRef, {
            'userId': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        transaction.set(userRef, payload);
      });

      final publicSeed = Map<String, dynamic>.from(payload)
        ..remove('subscriptionTier')
        ..remove('subscriptiontier');
      await UsersPublicSync.mergeFromPrivateMap(user.uid, publicSeed);
      _startUserDocSubscription(user, userRef);
      await refreshProfile();
    } catch (e, st) {
      Logger.error('Complete OAuth username failed', e, st);
      throw mapFirebaseAuthException(e);
    }
  }

  Future<void> logout() async {
    _trialClaimAttemptedUids.clear();
    UsersPublicSync.resetCache();
    RecipeSocialStateHydrator.clearCache();
    try {
      await _ref.read(offlineRecipeCacheServiceProvider).clearCache();
    } catch (_) {}
    state = const AsyncData(null);
    _ref.invalidate(signInStateProvider);

    if (!kIsWeb) {
      try {
        await _ensureGoogleSignInInitialized();
        await GoogleSignIn.instance.signOut();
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
      if (state.asData?.value != appUser || state.isLoading || state.hasError) {
        state = AsyncData(appUser);
      }
      unawaited(UsersPublicSync.mergeFromPrivateMap(user.uid, data));
    } catch (e, st) {
      state = AsyncError(e, st);
    } finally {
      _syncTask?.complete();
      _syncTask = null;
    }
  }

  Future<void> _prepareServerAccountDeletion(User user) async {
    final baseUrl = CloudFunctionsConfig.baseUrl.trim();
    if (baseUrl.isEmpty) {
      throw const AuthException(AuthErrorType.network);
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw const AuthException(AuthErrorType.requiresRecentLogin);
    }
    String? appCheckToken;
    try {
      appCheckToken = await FirebaseAppCheck.instance.getToken();
    } catch (_) {}
    final response = await DioClient.createDio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('prepareaccountdeletion'),
      data: const <String, dynamic>{},
      options: Options(
        headers: <String, String>{
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    if (response.statusCode != 200 || response.data?['ok'] != true) {
      throw const AuthException(AuthErrorType.unknown);
    }
  }

  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Require recent authentication BEFORE deleting any Firestore or Storage data.
    final lastSignIn = user.metadata.lastSignInTime;
    if (lastSignIn != null &&
        DateTime.now().difference(lastSignIn) > const Duration(minutes: 5)) {
      throw const AuthException(AuthErrorType.requiresRecentLogin);
    }

    state = const AsyncLoading();
    try {
      final uid = user.uid;
      final appUser = state.value;

      // 0. Server-authoritative household departure / ownership transfer,
      // solo household cleanup, metrics erasure, and durable deletion audit.
      await _prepareServerAccountDeletion(user);

      // 1. Delete User's Recipes and Storage Files
      try {
        final recipeSnapshot = await _firestore
            .collection('recipes')
            .where('authorId', isEqualTo: uid)
            .get();
        final recipeController = _ref.read(recipeControllerProvider.notifier);
        const batchSize = 6;
        final docs = recipeSnapshot.docs;
        for (var i = 0; i < docs.length; i += batchSize) {
          final chunk = docs.sublist(
            i,
            (i + batchSize) < docs.length ? (i + batchSize) : docs.length,
          );
          await Future.wait(
            chunk.map((doc) async {
              try {
                await recipeController.delete(doc.id);
              } catch (_) {}
              try {
                await _firestore.collection('recipes').doc(doc.id).delete();
              } catch (_) {}
            }),
          );
        }
      } catch (e, st) {
        Logger.error('Error during recipes deletion in account cleanup', e, st);
      }

      // 2. Delete User's Video Posts (Bites) & Storage Files
      try {
        final [creatorSnap, legacySnap] = await Future.wait([
          _firestore
              .collection('video_posts')
              .where('creatorId', isEqualTo: uid)
              .get(),
          _firestore
              .collection('video_posts')
              .where('userId', isEqualTo: uid)
              .get(),
        ]);
        final postIds = <String>{
          for (final doc in creatorSnap.docs) doc.id,
          for (final doc in legacySnap.docs) doc.id,
        };
        for (final postId in postIds) {
          try {
            await _firestore.collection('video_posts').doc(postId).delete();
          } catch (_) {}
        }
      } catch (e, st) {
        Logger.error('Error during bites deletion in account cleanup', e, st);
      }

      // 3. Delete All User Storage Folders (avatars, recipes, bites, private temp uploads)
      try {
        final storage = _ref.read(storageServiceProvider);
        await storage.deleteFolder('avatars/$uid');
        await storage.deleteFolder('recipes/$uid');
        await storage.deleteFolder('bites/$uid');
        await storage.deleteFolder('users/$uid');
      } catch (e, st) {
        Logger.error(
          'Error during storage folder purge in account cleanup',
          e,
          st,
        );
      }

      // 4. Delete / Leave Chat Rooms and Clean Up User Chat Media
      try {
        final roomsSnapshot = await _firestore
            .collection('chat_rooms')
            .where('participantIds', arrayContains: uid)
            .get();
        final chatCtrl = _ref.read(chatControllerProvider);
        for (final roomDoc in roomsSnapshot.docs) {
          final isGroup = roomDoc.data()['isGroup'] == true;
          final participants = List<String>.from(
            roomDoc.data()['participantIds'] ?? [],
          );
          if (!isGroup || participants.length <= 2) {
            // Private 1-on-1 chat: delete room completely & purge storage
            try {
              await chatCtrl.deleteRoomCompletely(roomId: roomDoc.id);
            } catch (_) {}
          } else {
            // Group chat: remove user from participant list
            try {
              await chatCtrl.leaveGroup(roomId: roomDoc.id);
            } catch (_) {}
          }
        }
      } catch (e, st) {
        Logger.error(
          'Error during chat rooms cleanup in account cleanup',
          e,
          st,
        );
      }

      // 5. Shared and solo household cleanup handled server-side in step 0
      // via prepareaccountdeletion so shared member data is never wiped.

      // 6. Delete Social Follows, Comments, and Ratings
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
      try {
        final commentsSnapshot = await _firestore
            .collection('recipe_comments')
            .where('userId', isEqualTo: uid)
            .get();
        for (final doc in commentsSnapshot.docs) {
          await doc.reference.delete();
        }
      } catch (_) {}
      try {
        final ratingsSnapshot = await _firestore
            .collection('recipe_ratings')
            .where('userId', isEqualTo: uid)
            .get();
        for (final doc in ratingsSnapshot.docs) {
          await doc.reference.delete();
        }
      } catch (_) {}

      // 7. Delete Personal History & social records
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
        final userDoc = await _firestore.collection('users').doc(uid).get();
        final localUsername = appUser?.username;
        final username = UsernamePolicy.normalize(
          localUsername != null && localUsername.isNotEmpty
              ? localUsername
              : userDoc.data()?['username']?.toString() ?? '',
        );
        if (UsernamePolicy.isValid(username)) {
          final reservation = await _firestore
              .collection('usernames')
              .doc(username)
              .get();
          if (reservation.data()?['userId'] == uid) {
            await reservation.reference.delete();
          }
        }
      } catch (e, st) {
        Logger.error('Error deleting username reservation in cleanup', e, st);
      }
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
      await _deleteShoppingListTree(uid, 'legacy shopping list');
      await _deleteShoppingListTree('private_$uid', 'private shopping list');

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

      try {
        await _ref.read(offlineRecipeCacheServiceProvider).clearCache();
      } catch (_) {}

      state = const AsyncData(null);
    } catch (e, st) {
      Logger.error('Account deletion error', e, st);
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> _deleteShoppingListTree(String householdId, String label) async {
    try {
      final listRef = _firestore.collection('shopping_lists').doc(householdId);
      final items = await listRef.collection('items').get();
      for (final doc in items.docs) {
        await doc.reference.delete();
      }
      await listRef.delete();
    } catch (e, st) {
      Logger.error('Error deleting $label in cleanup', e, st);
    }
  }

  AppUser _appUserFromPrivateMap(
    User user,
    Map<String, dynamic>? data, {
    int? dailyAiUsage,
    DateTime? lastQuotaReset,
  }) {
    final map = data ?? const <String, dynamic>{};
    final rawTier = SubscriptionTier.fromUserMap(map);
    final status = SubscriptionStatus.fromId(
      map['subscriptionStatus']?.toString(),
    );
    final rawExpires = map['subscriptionExpiresAtMillis'];
    final expiresAtMillis = rawExpires == null
        ? null
        : (rawExpires is num
              ? rawExpires.toInt()
              : int.tryParse(rawExpires.toString()));
    final isGuestUser = user.isAnonymous || map['isGuest'] == true;
    final effectiveTier = isGuestUser
        ? SubscriptionTier.free
        : AiCreditPolicy.resolveEffectiveTier(
            rawTier: rawTier,
            status: status,
            expiresAtMillis: expiresAtMillis,
          );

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
      subscriptionTier: effectiveTier,
      subscriptionStatus: status,
      subscriptionExpiresAtMillis: expiresAtMillis,
      subscriptionProductId: map['subscriptionProductId']?.toString(),
      subscriptionProvider: map['subscriptionProvider']?.toString(),
      subscriptionVerifiedAt: _dateTimeFromAny(map['subscriptionVerifiedAt']),
      isGuest: user.isAnonymous || map['isGuest'] == true,
    );
  }

  /// Creates or resumes a Firebase Anonymous guest session when explicitly
  /// requested from the landing page (or deep-link navigation menu).
  Future<bool> continueAsGuest() async {
    try {
      final existing = _auth.currentUser;
      if (existing != null) {
        await refreshProfile();
        return state.asData?.value != null;
      }
      final credential = await _auth.signInAnonymously();
      final user = credential.user;
      if (user == null) return false;
      await refreshProfile();
      return state.asData?.value != null;
    } catch (e, st) {
      Logger.error('Continue as guest failed', e, st);
      return false;
    }
  }

  /// Merges guest data represented by [guestIdToken] into the currently
  /// signed-in account via Cloud Functions.
  Future<void> mergeGuestTokenIntoCurrent(String guestIdToken) async {
    final targetUser = _auth.currentUser;
    if (targetUser == null || guestIdToken.isEmpty) return;
    final targetIdToken = await targetUser.getIdToken();
    if (targetIdToken == null || targetIdToken.isEmpty) return;
    String? appCheckToken;
    try {
      appCheckToken = await FirebaseAppCheck.instance.getToken();
    } catch (_) {}
    await DioClient.createDio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('mergeguestaccount'),
      data: {'guestIdToken': guestIdToken},
      options: Options(
        headers: {
          'Authorization': 'Bearer $targetIdToken',
          'Content-Type': 'application/json',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );
    await refreshProfile();
  }

  /// Links the active anonymous guest account with Google Sign-In.
  /// Throws [FirebaseAuthException] on credential conflicts so the UI can
  /// offer the 3-option conflict merge flow.
  Future<void> linkGuestWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(AuthErrorType.unknown);
    }
    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});
      await user.linkWithPopup(provider);
    } else {
      await _ensureGoogleSignInInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthException(AuthErrorType.invalidCredential);
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await user.linkWithCredential(credential);
    }
    await user.reload();
    await finalizeGuestUpgrade();
  }

  /// Links the active anonymous guest account with Email & Password, reserves
  /// the requested [username], updates [displayName], and promotes the account
  /// tier from guest to free. Throws [FirebaseAuthException] on credential
  /// conflicts so the UI can offer the 3-option conflict merge flow.
  Future<void> linkGuestWithEmail({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(AuthErrorType.unknown);
    }
    final cleanEmail = email.trim();
    if (!cleanEmail.contains('@')) {
      throw const AuthException(AuthErrorType.invalidEmail);
    }
    if (!PasswordPolicy.isValid(password)) {
      throw const AuthException(AuthErrorType.weakPassword);
    }
    final normalizedUsername = UsernamePolicy.normalize(username);
    if (!UsernamePolicy.isValid(normalizedUsername)) {
      throw const AuthException(AuthErrorType.invalidCredential);
    }

    final usernameRef = _firestore.collection('usernames').doc(normalizedUsername);
    final existingReservation = await usernameRef.get();
    if (existingReservation.exists &&
        existingReservation.data()?['userId']?.toString() != user.uid) {
      throw const AuthException(AuthErrorType.usernameAlreadyInUse);
    }

    final credential = EmailAuthProvider.credential(
      email: cleanEmail,
      password: password,
    );
    await user.linkWithCredential(credential);

    final trimmedDisplay = displayName.trim();
    final resolvedDisplay =
        trimmedDisplay.isEmpty ? normalizedUsername : trimmedDisplay;
    final userRef = _firestore.collection('users').doc(user.uid);
    String? oldUsername;

    await _firestore.runTransaction((transaction) async {
      final userSnap = await transaction.get(userRef);
      oldUsername = userSnap.data()?['username']?.toString();
      final targetSnap = await transaction.get(usernameRef);
      final targetOwner = targetSnap.data()?['userId']?.toString();
      if (targetSnap.exists && targetOwner != user.uid) {
        throw const AuthException(AuthErrorType.usernameAlreadyInUse);
      }
      if (!targetSnap.exists) {
        transaction.set(usernameRef, {
          'userId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(
        userRef,
        {
          'email': cleanEmail,
          'username': normalizedUsername,
          'displayName': resolvedDisplay,
          'lastActiveAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    if (oldUsername != null &&
        oldUsername!.isNotEmpty &&
        oldUsername != normalizedUsername) {
      try {
        final oldRef = _firestore.collection('usernames').doc(oldUsername!);
        final oldSnap = await oldRef.get();
        if (oldSnap.data()?['userId']?.toString() == user.uid) {
          await oldRef.delete();
        }
      } catch (_) {}
    }

    await user.updateDisplayName(resolvedDisplay);
    unawaited(user.sendEmailVerification().catchError((_) {}));
    await UsersPublicSync.mergeFromPrivateMap(user.uid, {
      'email': cleanEmail,
      'username': normalizedUsername,
      'displayName': resolvedDisplay,
    });
    await user.reload();
    await finalizeGuestUpgrade();
  }

  Future<void> finalizeGuestUpgrade() async {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) return;
    try {
      final idToken = await user.getIdToken(true);
      if (idToken != null &&
          idToken.isNotEmpty &&
          CloudFunctionsConfig.baseUrl.trim().isNotEmpty) {
        String? appCheckToken;
        try {
          appCheckToken = await FirebaseAppCheck.instance.getToken();
        } catch (_) {}
        await DioClient.createDio().post<Map<String, dynamic>>(
          CloudFunctionsConfig.endpoint('upgradeguestaccount'),
          data: const <String, dynamic>{},
          options: Options(
            headers: <String, String>{
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
              if (appCheckToken != null && appCheckToken.isNotEmpty)
                'X-Firebase-AppCheck': appCheckToken,
            },
          ),
        );
      }
    } catch (e) {
      Logger.warn('Guest upgrade finalize warning: $e');
    }
    await refreshProfile();
  }

  Future<bool> claimReverseTrial() async {
    final user = _auth.currentUser;
    if (user == null ||
        user.isAnonymous ||
        CloudFunctionsConfig.baseUrl.trim().isEmpty) {
      return false;
    }
    try {
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) return false;
      String? appCheckToken;
      try {
        appCheckToken = await FirebaseAppCheck.instance.getToken();
      } catch (_) {}
      final response = await DioClient.createDio().post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('claimreversetrial'),
        data: const <String, dynamic>{},
        options: Options(
          headers: <String, String>{
            'Authorization': 'Bearer $idToken',
            'Content-Type': 'application/json',
            if (appCheckToken != null && appCheckToken.isNotEmpty)
              'X-Firebase-AppCheck': appCheckToken,
          },
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final body = response.data;
      return response.statusCode == 200 && body?['granted'] == true;
    } catch (e) {
      Logger.log('Reverse trial claim check skipped: $e');
      return false;
    }
  }

  Future<void> _claimReverseTrialIfEligible(
    User user,
    Map<String, dynamic> data,
  ) async {
    if (user.isAnonymous ||
        !mounted ||
        CloudFunctionsConfig.baseUrl.trim().isEmpty ||
        _trialClaimAttemptedUids.contains(user.uid)) {
      return;
    }
    final rawTier = SubscriptionTier.fromUserMap(data);
    final status = SubscriptionStatus.fromId(
      data['subscriptionStatus']?.toString(),
    );
    final hasProvider =
        data['subscriptionProvider']?.toString().trim().isNotEmpty == true;
    final hasExpiry = data['subscriptionExpiresAtMillis'] != null;
    if (rawTier != SubscriptionTier.free ||
        status != SubscriptionStatus.none ||
        hasProvider ||
        hasExpiry) {
      return;
    }

    _trialClaimAttemptedUids.add(user.uid);
    // Allow onDocumentCreated trigger a brief moment on brand-new signups
    // before issuing the idempotent claimreversetrial backfill call.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted || _auth.currentUser?.uid != user.uid) return;
    final current = state.asData?.value;
    if (current != null &&
        (current.subscriptionTier != SubscriptionTier.free ||
            current.subscriptionStatus != SubscriptionStatus.none ||
            current.subscriptionProvider != null)) {
      return;
    }
    await claimReverseTrial();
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
    // Legacy dailyAiUsage is now read-only compatibility state. New AI spend
    // must go through the credit ledger/account flow.
    state = AsyncData(user.copyWith(dailyAiUsage: nextUsage));
  }

  Future<void> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await user.reload();
      final updatedUser = _auth.currentUser;
      if (updatedUser != null && updatedUser.emailVerified) {
        await refreshProfile();
      }
    } on FirebaseAuthException catch (e, st) {
      Logger.error('Email verification reload failed', e, st);
      if (e.code != 'network-request-failed') {
        state = AsyncError(mapFirebaseAuthException(e), st);
      }
    } catch (e, st) {
      Logger.error('Email verification check failed', e, st);
    }
  }

  /// Provider IDs currently linked to the signed-in Firebase Auth user.
  Set<String> get linkedProviderIds {
    final user = _auth.currentUser;
    if (user == null) return const {};
    return user.providerData.map((p) => p.providerId).toSet();
  }

  /// Links Google Sign-In to the currently signed-in account.
  Future<void> linkGoogleAccount() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(AuthErrorType.unknown);
    }
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        await user.linkWithPopup(provider);
      } else {
        await _ensureGoogleSignInInitialized();
        final account = await GoogleSignIn.instance.authenticate();
        final auth = account.authentication;
        if (auth.idToken == null) {
          throw const AuthException(AuthErrorType.invalidCredential);
        }
        final credential = GoogleAuthProvider.credential(idToken: auth.idToken);
        await user.linkWithCredential(credential);
      }
      await user.reload();
      await refreshProfile();
    } on GoogleSignInException catch (e, st) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      Logger.error('Google account link cancelled/failed', e, st);
      throw mapFirebaseAuthException(e);
    } catch (e, st) {
      Logger.error('Google account link failed', e, st);
      throw mapFirebaseAuthException(e);
    }
  }

  /// Links Email & Password login to the currently signed-in account.
  Future<void> linkEmailPassword({
    required String email,
    required String password,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(AuthErrorType.unknown);
    }
    final cleanEmail = email.trim();
    if (!cleanEmail.contains('@')) {
      throw const AuthException(AuthErrorType.invalidEmail);
    }
    if (!PasswordPolicy.isValid(password)) {
      throw const AuthException(AuthErrorType.weakPassword);
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: cleanEmail,
        password: password,
      );
      await user.linkWithCredential(credential);
      await user.reload();
      await refreshProfile();
    } catch (e, st) {
      Logger.error('Email/password account link failed', e, st);
      throw mapFirebaseAuthException(e);
    }
  }

  /// Unlinks [providerId] while ensuring at least one sign-in method remains.
  Future<void> unlinkProvider(String providerId) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(AuthErrorType.unknown);
    }
    if (user.providerData.length <= 1) {
      throw const AuthException(AuthErrorType.unknown);
    }
    try {
      await user.unlink(providerId);
      await user.reload();
      await refreshProfile();
    } catch (e, st) {
      Logger.error('Provider unlink failed for $providerId', e, st);
      throw mapFirebaseAuthException(e);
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
    if (amount <= 0) return;

    Logger.error(
      'Client rewardPoints ignored; reward grants are backend-owned reward_events.',
    );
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
    String? reservedUsername;
    var bootstrapStarted = false;
    try {
      if (!email.contains('@')) {
        throw const AuthException(AuthErrorType.invalidEmail);
      }

      if (!PasswordPolicy.isValid(password)) {
        throw const AuthException(AuthErrorType.weakPassword);
      }

      final normalizedUsername = UsernamePolicy.normalize(username);
      reservedUsername = normalizedUsername;
      if (!UsernamePolicy.isValid(normalizedUsername)) {
        throw const AuthException(AuthErrorType.invalidCredential);
      }

      _EmailRegistrationBootstrap.begin();
      bootstrapStarted = true;

      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      createdUser = credential.user;
      final newUser = createdUser;
      if (newUser == null) {
        throw const AuthException(AuthErrorType.unknown);
      }

      final trimmedDisplay = displayName.trim();
      final resolvedDisplay = trimmedDisplay.isEmpty
          ? normalizedUsername
          : trimmedDisplay;

      final privateUser = {
        'email': email,
        'username': normalizedUsername,
        'displayName': resolvedDisplay,
        'createdAt': FieldValue.serverTimestamp(),
        'dailyAiUsage': 0,
        'lastQuotaReset': FieldValue.serverTimestamp(),
        'subscriptionTier': SubscriptionTier.free.id,
      };

      final reservationRef = _firestore
          .collection('usernames')
          .doc(normalizedUsername);
      final userRef = _firestore.collection('users').doc(newUser.uid);

      await _firestore.runTransaction((transaction) async {
        final reservationSnapshot = await transaction.get(reservationRef);
        if (reservationSnapshot.exists) {
          throw const AuthException(AuthErrorType.usernameAlreadyInUse);
        }

        transaction.set(reservationRef, {
          'userId': newUser.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.set(userRef, privateUser);
      });

      await newUser.updateDisplayName(resolvedDisplay);

      // Auto-send verification email
      unawaited(newUser.sendEmailVerification());

      final publicSeed = Map<String, dynamic>.from(privateUser)
        ..remove('subscriptionTier')
        ..remove('subscriptiontier');
      await UsersPublicSync.mergeFromPrivateMap(newUser.uid, publicSeed);
      state = const AsyncData(null);
    } on AuthException catch (e, st) {
      await _deletePartialRegistration(createdUser, reservedUsername);
      state = AsyncError(e, st);
    } catch (e, st) {
      Logger.error('Auth register failed', e, st);
      await _deletePartialRegistration(createdUser, reservedUsername);
      state = AsyncError(_mapRegistrationError(e), st);
    } finally {
      if (bootstrapStarted) {
        _EmailRegistrationBootstrap.complete();
      }
    }
  }

  Future<void> _deletePartialRegistration(User? user, String? username) async {
    if (user == null) return;

    try {
      await _firestore.collection('users').doc(user.uid).delete();
    } catch (_) {}

    if (username != null && username.isNotEmpty) {
      try {
        await _firestore.collection('usernames').doc(username).delete();
      } catch (_) {}
    }

    try {
      await user.delete();
    } catch (_) {}
  }

  AuthException _mapRegistrationError(Object e) {
    if (e is AuthException) return e;
    return mapFirebaseAuthException(e);
  }

  Future<String> _emailForIdentifier(String identifier) async {
    final value = identifier.trim();
    if (!value.contains('@')) {
      throw const AuthException(AuthErrorType.invalidEmail);
    }
    return value;
  }

  Future<void> signInGoogle() async {
    state = const AsyncLoading();
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        // Force account selection on Web
        provider.setCustomParameters({'prompt': 'select_account'});
        try {
          await _auth.signInWithPopup(provider);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'popup-blocked' ||
              e.code == 'cancelled-popup-request') {
            Logger.log(
              'Google Sign-In popup blocked or cancelled request, attempting signInWithRedirect',
            );
            await _auth.signInWithRedirect(provider);
            return;
          } else if (e.code == 'popup-closed-by-user') {
            state = const AsyncData(null);
            return;
          }
          rethrow;
        }
      } else {
        await _ensureGoogleSignInInitialized();
        final googleSignIn = GoogleSignIn.instance;

        try {
          final account = await googleSignIn.authenticate();
          final auth = account.authentication;
          if (auth.idToken == null) {
            Logger.error(
              'Google Sign-In failed: idToken is null. Check Web Client ID configuration.',
            );
            throw const AuthException(AuthErrorType.invalidCredential);
          }
          final googleCredential = GoogleAuthProvider.credential(
            idToken: auth.idToken,
          );
          await _auth.signInWithCredential(googleCredential);
        } on GoogleSignInException catch (e, st) {
          Logger.error(
            'GoogleSignInException during authenticate (code: ${e.code}, description: ${e.description})',
            e,
            st,
          );
          if (e.code == GoogleSignInExceptionCode.canceled) {
            state = const AsyncData(null);
            return;
          }
          rethrow;
        } catch (e, st) {
          Logger.error('Google Sign-In authentication error', e, st);
          rethrow;
        }
      }
      state = const AsyncData(null);
    } catch (e, st) {
      final mapped = mapFirebaseAuthException(e);
      if (mapped.type == AuthErrorType.cancelled ||
          mapped.type == AuthErrorType.popupClosed) {
        state = const AsyncData(null);
      } else {
        state = AsyncError(mapped, st);
      }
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

  /// Sends a password reset email without mutating shared [signInStateProvider]
  /// state so ForgotPasswordPage loading/errors stay isolated from AuthPage.
  Future<void> sendPasswordResetEmailDirect(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e, st) {
      Logger.error('Auth reset password failed', e, st);
      throw mapFirebaseAuthException(e);
    }
  }

  Future<bool> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      await user.sendEmailVerification();
      return true;
    } catch (e, st) {
      Logger.error('Send email verification failed', e, st);
      return false;
    }
  }

  void clearError() => state = const AsyncData(null);
}
