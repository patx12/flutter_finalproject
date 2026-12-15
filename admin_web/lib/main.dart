import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/ui/login_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OrangeCrush Admin',
      theme: AdminTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: const AdminLoginScreen(),
    );
  }
}
