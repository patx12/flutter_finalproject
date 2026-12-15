import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/auth/ui/login_screen.dart';
import 'package:orange_crush_mobile/features/admin/ui/admin_mobile_shell.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/main_navigation_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Orange Crush Mobile',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  static const Widget _loading = Scaffold(
    backgroundColor: AppTheme.darkBg,
    body: Center(child: CircularProgressIndicator(color: AppTheme.orange)),
  );

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const LoginScreen();
    }
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loading;
        }

        final user = snapshot.data;
        if (user == null) {
          // Never let one user's KYC/role leak into the next session.
          sessionUser = UserProfile();
          userBookings = [];
          return const LoginScreen();
        }

        final userEmail = user.email?.trim().toLowerCase();
        final isBuiltInAdmin =
            userEmail == 'admin@orangecrush.com' ||
            userEmail == 'superadmin@orangecrush.com';
        if (isBuiltInAdmin) {
          final role = userEmail == 'superadmin@orangecrush.com'
              ? 'super_admin'
              : 'admin';
          sessionUser.uid = user.uid;
          sessionUser.email = user.email ?? '';
          sessionUser.firstName = role == 'super_admin' ? 'Super' : 'Admin';
          sessionUser.lastName = 'User';
          sessionUser.kycStatus = 'verified';
          return AdminMobileShell(role: role);
        }

        // Watch the user document for the whole session. A one-shot get() left
        // KYC stale after an admin verified the account from another device.
        return StreamBuilder<Map<String, dynamic>>(
          stream: FirestoreService().getUserStream(user.uid),
          builder: (context, profileSnap) {
            if (profileSnap.hasError) {
              return Scaffold(
                backgroundColor: AppTheme.darkBg,
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load your profile: ${profileSnap.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.red),
                    ),
                  ),
                ),
              );
            }
            if (profileSnap.connectionState == ConnectionState.waiting &&
                sessionUser.uid.isEmpty) {
              return _loading;
            }

            final profile = profileSnap.data ?? const <String, dynamic>{};
            sessionUser.uid = profile['uid']?.toString() ?? user.uid;
            sessionUser.firstName =
                profile['firstName']?.toString() ?? sessionUser.firstName;
            sessionUser.lastName =
                profile['lastName']?.toString() ?? sessionUser.lastName;
            sessionUser.email =
                profile['email']?.toString() ?? user.email ?? '';
            sessionUser.phone =
                profile['phone']?.toString() ?? sessionUser.phone;
            sessionUser.licenseNumber =
                profile['licenseNumber']?.toString() ??
                sessionUser.licenseNumber;
            sessionUser.kycStatus =
                profile['kycStatus']?.toString() ?? sessionUser.kycStatus;
            sessionUser.tenantId =
                profile['tenantId']?.toString() ?? sessionUser.tenantId;

            final role = profile['role']?.toString();
            if (role == 'admin' || role == 'super_admin') {
              return AdminMobileShell(role: role!);
            }

            // The key forces descendants to rebuild when KYC changes, even
            // though the global session object is mutated in place.
            return MainNavigationScreen(
              key: ValueKey(
                '${user.uid}_${sessionUser.kycStatus}_${role ?? ''}',
              ),
            );
          },
        );
      },
    );
  }
}
