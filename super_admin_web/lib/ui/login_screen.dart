import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:super_admin_web/core/services/demo_account_service.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';
import 'package:super_admin_web/ui/super_admin_shell.dart';

class SuperAdminLoginScreen extends StatefulWidget {
  const SuperAdminLoginScreen({super.key});

  @override
  State<SuperAdminLoginScreen> createState() => _SuperAdminLoginScreenState();
}

class _SuperAdminLoginScreenState extends State<SuperAdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscureText = true;

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: SuperAdminTheme.red),
    );
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('⚠️ Please enter your email and password.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final builtInRole = DemoAccounts.roleFor(email, password);
      if (builtInRole != null) {
        // Built-in account: sign in (creating the Auth user if needed) so
        // Firestore sees a real session. Without this the dashboard
        // streams are rejected with permission-denied.
        await DemoAccounts.ensureAuthUser(
          superAdmin: builtInRole == DemoAccounts.superAdminRole,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null || !(await DemoAccounts.hasSuperAdminAccess(user))) {
        await FirebaseAuth.instance.signOut();
        throw Exception('This account does not have super admin access.');
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('❌ ${e.message ?? 'Invalid email or password.'}');
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('❌ ${e.toString().replaceFirst('Exception: ', '')}');
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const SuperAdminShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [SuperAdminTheme.darkBg, Color(0xFF141024)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: SuperAdminTheme.darkCard,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: SuperAdminTheme.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SuperAdminTheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings,
                        color: SuperAdminTheme.accent,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'SUPER ADMIN',
                      style: TextStyle(
                        color: SuperAdminTheme.text,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter your super admin email and password to sign in',
                      style: TextStyle(
                        color: SuperAdminTheme.muted,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 40),
                    TextField(
                      controller: _emailController,
                      style: const TextStyle(color: SuperAdminTheme.text),
                      decoration: _inputDecoration(
                        'Email',
                        Icons.person_outline,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscureText,
                      style: const TextStyle(color: SuperAdminTheme.text),
                      decoration:
                          _inputDecoration(
                            'Password',
                            Icons.lock_outline,
                          ).copyWith(
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureText
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: SuperAdminTheme.muted,
                              ),
                              onPressed: () =>
                                  setState(() => _obscureText = !_obscureText),
                            ),
                          ),
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SuperAdminTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'SIGN IN',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: SuperAdminTheme.muted),
      prefixIcon: Icon(icon, color: SuperAdminTheme.muted, size: 20),
      filled: true,
      fillColor: SuperAdminTheme.darkBg,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SuperAdminTheme.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SuperAdminTheme.accent),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
    );
  }
}
