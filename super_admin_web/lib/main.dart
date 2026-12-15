import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:super_admin_web/core/services/demo_account_service.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';
import 'package:super_admin_web/ui/login_screen.dart';
import 'package:super_admin_web/ui/super_admin_shell.dart';
import '../firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Firebase Auth persists sessions on web. Without this check every refresh
  // drops a valid session back on the login screen.
  Widget initialScreen = const SuperAdminLoginScreen();
  final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    try {
      if (await DemoAccounts.hasSuperAdminAccess(user)) {
        initialScreen = const SuperAdminShell();
      } else {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {
      await FirebaseAuth.instance.signOut();
    }
  }

  runApp(SuperAdminApp(initialScreen: initialScreen));
}

class SuperAdminApp extends StatelessWidget {
  const SuperAdminApp({super.key, Widget? initialScreen})
    : initialScreen = initialScreen ?? const SuperAdminLoginScreen();

  final Widget initialScreen;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OrangeCrush Super Admin',
      debugShowCheckedModeBanner: false,
      theme: SuperAdminTheme.darkTheme,
      home: initialScreen,
    );
  }
}
