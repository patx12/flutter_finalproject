import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/features/auth/data/auth_repository.dart';

/// Google / Facebook / Apple buttons shared by the sign-in and sign-up screens.
class SocialAuthButtons extends StatelessWidget {
  final bool enabled;
  final ValueChanged<SocialProvider> onSelected;
  final String label;

  const SocialAuthButtons({
    super.key,
    required this.onSelected,
    this.enabled = true,
    this.label = 'or continue with',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider(color: Colors.white10, thickness: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Expanded(child: Divider(color: Colors.white10, thickness: 1)),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _SocialButton(
                tooltip: 'Continue with Google',
                enabled: enabled,
                onTap: () => onSelected(SocialProvider.google),
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0xFF4285F4),
                      Color(0xFF34A853),
                      Color(0xFFFBBC05),
                      Color(0xFFEA4335),
                    ],
                  ).createShader(bounds),
                  child: const Text(
                    'G',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SocialButton(
                tooltip: 'Continue with Facebook',
                enabled: enabled,
                onTap: () => onSelected(SocialProvider.facebook),
                child: const Icon(
                  Icons.facebook,
                  color: Color(0xFF1877F2),
                  size: 28,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SocialButton(
                tooltip: 'Continue with Apple',
                enabled: enabled,
                onTap: () => onSelected(SocialProvider.apple),
                child: const Icon(Icons.apple, color: Colors.white, size: 28),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final Widget child;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  const _SocialButton({
    required this.child,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF131422),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 55,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: enabled ? child : Opacity(opacity: 0.45, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
