import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/demo_account_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/auth/ui/login_screen.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/main_navigation_screen.dart';

/// A lightweight admin console for the phone app.
/// Opens when the signed-in user has the `admin` or `super_admin` role.
class AdminMobileShell extends StatefulWidget {
  final String role;

  const AdminMobileShell({super.key, required this.role});

  @override
  State<AdminMobileShell> createState() => _AdminMobileShellState();
}

class _AdminMobileShellState extends State<AdminMobileShell> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _creating = false;

  bool get _isSuperAdmin => widget.role == DemoAccounts.superAdminRole;

  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.red : AppTheme.green,
      ),
    );
  }

  Future<void> _createAdmin() async {
    if (_firstName.text.trim().isEmpty ||
        _lastName.text.trim().isEmpty ||
        _email.text.trim().isEmpty ||
        _password.text.isEmpty) {
      _showMessage('⚠️ All fields are required.');
      return;
    }
    if (_password.text.length < 6) {
      _showMessage('⚠️ Password must be at least 6 characters.');
      return;
    }

    setState(() => _creating = true);
    try {
      await DemoAccounts.createAdminAccount(
        email: _email.text.trim(),
        password: _password.text,
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
      );
      if (!mounted) return;
      _firstName.clear();
      _lastName.clear();
      _email.clear();
      _password.clear();
      _showMessage('✅ Admin account created.', isError: false);
    } on FirebaseAuthException catch (e) {
      _showMessage('❌ ${e.message ?? 'Could not create admin account.'}');
    } catch (e) {
      _showMessage('❌ $e');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    sessionUser = UserProfile();
    userBookings = [];
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isSuperAdmin ? 'Super Admin Console' : 'Admin Console',
          style: const TextStyle(fontWeight: FontWeight.w900),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.directions_car_outlined),
            tooltip: 'View Customer Fleet',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MainNavigationScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: _logout,
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildRoleCard(),
              const SizedBox(height: 16),
              _buildStats(),
              const SizedBox(height: 24),
              const Text(
                'FLEET INVENTORY',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDim,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              _buildVehiclesList(),
              const SizedBox(height: 24),
              const Text(
                'PENDING KYC VERIFICATIONS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDim,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              _buildPendingKyc(),
              const SizedBox(height: 24),
              const Text(
                'RECENT BOOKINGS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDim,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              _buildBookings(),
              if (_isSuperAdmin) ...[
                const SizedBox(height: 24),
                _buildCreateAdminForm(),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.orange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.admin_panel_settings,
              color: AppTheme.orange,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.role == 'super_admin' ? 'SUPER ADMIN' : 'ADMIN',
                  style: const TextStyle(
                    color: AppTheme.orangeLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  FirebaseAuth.instance.currentUser?.email ?? '',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('vehicles').snapshots(),
      builder: (context, vehicleSnapshot) {
        return StreamBuilder<QuerySnapshot>(
          stream: _db.collection('bookings').snapshots(),
          builder: (context, bookingSnapshot) {
            return StreamBuilder<QuerySnapshot>(
              stream: _db.collection('users').snapshots(),
              builder: (context, userSnapshot) {
                final vehicleCount = vehicleSnapshot.data?.docs.length ?? 0;
                final bookingCount = bookingSnapshot.data?.docs.length ?? 0;
                final users = userSnapshot.data?.docs ?? const [];
                final pendingKyc = users
                    .where(
                      (doc) => (doc.data() as Map)['kycStatus'] == 'pending',
                    )
                    .length;

                return Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        'CARS',
                        '$vehicleCount',
                        Icons.directions_car,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statCard(
                        'BOOKINGS',
                        '$bookingCount',
                        Icons.receipt_long,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statCard(
                        'PENDING KYC',
                        '$pendingKyc',
                        Icons.verified_user,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _statCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.orange, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppTheme.text,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9, color: AppTheme.muted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildPendingKyc() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('users')
          .where('kycStatus', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Could not load KYC requests.',
            style: TextStyle(color: AppTheme.muted),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return const Text(
            'No pending KYC requests.',
            style: TextStyle(color: AppTheme.muted),
          );
        }
        return Column(
          children: docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data() as Map);
            final fullName =
                '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'.trim();
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    fullName.isEmpty
                        ? (data['email']?.toString() ?? 'Customer')
                        : fullName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.text,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${data['email'] ?? ''}  •  ${data['licenseNumber'] ?? 'No license #'}',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _updateKycStatus(doc.id, 'verified'),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('APPROVE'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _updateKycStatus(doc.id, 'rejected'),
                          icon: const Icon(Icons.close, size: 16),
                          label: const Text('REJECT'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.red,
                            side: const BorderSide(color: AppTheme.red),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Future<void> _updateKycStatus(String userId, String status) async {
    try {
      await _db.collection('users').doc(userId).update({
        'kycStatus': status,
        'kycReviewedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _showMessage(
        status == 'verified' ? '✅ Customer verified.' : 'KYC request rejected.',
        isError: false,
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not update KYC right now. Please try again.');
    }
  }

  Widget _buildBookings() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('bookings')
          .orderBy('timestamp', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Could not load bookings.',
            style: TextStyle(color: AppTheme.muted),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return const Text(
            'No bookings yet.',
            style: TextStyle(color: AppTheme.muted),
          );
        }
        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                data['customerName']?.toString() ?? 'Customer',
                style: const TextStyle(fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${data['vehicleName'] ?? 'Vehicle'}  •  ${data['status'] ?? ''}',
                style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildCreateAdminForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'CREATE ADMIN ACCOUNT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppTheme.orangeLight,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _field('First name', _firstName)),
              const SizedBox(width: 12),
              Expanded(child: _field('Last name', _lastName)),
            ],
          ),
          const SizedBox(height: 12),
          _field('Email', _email, keyboard: TextInputType.emailAddress),
          const SizedBox(height: 12),
          _field('Password (6+)', _password, obscure: true),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _creating ? null : _createAdmin,
            icon: _creating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.person_add, size: 18),
            label: const Text('CREATE ADMIN'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    String hint,
    TextEditingController controller, {
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      style: const TextStyle(color: AppTheme.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.muted),
        filled: true,
        fillColor: AppTheme.dark,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.orange),
        ),
      ),
    );
  }

  Widget _buildVehiclesList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('vehicles').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppTheme.orange,
              strokeWidth: 2,
            ),
          );
        }
        if (snapshot.hasError) {
          return const Text(
            'Could not load vehicles.',
            style: TextStyle(color: AppTheme.muted),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return const Text(
            'No vehicles found in fleet.',
            style: TextStyle(color: AppTheme.muted),
          );
        }

        return Column(
          children: docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data() as Map);
            final name = data['name']?.toString() ?? 'Vehicle';
            final brand = data['brand']?.toString() ?? '';
            final type = data['type']?.toString() ?? 'Sedan';
            final price = (data['pricePerDay'] ?? 0).toDouble();
            final status = (data['status']?.toString() ?? 'available')
                .toLowerCase();
            final imageUrl = data['imageUrl']?.toString() ?? '';

            Color statusColor;
            String statusText;
            switch (status) {
              case 'rented':
                statusColor = Colors.blueAccent;
                statusText = 'RENTED';
                break;
              case 'maintenance':
                statusColor = AppTheme.orangeLight;
                statusText = 'MAINTENANCE';
                break;
              case 'retired':
                statusColor = Colors.grey;
                statusText = 'RETIRED';
                break;
              default:
                statusColor = AppTheme.green;
                statusText = 'AVAILABLE';
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  // Vehicle Thumbnail
                  Container(
                    width: 64,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.dark,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildThumb(imageUrl),
                  ),
                  const SizedBox(width: 12),
                  // Vehicle Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$brand $name',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$type • ₱${price.toStringAsFixed(0)}/day',
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Status badge + toggle menu
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert,
                      color: AppTheme.muted,
                      size: 18,
                    ),
                    color: AppTheme.darkCard,
                    onSelected: (newStatus) async {
                      await _db.collection('vehicles').doc(doc.id).update({
                        'status': newStatus,
                      });
                      if (!mounted) return;
                      _showMessage(
                        'Updated status to $newStatus',
                        isError: false,
                      );
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'available',
                        child: Text(
                          'Set Available',
                          style: TextStyle(color: AppTheme.green),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'maintenance',
                        child: Text(
                          'Set Maintenance',
                          style: TextStyle(color: AppTheme.orangeLight),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'rented',
                        child: Text(
                          'Set Rented',
                          style: TextStyle(color: Colors.blueAccent),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'retired',
                        child: Text(
                          'Set Retired',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildThumb(String url) {
    if (url.isEmpty) {
      return const Icon(Icons.directions_car, color: Colors.white24, size: 24);
    }
    if (url.startsWith('data:image')) {
      try {
        final base64String = url.split(',').last;
        return Image.memory(
          base64Decode(base64String),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.directions_car, color: Colors.white24, size: 24),
        );
      } catch (_) {
        return const Icon(
          Icons.directions_car,
          color: Colors.white24,
          size: 24,
        );
      }
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.directions_car, color: Colors.white24, size: 24),
    );
  }
}
