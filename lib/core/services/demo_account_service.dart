import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Hardcoded credentials for the admin and super admin accounts.
///
/// Sign-in is handled by Firebase Auth. The role for these accounts is known
/// locally, so no Firestore write is needed to log in.
class DemoAccounts {
  static const String adminEmail = 'admin@orangecrush.com';
  static const String adminPassword = 'admin123';
  static const String superAdminEmail = 'superadmin@orangecrush.com';
  static const String superAdminPassword = 'super123';

  static const String adminRole = 'admin';
  static const String superAdminRole = 'super_admin';

  /// Returns the role for the hardcoded credentials, or null for any other
  /// email/password combination.
  static String? roleFor(String email, String password) {
    final normalized = email.trim().toLowerCase();
    if (normalized == adminEmail && password == adminPassword) return adminRole;
    if (normalized == superAdminEmail && password == superAdminPassword) {
      return superAdminRole;
    }
    return null;
  }

  /// Makes sure the Firebase Auth user exists. If not already signed in,
  /// signs in (or creates the user if it doesn't exist).
  static Future<void> ensureAuthUser({required bool superAdmin}) async {
    final email = superAdmin ? superAdminEmail : adminEmail;
    final password = superAdmin ? superAdminPassword : adminPassword;
    final auth = FirebaseAuth.instance;

    if (auth.currentUser != null &&
        auth.currentUser!.email?.toLowerCase() == email) {
      return;
    }

    try {
      await auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'invalid-credential' ||
          e.code == 'wrong-password') {
        try {
          await auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } on FirebaseAuthException catch (createError) {
          if (createError.code != 'email-already-in-use') {
            rethrow;
          }
        }
      } else {
        rethrow;
      }
    }
  }

  /// Creates a new admin account from a signed-in super admin session.
  /// Requires Firestore write permission on users/{uid}.
  static Future<void> createAdminAccount({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    final auth = FirebaseAuth.instance;
    final db = FirebaseFirestore.instance;

    final cred = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await db.collection('users').doc(cred.user!.uid).set({
      'uid': cred.user!.uid,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'role': adminRole,
      'status': 'active',
      'kycStatus': 'verified',
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Creating a user signs in as that user. Restore the super admin session.
    await auth.signInWithEmailAndPassword(
      email: superAdminEmail,
      password: superAdminPassword,
    );
  }
}
