import 'package:flutter/material.dart';
import 'package:admin_web/ui/inventory/inventory_screen.dart';
import 'package:admin_web/ui/bookings/bookings_screen.dart';
import 'package:admin_web/ui/payments/payments_audit_screen.dart';
import 'package:admin_web/ui/audit/activity_logs_screen.dart';
import 'package:admin_web/ui/settings/terms_editor_screen.dart';
import 'package:admin_web/ui/dashboard/dashboard_screen.dart';
import 'package:admin_web/ui/users/user_management_screen.dart';
import 'package:admin_web/core/services/firestore_service.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  int _selectedIndex = 0;

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Dashboard', 'icon': Icons.dashboard_outlined},
    {'title': 'Bookings', 'icon': Icons.receipt_long_outlined},
    {'title': 'Payments', 'icon': Icons.payments_outlined},
    {'title': 'Inventory', 'icon': Icons.directions_car_outlined},
    {'title': 'Users', 'icon': Icons.people_outline},
    {'title': 'Audit Logs', 'icon': Icons.list_alt_outlined},
    {'title': 'Settings', 'icon': Icons.settings_outlined},
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 900;
        if (isNarrow) {
          return _buildNarrowLayout();
        } else {
          return _buildWideLayout();
        }
      },
    );
  }

  // ── DESKTOP / WIDE VIEW (Persistent Sidebar) ──
  Widget _buildWideLayout() {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1018),
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 260,
            color: const Color(0xFF131525),
            child: _buildSidebarContent(isDrawer: false),
          ),
          // Content
          Expanded(
            child: Column(
              children: [
                _buildTopBar(isNarrow: false),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                    child: _buildContent(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── MOBILE / NARROW VIEW (Collapsible Drawer - BB-ADMIN007) ──
  Widget _buildNarrowLayout() {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1018),
      appBar: AppBar(
        backgroundColor: const Color(0xFF131525),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'OrangeCrush',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
            ),
            Text(
              _navItems[_selectedIndex]['title'],
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF131525),
        child: SafeArea(child: _buildSidebarContent(isDrawer: true)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildTopBar({required bool isNarrow}) {
    return Container(
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        children: [
          // Wireframe VI-5: the product name is the page heading, with the
          // active module shown directly below it.
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OrangeCrush',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _navItems[_selectedIndex]['title'],
                style: const TextStyle(
                  color: Color(0xFF888888),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6D00).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'ADMIN PORTAL',
              style: TextStyle(
                color: Color(0xFFFF6D00),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarContent({required bool isDrawer}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wireframe VI-5: a boxed logo sits at the top of the sidebar.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Container(
            height: 64,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF6D00),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.directions_car,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'OrangeCrush',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      letterSpacing: -0.2,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(color: Colors.white10, height: 1),
        const SizedBox(height: 16),

        // Navigation Menu (Wireframe: Dashboard, Bookings, Payments, Inventory, Users, Audit Logs, Settings)
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: _navItems.length,
            itemBuilder: (context, index) {
              final item = _navItems[index];
              final isSelected = _selectedIndex == index;

              return InkWell(
                onTap: () {
                  setState(() => _selectedIndex = index);
                  if (isDrawer) {
                    Navigator.pop(context); // close drawer on mobile
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFFF6D00).withValues(alpha: 0.12)
                        : Colors.transparent,
                    border: Border(
                      left: BorderSide(
                        color: isSelected
                            ? const Color(0xFFFF6D00)
                            : Colors.transparent,
                        width: 4,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item['icon'],
                        color: isSelected
                            ? const Color(0xFFFF6D00)
                            : Colors.white54,
                        size: 20,
                      ),
                      const SizedBox(width: 14),
                      Text(
                        item['title'],
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      if (item['title'] == 'Users')
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: FirestoreService().getUserStream(),
                          builder: (context, snapshot) {
                            final users = snapshot.data ?? [];
                            final pending = users
                                .where((u) => u['kycStatus'] == 'pending')
                                .length;
                            if (pending == 0) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF6D00),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$pending',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                      if (item['title'] == 'Payments')
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: FirestoreService().getBookingStream(),
                          builder: (context, snapshot) {
                            final bookings = snapshot.data ?? [];
                            final pending = bookings.where((b) {
                              final s = b['status']?.toString();
                              return s == 'awaiting_approval' ||
                                  s == 'awaiting_payment_verification';
                            }).length;
                            if (pending == 0) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF6D00),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$pending',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // User / Sign Out Footer
        const Divider(color: Colors.white10, height: 1),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFFF6D00),
                radius: 16,
                child: Text(
                  'A',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Administrator',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'admin@orangecrush.com',
                      style: TextStyle(color: Colors.white38, fontSize: 10),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white54, size: 18),
                tooltip: 'Log out',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const BookingsScreen();
      case 2:
        return const PaymentsAuditScreen();
      case 3:
        return const InventoryScreen();
      case 4:
        return const UserManagementScreen();
      case 5:
        return const ActivityLogsScreen();
      case 6:
        return const TermsEditorScreen();
      default:
        return const DashboardScreen();
    }
  }
}
