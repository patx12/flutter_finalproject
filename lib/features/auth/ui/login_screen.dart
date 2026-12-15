import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/demo_account_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/admin/ui/admin_mobile_shell.dart';
import 'package:orange_crush_mobile/features/auth/data/auth_repository.dart';
import 'package:orange_crush_mobile/features/auth/ui/register_screen.dart';
import 'package:orange_crush_mobile/features/auth/ui/social_auth_buttons.dart';
import 'package:orange_crush_mobile/features/auth/ui/social_auth_flow.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/main_navigation_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  AuthRepository? _authInstance;
  AuthRepository get _auth => _authInstance ??= AuthRepository();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscureText = true;
  bool _rememberMe = false;

  static const _keyRememberMe = 'remember_me';
  static const _keyEmail = 'saved_email';

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final remembered = prefs.getBool(_keyRememberMe) ?? false;
    if (remembered) {
      final savedEmail = prefs.getString(_keyEmail) ?? '';
      setState(() {
        _rememberMe = true;
        _emailController.text = savedEmail;
      });
    }
  }

  Future<void> _saveRememberedCredentials(String email) async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setBool(_keyRememberMe, true);
      await prefs.setString(_keyEmail, email);
    } else {
      await prefs.remove(_keyRememberMe);
      await prefs.remove(_keyEmail);
    }
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Please enter your email and password.'),
          backgroundColor: AppTheme.yellow,
        ),
      );
      return;
    }

    // Typed-in built-in credentials: create the Auth user if needed, but do
    // not write to Firestore. The role comes from the local credential check.
    final hardcodedRole = DemoAccounts.roleFor(email, password);
    if (hardcodedRole != null) {
      try {
        await DemoAccounts.ensureAuthUser(
          superAdmin: hardcodedRole == DemoAccounts.superAdminRole,
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ $e'), backgroundColor: AppTheme.red),
        );
        return;
      }
    }

    setState(() => _isLoading = true);
    await _saveRememberedCredentials(email);
    bool success =
        _auth.currentUser != null &&
        _auth.currentUser!.email?.toLowerCase() == email.toLowerCase();
    if (!success) {
      success = await _auth.login(email, password);
    }

    if (!mounted) return;
    if (success) {
      final profile = await _auth.fetchProfile();
      String? role = hardcodedRole;
      if (profile != null) {
        sessionUser.uid = profile['uid'] ?? '';
        sessionUser.firstName = profile['firstName'] ?? '';
        sessionUser.lastName = profile['lastName'] ?? '';
        sessionUser.email = profile['email'] ?? '';
        sessionUser.phone = profile['phone'] ?? '';
        sessionUser.licenseNumber = profile['licenseNumber'] ?? '';
        sessionUser.kycStatus = profile['kycStatus'] ?? 'unverified';
        sessionUser.tenantId = profile['tenantId'] ?? 'tenant_default';
        if (hardcodedRole == null) {
          role = profile['role']?.toString();
        }
      } else if (hardcodedRole != null) {
        sessionUser.uid = _auth.currentUser?.uid ?? '';
        sessionUser.email = email;
        sessionUser.firstName = hardcodedRole == DemoAccounts.superAdminRole
            ? 'Super'
            : 'Admin';
        sessionUser.lastName = 'User';
        sessionUser.kycStatus = 'verified';
      }
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (role == DemoAccounts.adminRole ||
          role == DemoAccounts.superAdminRole) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => AdminMobileShell(role: role ?? ''),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
        );
      }
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Invalid email or password.'),
          backgroundColor: AppTheme.red,
        ),
      );
    }
  }

  Future<void> _handleSocialSignIn(SocialProvider provider) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    final result = await _auth.signInWithProvider(provider);

    if (!mounted) return;
    if (!result.success) {
      setState(() => _isLoading = false);
      if (result.cancelled) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Sign-in failed. Please try again.'),
          backgroundColor: AppTheme.red,
        ),
      );
      return;
    }

    await navigateAfterSocialSignIn(context);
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
            if (constraints.maxWidth > 900) {
              return _buildWideLayout();
            } else {
              return _buildNarrowLayout();
            }
          },
        ),
      ),
    );
  }

  Widget _buildWideLayout() {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 100.0,
              vertical: 80.0,
            ),
            child: SingleChildScrollView(
              child: _buildLeftHero(isMobile: false, useSpacers: false),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Center(
            child: Container(
              width: 480,
              margin: const EdgeInsets.symmetric(vertical: 20),
              padding: const EdgeInsets.all(48),
              decoration: _cardDecoration(),
              child: SingleChildScrollView(child: _buildLoginForm()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout() {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildLeftHero(isMobile: true),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: _cardDecoration(),
                  child: _buildLoginForm(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeftHero({required bool isMobile, bool useSpacers = true}) {
    return Column(
      crossAxisAlignment: isMobile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisAlignment: (!isMobile && useSpacers)
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: isMobile
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Image.asset(
              'assets/icon/logo_mark.png',
              width: 40,
              height: 40,
              filterQuality: FilterQuality.high,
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
        if (!isMobile) useSpacers ? const Spacer() : const SizedBox(height: 48),
        if (isMobile) const SizedBox(height: 32),
        RichText(
          textAlign: isMobile ? TextAlign.center : TextAlign.left,
          text: TextSpan(
            style: TextStyle(
              color: Colors.white,
              fontSize: isMobile ? 48 : 72,
              height: 1.1,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
            children: const [
              TextSpan(text: 'Your journey\nstarts '),
              TextSpan(
                text: 'here.',
                style: TextStyle(color: Color(0xFFFF6D00)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            'Access the OrangeCrush Car Rentals platform to browse vehicles, manage bookings, and drive your business forward.',
            textAlign: isMobile ? TextAlign.center : TextAlign.left,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ),
        if (!isMobile) useSpacers ? const Spacer() : const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildLoginForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Welcome to OrangeCrush',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Welcome back! Sign in to your account to continue',
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 48),

        const Text(
          'EMAIL ADDRESS',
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
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(color: Colors.white),
          decoration: _inputDecoration(
            hint: 'you@example.com',
            icon: Icons.email_outlined,
          ),
        ),
        const SizedBox(height: 24),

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
                  onPressed: () => setState(() => _obscureText = !_obscureText),
                ),
              ),
        ),
        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _rememberMe,
                      onChanged: (v) => setState(() => _rememberMe = v!),
                      activeColor: const Color(0xFFFF6D00),
                      checkColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Remember Me',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text(
                'Forgot Password?',
                style: TextStyle(color: Color(0xFFFF6D00), fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),

        ElevatedButton(
          onPressed: _isLoading ? null : _handleLogin,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF6D00),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 22),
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
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
        ),
        const SizedBox(height: 32),

        SocialAuthButtons(
          enabled: !_isLoading,
          label: 'or sign up with',
          onSelected: _handleSocialSignIn,
        ),
        const SizedBox(height: 32),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "New user? ",
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RegisterScreen(),
                  ),
                );
              },
              child: const Text(
                "Register",
                style: TextStyle(
                  color: Color(0xFFFF6D00),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: const Color(0xFF191B26),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.3),
          blurRadius: 40,
          offset: const Offset(0, 20),
        ),
      ],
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
      fillColor: const Color(0xFF131422),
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
