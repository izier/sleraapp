import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/firestore/users_public_sync.dart';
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
  bool _isInitializing = false;
  Completer<void>? _syncTask;

  void _init() {
    _authSubscription = _auth.authStateChanges().listen((user) async {
      if (_isInitializing) return;
      _isInitializing = true;

      try {
        if (kIsWeb) await Future.delayed(const Duration(milliseconds: 500));

        // Wait for any existing refresh/sync task to complete
        if (_syncTask != null) await _syncTask!.future;
        _syncTask = Completer<void>();

        if (user == null) {
          state = const AsyncData(null);
        } else {
          final docRef = _firestore.collection('users').doc(user.uid);
          
          DocumentSnapshot<Map<String, dynamic>>? doc;
          int retries = 0;
          
          while (retries < 3) {
            try {
              doc = await docRef.get();
              break;
            } catch (e) {
              if (kIsWeb && e.toString().contains('INTERNAL ASSERTION FAILED')) {
                retries++;
                await Future.delayed(Duration(milliseconds: 200 * retries));
                continue;
              }
              rethrow;
            }
          }

          if (doc == null) throw Exception('Failed to fetch user document after retries');

          Map<String, dynamic>? data;
          if (!doc.exists) {
            data = await _createInitialUserDocument(user);
          } else {
            data = doc.data();
          }

          if (!mounted) return;

          final rawReset = data?['lastQuotaReset'];
          final lastReset = _dateTimeFromAny(rawReset);
          var usage = data?['dailyAiUsage'] is int
              ? data!['dailyAiUsage'] as int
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

          final appUser = AppUser(
            id: user.uid,
            email: user.email ?? '',
            username: data?['username']?.toString() ?? '',
            displayName:
                data?['displayName']?.toString() ?? user.displayName ?? '',
            avatarUrl: data?['avatarUrl']?.toString(),
            bio: data?['bio']?.toString(),
            location: data?['location']?.toString(),
            website: data?['website']?.toString(),
            socialLinks:
                (data?['socialLinks'] as Map?)?.cast<String, String>() ??
                const {},
            dailyAiUsage: usage,
            lastQuotaReset: lastReset,
            emailVerified: user.emailVerified,
          );
          state = AsyncData(appUser);
          unawaited(UsersPublicSync.mergeFromPrivateMap(user.uid, data));
        }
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

      final appUser = AppUser(
        id: user.uid,
        email: user.email ?? '',
        username: data?['username']?.toString() ?? '',
        displayName: data?['displayName']?.toString() ?? user.displayName ?? '',
        avatarUrl: data?['avatarUrl']?.toString(),
        bio: data?['bio']?.toString(),
        location: data?['location']?.toString(),
        website: data?['website']?.toString(),
        socialLinks:
            (data?['socialLinks'] as Map?)?.cast<String, String>() ?? const {},
        dailyAiUsage: data?['dailyAiUsage'] is int
            ? data!['dailyAiUsage'] as int
            : 0,
        lastQuotaReset: _dateTimeFromAny(data?['lastQuotaReset']),
        emailVerified: user.emailVerified,
      );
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

      // 1. Delete User's Recipes and their Storage files
      final recipeSnapshot = await _firestore
          .collection('recipes')
          .where('authorId', isEqualTo: uid)
          .get();
      final recipeController = _ref.read(recipeControllerProvider.notifier);
      for (final doc in recipeSnapshot.docs) {
        await recipeController.delete(doc.id);
      }

      // 2. Delete Avatar if exists
      final userDoc = await _firestore.collection('users').doc(uid).get();
      final avatarUrl = userDoc.data()?['avatarUrl'] as String?;
      if (avatarUrl != null &&
          avatarUrl.startsWith('https://firebasestorage')) {
        unawaited(_ref.read(storageServiceProvider).deleteFile(avatarUrl));
      }

      // 3. Delete Firestore data
      await _firestore.collection('users').doc(uid).delete();
      await _firestore.collection('users_public').doc(uid).delete();
      await _firestore.collection('preferences').doc(uid).delete();
      await _firestore.collection('shopping_lists').doc(uid).delete();
      await _firestore
          .collection('pantry_lines')
          .where('householdId', isEqualTo: uid)
          .get()
          .then((s) {
            for (final doc in s.docs) {
              doc.reference.delete();
            }
          });
      // The previous implementation used .doc(uid) for pantry/shopping_lists which might be wrong if they are collections
      // Based on my research:
      // shopping_lists uses .doc(user.id) with 'items' array.
      // pantry_lines is a subcollection in some places, but in PantryRemoteDataSource it's users/{uid}/pantry_lines

      // Let's stick to what was there but improve it based on current structures
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('pantry_lines')
          .get()
          .then((s) {
            for (final doc in s.docs) {
              doc.reference.delete();
            }
          });
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('pantry_events')
          .get()
          .then((s) {
            for (final doc in s.docs) {
              doc.reference.delete();
            }
          });
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('cooking_plans')
          .get()
          .then((s) {
            for (final doc in s.docs) {
              doc.reference.delete();
            }
          });

      // 4. Delete Auth account
      await user.delete();

      state = const AsyncData(null);
    } catch (e, st) {
      Logger.error('Account deletion error', e, st);
      state = AsyncError(e, st);
      rethrow;
    }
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

    // Update local state for immediate feedback
    state = AsyncData(
      AppUser(
        id: user.id,
        email: user.email,
        username: user.username,
        displayName: user.displayName,
        avatarUrl: user.avatarUrl,
        bio: user.bio,
        location: user.location,
        website: user.website,
        socialLinks: user.socialLinks,
        dailyAiUsage: nextUsage,
        lastQuotaReset: user.lastQuotaReset,
        emailVerified: user.emailVerified,
      ),
    );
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

  @override
  void dispose() {
    _authSubscription?.cancel();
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

    final snapshot = await _firestore
        .collection(UsersPublicSync.collection)
        .where('username', isEqualTo: value.toLowerCase())
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) {
      throw const AuthException(AuthErrorType.userNotFound);
    }
    return snapshot.docs.first.data()['email']?.toString() ?? '';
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
