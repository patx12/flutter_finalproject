import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/features/admin/ui/admin_mobile_shell.dart';
import 'package:orange_crush_mobile/features/auth/data/auth_repository.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/main_navigation_screen.dart';

/// Copies the authenticated profile into the in-memory session and opens the
/// correct home screen (admin console or customer dashboard).
Future<void> navigateAfterSocialSignIn(BuildContext context) async {
  final repository = AuthRepository();
  final profile = await repository.fetchProfile();
  final authUser = repository.currentUser;

  String? role;

  if (profile != null) {
    sessionUser.uid =
        profile['uid']?.toString() ?? authUser?.uid ?? sessionUser.uid;
    sessionUser.firstName =
        profile['firstName']?.toString() ?? sessionUser.firstName;
    sessionUser.lastName =
        profile['lastName']?.toString() ?? sessionUser.lastName;
    sessionUser.email =
        profile['email']?.toString() ?? authUser?.email ?? sessionUser.email;
    sessionUser.phone = profile['phone']?.toString() ?? sessionUser.phone;
    sessionUser.licenseNumber =
        profile['licenseNumber']?.toString() ?? sessionUser.licenseNumber;
    sessionUser.kycStatus =
        profile['kycStatus']?.toString() ?? sessionUser.kycStatus;
    sessionUser.tenantId =
        profile['tenantId']?.toString() ?? sessionUser.tenantId;
    role = profile['role']?.toString();
  } else if (authUser != null) {
    sessionUser.uid = authUser.uid;
    sessionUser.email = authUser.email ?? '';
    final parts = (authUser.displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) {
      sessionUser.firstName = parts.first;
      sessionUser.lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    }
  }

  if (!context.mounted) return;

  final Widget destination = (role == 'admin' || role == 'super_admin')
      ? AdminMobileShell(role: role!)
      : const MainNavigationScreen();

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (context) => destination),
    (route) => false,
  );
}
