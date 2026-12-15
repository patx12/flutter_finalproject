import 'dart:async';

import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/services/notification_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/auth/ui/profile_screen.dart';
import 'package:orange_crush_mobile/features/bookings/ui/rentals_dashboard_screen.dart';
import 'package:orange_crush_mobile/features/cars/ui/fleet_catalog_screen.dart';
import 'package:orange_crush_mobile/features/payments/ui/transactions_tab_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => MainNavigationScreenState();
}

class MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  Timer? _holdCleanupTimer;
  StreamSubscription<List<Booking>>? _bookingSubscription;
  bool _showingFirstComeNotice = false;
  List<Booking> _latestBookings = const <Booking>[];

  final List<Widget> _screens = [
    const FleetCatalogScreen(),
    const RentalsDashboardScreen(),
    const TransactionsTabScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // WB-CUST003: a hold expires after 10 minutes even if the customer never
    // reopens the Bookings tab. Check on entry and once every minute.
    final firestoreService = FirestoreService();
    firestoreService.cleanupExpiredHolds();
    _holdCleanupTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => firestoreService.cleanupExpiredHolds(),
    );

    _listenForFirstComeNotices();
  }

  /// Watch the customer's bookings and surface a one-time explanation when a
  /// reservation was released because another customer paid first.
  Future<void> _listenForFirstComeNotices() async {
    await NotificationService.ensureLoaded();
    if (!mounted) return;

    _bookingSubscription = FirestoreService()
        .getUserBookings(sessionUser.uid)
        .listen(_handleBookingUpdates);
  }

  void _handleBookingUpdates(List<Booking> bookings) {
    _latestBookings = bookings;
    if (!mounted || _showingFirstComeNotice) return;

    Booking? notice;
    for (final booking in bookings) {
      if (NotificationService.isUnseenFirstComeCancellation(booking)) {
        notice = booking;
        break;
      }
    }
    if (notice == null) return;

    _showingFirstComeNotice = true;
    final booking = notice;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showFirstComeNotice(booking);
    });
  }

  Future<void> _showFirstComeNotice(Booking booking) async {
    if (!mounted) {
      _showingFirstComeNotice = false;
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.dialog,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.line),
        ),
        title: const Row(
          children: [
            Icon(Icons.timer_outlined, color: AppTheme.orange, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'First Come, First Serve',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Another customer completed payment first for '
              '${booking.vehicle.name} on these dates, so your reservation '
              'was released.',
              style: const TextStyle(color: AppTheme.text, height: 1.45),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.orange.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppTheme.orangeLight,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You were not charged. Pick another vehicle or different dates to book again.',
                      style: const TextStyle(
                        color: AppTheme.orangeLight,
                        fontSize: 12,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.orange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Got it',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    await NotificationService.markSeen(booking.id);
    _showingFirstComeNotice = false;

    // If more than one reservation was released, show the next notice.
    if (mounted) {
      _handleBookingUpdates(_latestBookings);
    }
  }

  @override
  void dispose() {
    _bookingSubscription?.cancel();
    _holdCleanupTimer?.cancel();
    super.dispose();
  }

  void setIndex(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 900) {
          return _buildWideLayout();
        } else {
          return _buildNarrowLayout();
        }
      },
    );
  }

  Widget _buildWideLayout() {
    return Scaffold(
      backgroundColor: AppTheme.dark,
      body: Row(
        children: [
          // Desktop Sidebar
          Container(
            width: 280,
            color: const Color(0xFF131525),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 48),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.orange,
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
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                Expanded(
                  child: ListView(
                    children: [
                      _buildSidebarItem(0, Icons.home_rounded, 'Home / Fleet'),
                      _buildSidebarItem(1, Icons.receipt_long, 'Bookings'),
                      _buildSidebarItem(
                        2,
                        Icons.account_balance_wallet_rounded,
                        'Payments',
                      ),
                      _buildSidebarItem(3, Icons.person, 'Profile'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Main content area
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: _screens[_currentIndex],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(int index, IconData icon, String label) {
    bool isSelected = _currentIndex == index;
    return InkWell(
      onTap: () => setIndex(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: isSelected ? AppTheme.orange : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? AppTheme.orange : AppTheme.muted,
              size: 22,
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.muted,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNarrowLayout() {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppTheme.orange,
        unselectedItemColor: AppTheme.muted,
        backgroundColor: AppTheme.dark,
        elevation: 16,
        type: BottomNavigationBarType.fixed,
        onTap: setIndex,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Payments',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
