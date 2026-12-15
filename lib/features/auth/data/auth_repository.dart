import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:orange_crush_mobile/core/services/storage_service.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// The social identity providers offered on the sign-in screen.
enum SocialProvider { google, facebook, apple }

/// Outcome of a social sign-in attempt.
class SocialAuthResult {
  final bool success;
  final bool cancelled;
  final String? message;

  const SocialAuthResult._({
    required this.success,
    this.cancelled = false,
    this.message,
  });

  const SocialAuthResult.success() : this._(success: true);

  const SocialAuthResult.cancelled() : this._(success: false, cancelled: true);

  const SocialAuthResult.failure(String message)
    : this._(success: false, message: message);
}

/// AuthRepository handles all Firebase Auth + Firestore user operations.
class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Login ──
  Future<bool> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuth login error: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Login error: $e');
      return false;
    }
  }

  // ── Social sign-in / sign-up ──
  Future<SocialAuthResult> signInWithProvider(SocialProvider provider) {
    switch (provider) {
      case SocialProvider.google:
        return signInWithGoogle();
      case SocialProvider.facebook:
        return signInWithFacebook();
      case SocialProvider.apple:
        return signInWithApple();
    }
  }

  Future<SocialAuthResult> signInWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn(scopes: const ['email', 'profile']);
      final account = await googleSignIn.signIn();
      if (account == null) return const SocialAuthResult.cancelled();

      final authentication = await account.authentication;
      if (authentication.idToken == null &&
          authentication.accessToken == null) {
        return const SocialAuthResult.failure(
          'Google did not return a valid credential. Please try again.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: authentication.idToken,
        accessToken: authentication.accessToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      await _ensureSocialUser(userCredential.user, provider: 'google');
      return const SocialAuthResult.success();
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseError(e, 'Google');
    } catch (e) {
      return SocialAuthResult.failure(_friendlySocialError(e, 'Google'));
    }
  }

  Future<SocialAuthResult> signInWithFacebook() async {
    try {
      final result = await FacebookAuth.instance.login(
        permissions: const ['email', 'public_profile'],
        loginTracking: LoginTracking.enabled,
      );

      if (result.status == LoginStatus.cancelled) {
        return const SocialAuthResult.cancelled();
      }
      if (result.status == LoginStatus.operationInProgress) {
        return const SocialAuthResult.failure(
          'A Facebook sign-in is already in progress. Please wait a moment.',
        );
      }
      if (result.status != LoginStatus.success || result.accessToken == null) {
        return SocialAuthResult.failure(
          result.message?.trim().isNotEmpty == true
              ? 'Facebook sign-in failed: ${result.message}'
              : 'Facebook sign-in failed. Please try again.',
        );
      }

      final credential = FacebookAuthProvider.credential(
        result.accessToken!.tokenString,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      await _ensureSocialUser(userCredential.user, provider: 'facebook');
      return const SocialAuthResult.success();
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseError(e, 'Facebook');
    } catch (e) {
      return SocialAuthResult.failure(_friendlySocialError(e, 'Facebook'));
    }
  }

  Future<SocialAuthResult> signInWithApple() async {
    if (!(defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        kIsWeb)) {
      return const SocialAuthResult.failure(
        'Sign in with Apple is available on iPhone, iPad and Mac. '
        'Please use Google or Facebook on this device.',
      );
    }

    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );
      final userCredential = await _auth.signInWithCredential(oauthCredential);
      await _ensureSocialUser(
        userCredential.user,
        provider: 'apple',
        firstName: appleCredential.givenName,
        lastName: appleCredential.familyName,
      );
      return const SocialAuthResult.success();
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return const SocialAuthResult.cancelled();
      }
      return SocialAuthResult.failure('Apple sign-in failed: ${e.message}');
    } on SignInWithAppleNotSupportedException {
      return const SocialAuthResult.failure(
        'Sign in with Apple is not available on this device right now.',
      );
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseError(e, 'Apple');
    } catch (e) {
      return SocialAuthResult.failure(_friendlySocialError(e, 'Apple'));
    }
  }

  /// Create a Firestore user profile the first time someone signs in with a
  /// social account. Existing accounts are left untouched.
  Future<void> _ensureSocialUser(
    User? user, {
    required String provider,
    String? firstName,
    String? lastName,
  }) async {
    if (user == null) return;

    final docRef = _db.collection('users').doc(user.uid);
    final snapshot = await docRef.get();
    if (snapshot.exists) return;

    final displayParts = (user.displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    final resolvedFirst = (firstName?.trim().isNotEmpty == true)
        ? firstName!.trim()
        : (displayParts.isNotEmpty ? displayParts.first : '');
    final resolvedLast = (lastName?.trim().isNotEmpty == true)
        ? lastName!.trim()
        : (displayParts.length > 1 ? displayParts.sublist(1).join(' ') : '');

    await docRef.set({
      'uid': user.uid,
      'firstName': resolvedFirst,
      'lastName': resolvedLast,
      'email': user.email ?? '',
      'phone': user.phoneNumber ?? '',
      'photoUrl': user.photoURL ?? '',
      'role': 'user',
      'status': 'active',
      'kycStatus': 'unverified',
      'licenseNumber': '',
      'tenantId': 'tenant_default',
      'authProvider': provider,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  SocialAuthResult _mapFirebaseError(FirebaseAuthException e, String provider) {
    switch (e.code) {
      case 'account-exists-with-different-credential':
        return SocialAuthResult.failure(
          'An account with this email already exists. Sign in with the method '
          'you used before, then link $provider from your profile.',
        );
      case 'operation-not-allowed':
        return SocialAuthResult.failure(
          '$provider sign-in is not enabled in Firebase yet. Enable it in '
          'Firebase Console → Authentication → Sign-in method.',
        );
      case 'invalid-credential':
      case 'invalid-verification-code':
        return SocialAuthResult.failure(
          '$provider returned an invalid credential. Please try again.',
        );
      case 'network-request-failed':
        return const SocialAuthResult.failure(
          'Network error. Check your connection and try again.',
        );
      case 'user-disabled':
        return const SocialAuthResult.failure(
          'This account has been disabled. Please contact support.',
        );
      default:
        return SocialAuthResult.failure(
          e.message ?? '$provider sign-in failed. Please try again.',
        );
    }
  }

  String _friendlySocialError(Object error, String provider) {
    final raw = error.toString();
    final lower = raw.toLowerCase();

    if (lower.contains('cancel')) {
      return '$provider sign-in was cancelled.';
    }
    if (lower.contains('missingpluginexception') ||
        lower.contains('not supported') ||
        lower.contains('unimplemented')) {
      return '$provider sign-in is not set up for this platform yet.';
    }
    if (lower.contains('app id') || lower.contains('appid')) {
      return '$provider sign-in needs an app ID. Add it in the $provider '
          'developer console and rebuild the app.';
    }
    if (lower.contains('client id') || lower.contains('clientid')) {
      return '$provider sign-in needs a client ID. Add it in Firebase / '
          '$provider console and rebuild the app.';
    }
    if (lower.contains('platformexception')) {
      return '$provider sign-in failed. Make sure the provider is enabled in '
          'Firebase and the app is configured for this platform.';
    }

    return '$provider sign-in failed. Please try again.';
  }

  // ── Register ──
  Future<String?> registerUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    String tenantId = 'tenant_default',
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Create user document in Firestore
      await _db.collection('users').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'role': 'user',
        'status': 'active',
        'kycStatus': 'unverified',
        'licenseNumber': '',
        'tenantId': tenantId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuth register error: ${e.code} - ${e.message}');
      if (e.code == 'email-already-in-use') {
        return 'Email already in use';
      }
      return e.message ?? 'Registration failed';
    } catch (e) {
      debugPrint('Register error: $e');
      return e.toString();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    final err = await registerUser(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
      phone: phone,
    );
    return err == null;
  }

  // ── Logout ──
  Future<void> logout() async {
    await _auth.signOut();
  }

  // ── Fetch Profile from Firestore ──
  Future<Map<String, dynamic>?> fetchProfile() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;
      final doc = await _db.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return {'uid': user.uid, ...?doc.data()};
      }
      // If no Firestore doc yet, return basic info from Auth
      return {
        'uid': user.uid,
        'email': user.email ?? '',
        'firstName': '',
        'lastName': '',
        'phone': '',
        'kycStatus': 'unverified',
        'licenseNumber': '',
      };
    } catch (e) {
      debugPrint('fetchProfile error: $e');
      return null;
    }
  }

  // ── Submit KYC (store license + base64 image in Firestore) ──
  Future<bool> submitKyc({
    required String licenseNumber,
    required String filePath,
    DateTime? licenseExpiryDate,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final base64Image = await StorageService().uploadKycLicense(
        filePath,
        user.uid,
      );

      final Map<String, dynamic> updateData = {
        'licenseNumber': licenseNumber,
        'licenseImage': base64Image,
        'licenseImageBase64': base64Image,
        'kycStatus': 'pending',
        'kycSubmittedAt': FieldValue.serverTimestamp(),
      };
      if (licenseExpiryDate != null) {
        updateData['licenseExpiryDate'] = licenseExpiryDate.toIso8601String();
      }

      await _db
          .collection('users')
          .doc(user.uid)
          .set(updateData, SetOptions(merge: true));

      return true;
    } catch (e) {
      debugPrint('submitKyc error: $e');
      return false;
    }
  }

  // ── Change Password ──
  Future<bool> changePassword(String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;
      await user.updatePassword(newPassword);
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuth changePassword error: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      debugPrint('changePassword error: $e');
      return false;
    }
  }

  // ── Current User ──
  User? get currentUser => _auth.currentUser;
}
