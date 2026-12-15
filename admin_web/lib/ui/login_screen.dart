import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:admin_web/core/services/demo_account_service.dart';
import 'package:admin_web/ui/admin_main_screen.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscureText = true;
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    _checkExistingSession();
  }

  /// If Firebase already has a valid signed-in admin session, skip login.
  Future<void> _checkExistingSession() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final email = user.email?.trim().toLowerCase();
      // Built-in admin accounts check
      if (email == DemoAccounts.adminEmail ||
          email == DemoAccounts.superAdminEmail) {
        _navigateToDashboard();
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final role = doc.data()?['role'] ?? '';
      final status = doc.data()?['status'] ?? 'active';
      if ((role == 'admin' || role == 'staff' || role == 'super_admin') &&
          status == 'active') {
        _navigateToDashboard();
        return;
      }
    } catch (_) {}
    // Not a valid admin — sign out
    await FirebaseAuth.instance.signOut();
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
        // Built-in accounts: sign in (creating the Auth user if needed) so
        // Firestore sees a real admin session. Without this the dashboard
        // streams are rejected with permission-denied.
        await DemoAccounts.ensureAuthUser(
          superAdmin: builtInRole == DemoAccounts.superAdminRole,
        );
        final user = FirebaseAuth.instance.currentUser;
        if (user == null || user.email?.toLowerCase() != email.toLowerCase()) {
          throw Exception(
            'This account exists in Firebase Authentication with a '
            'different password. Delete $email in Firebase Authentication '
            'and try again.',
          );
        }
      } else {
        // Real account: sign in, then confirm an admin/staff role.
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = cred.user!;
        final normalized = email.toLowerCase();
        final isBuiltInEmail =
            normalized == DemoAccounts.adminEmail ||
            normalized == DemoAccounts.superAdminEmail;
        if (!isBuiltInEmail) {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
          final role = doc.data()?['role'] ?? '';
          final status = doc.data()?['status'] ?? 'active';
          if (!((role == 'admin' || role == 'staff' || role == 'super_admin') &&
              status == 'active')) {
            await FirebaseAuth.instance.signOut();
            throw Exception('This account does not have admin access.');
          }
        }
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
    _navigateToDashboard();
  }

  void _navigateToDashboard() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const AdminMainScreen()),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F1018), Color(0xFF131526)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 950;
            return Row(
              children: [
                // ── LEFT COLUMN ──
                if (!isNarrow)
                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 100.0,
                        vertical: 80.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF6D00),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.directions_car,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'OrangeCrush',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          const Text(
                            'Your journey\nstarts ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 72,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          const Text(
                            'here.',
                            style: TextStyle(
                              color: Color(0xFFFF6D00),
                              fontSize: 72,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(height: 30),
                          const SizedBox(
                            width: 440,
                            child: Text(
                              'Access the OrangeCrush Admin Portal to manage vehicles, review bookings, and verify customers.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                                height: 1.5,
                              ),
                            ),
                          ),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),

                // ── RIGHT COLUMN ──
                Expanded(
                  flex: isNarrow ? 1 : 4,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isNarrow ? 20 : 0,
                      vertical: isNarrow ? 24 : 0,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isNarrow ? 24 : 48),
                          decoration: BoxDecoration(
                            color: const Color(0xFF191B26),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.05),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 40,
                                offset: const Offset(0, 20),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Admin Portal',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Enter your admin email and password to sign in',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 48),

                              // Username
                              const Text(
                                'USERNAME',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _emailController,
                                style: const TextStyle(color: Colors.white),
                                decoration: _inputDecoration(
                                  hint: 'admin@orangecrush.com',
                                  icon: Icons.person_outline,
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Password
                              const Text(
                                'PASSWORD',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _passwordController,
                                obscureText: _obscureText,
                                style: const TextStyle(color: Colors.white),
                                decoration:
                                    _inputDecoration(
                                      hint: '••••••••',
                                      icon: Icons.lock_outline,
                                    ).copyWith(
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscureText
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: Colors.white54,
                                          size: 20,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscureText = !_obscureText,
                                        ),
                                      ),
                                    ),
                              ),
                              const SizedBox(height: 24),

                              // Remember Me row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: Checkbox(
                                          value: _rememberMe,
                                          onChanged: (v) =>
                                              setState(() => _rememberMe = v!),
                                          activeColor: const Color(0xFFFF6D00),
                                          checkColor: Colors.white,
                                          side: const BorderSide(
                                            color: Colors.white54,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Text(
                                        'Remember me',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: () {},
                                    child: const Text(
                                      'Forgot Password?',
                                      style: TextStyle(
                                        color: Color(0xFFFF6D00),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),

                              // Sign In button
                              ElevatedButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF6D00),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 22,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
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
                                        'Login',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 32),

                              Center(
                                child: TextButton.icon(
                                  onPressed: () {},
                                  icon: const Icon(
                                    Icons.chevron_left,
                                    color: Colors.white54,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Back to homepage',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.white54, size: 20),
      hintStyle: const TextStyle(color: Colors.white24),
      filled: true,
      fillColor: const Color(0xFF222433),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.transparent),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFF6D00)),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 20),
    );
  }
}
