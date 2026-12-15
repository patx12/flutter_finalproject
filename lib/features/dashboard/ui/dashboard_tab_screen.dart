import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/tracking_milestone_screen.dart';
import 'package:orange_crush_mobile/features/cars/ui/vehicle_detail_screen.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

class DashboardTabScreen extends StatefulWidget {
  const DashboardTabScreen({super.key});

  @override
  State<DashboardTabScreen> createState() => _DashboardTabScreenState();
}

class _DashboardTabScreenState extends State<DashboardTabScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    // Run on app open — cancels any holds older than 10 minutes automatically
    _firestoreService.cleanupExpiredHolds();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'OrangeCrush Hub',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<List<Booking>>(
        stream: _firestoreService.getUserBookings(sessionUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.orange),
            );
          }

          final allBookings = snapshot.data ?? [];

          // Calculate Stats from real data
          final activeRentals = allBookings
              .where((b) => b.status == 'ongoing')
              .length;
          final pendingApprovals = allBookings
              .where(
                (b) =>
                    b.status == 'pending_payment' ||
                    b.status == 'awaiting_payment_verification' ||
                    b.status == 'confirmed' ||
                    b.status == 'ready_for_release',
              )
              .length;
          final totalBookings = allBookings.length;
          final totalSpent = allBookings.fold<double>(
            0,
            (sum, b) => sum + b.paidAmount,
          );

          // Get 3 most recent bookings
          final recentBookings =
              (allBookings
                    ..sort((a, b) => b.pickupDate.compareTo(a.pickupDate)))
                  .take(3)
                  .toList();

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {}); // StreamBuilder will rebuild
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero Welcome Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.orange, AppTheme.orangeLight],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.orange.withValues(alpha: 0.24),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, ${sessionUser.firstName}!',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          sessionUser.kycStatus == 'verified'
                              ? '✅ Verified Driver Profile'
                              : '⚠️ Complete your KYC verification under the Profile tab.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Featured Upcoming Booking / Active Rental
                  if (allBookings.any(
                    (b) =>
                        b.status != 'completed' &&
                        b.status != 'cancelled' &&
                        b.status != 'rejected',
                  )) ...[
                    Builder(
                      builder: (context) {
                        final activeBooking = allBookings.firstWhere(
                          (b) =>
                              b.status != 'completed' &&
                              b.status != 'cancelled' &&
                              b.status != 'rejected',
                        );
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TrackingMilestoneScreen(
                                  booking: activeBooking,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.darkCard,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'YOUR UPCOMING ADVENTURE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textDim,
                                    letterSpacing: 1,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: _buildSmartImage(
                                    activeBooking.vehicle.imageUrl,
                                    height: 160,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            activeBooking.vehicle.name,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            'Pick-up: ${activeBooking.pickupDate.month}/${activeBooking.pickupDate.day}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.muted,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.orange.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'TRACK',
                                        style: TextStyle(
                                          color: AppTheme.orange,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Stats Grid
                  const Text(
                    'OPERATIONAL SUMMARY',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDim,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth >= 720
                          ? 4
                          : (constraints.maxWidth >= 520 ? 3 : 2);
                      return GridView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 116,
                        ),
                        children: [
                          _buildStatCard(
                            'Active Rentals',
                            '$activeRentals',
                            Icons.vpn_key_rounded,
                            AppTheme.orange,
                          ),
                          _buildStatCard(
                            'Pending Verification',
                            '$pendingApprovals',
                            Icons.hourglass_top_rounded,
                            AppTheme.yellow,
                          ),
                          _buildStatCard(
                            'Total Bookings',
                            '$totalBookings',
                            Icons.history_rounded,
                            Colors.blue,
                          ),
                          _buildStatCard(
                            'Total Spent',
                            '₱${totalSpent.toStringAsFixed(0)}',
                            Icons.payment_rounded,
                            AppTheme.green,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Recommended Vehicles (from Firestore)
                  const Text(
                    'RECOMMENDED FLEET',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDim,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 180,
                    child: StreamBuilder<List<Vehicle>>(
                      stream: _firestoreService.getVehicles(),
                      builder: (context, vSnapshot) {
                        if (vSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.orange,
                            ),
                          );
                        }

                        final liveVehicles = vSnapshot.data ?? [];
                        if (liveVehicles.isEmpty) {
                          return const Center(
                            child: Text(
                              'Check back later for new arrivals!',
                              style: TextStyle(
                                color: AppTheme.muted,
                                fontSize: 12,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: liveVehicles.length > 5
                              ? 5
                              : liveVehicles.length,
                          itemBuilder: (context, index) {
                            final vehicle = liveVehicles[index];
                            return Container(
                              width: 220,
                              margin: const EdgeInsets.only(right: 14),
                              child: Card(
                                margin: EdgeInsets.zero,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            VehicleDetailScreen(
                                              vehicle: vehicle,
                                            ),
                                      ),
                                    );
                                  },
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      ClipRRect(
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(16),
                                            ),
                                        child: _buildSmartImage(
                                          vehicle.imageUrl,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(10.0),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                vehicle.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              '₱${vehicle.pricePerDay.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                color: AppTheme.orangeLight,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Recent Bookings Section
                  if (recentBookings.isNotEmpty) ...[
                    const Text(
                      'RECENT RESERVATIONS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDim,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recentBookings.length,
                      itemBuilder: (context, index) {
                        final booking = recentBookings[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                width: 60,
                                height: 45,
                                child: _buildSmartImage(
                                  booking.vehicle.imageUrl,
                                  height: 45,
                                ),
                              ),
                            ),
                            title: Text(
                              booking.vehicle.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              'Rent: ${booking.pickupDate.month}/${booking.pickupDate.day} - ${booking.returnDate.month}/${booking.returnDate.day}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.muted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(
                              Icons.arrow_forward_ios,
                              size: 12,
                              color: AppTheme.muted,
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      TrackingMilestoneScreen(booking: booking),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSmartImage(String url, {double height = 110}) {
    if (url.isEmpty) {
      return Container(
        color: AppTheme.darkCard,
        height: height,
        child: const Icon(Icons.image_not_supported, color: AppTheme.muted),
      );
    }

    if (url.startsWith('data:image')) {
      try {
        final base64Part = url.contains(',') ? url.split(',').last : url;
        return Image.memory(
          base64Decode(base64Part),
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: AppTheme.darkCard,
            height: height,
            child: const Icon(
              Icons.broken_image_outlined,
              color: AppTheme.muted,
            ),
          ),
        );
      } catch (e) {
        return Container(
          color: AppTheme.darkCard,
          height: height,
          child: const Icon(Icons.broken_image_outlined, color: AppTheme.muted),
        );
      }
    }

    return Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: AppTheme.darkCard,
          height: height,
          child: Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                  : null,
              color: AppTheme.orange.withValues(alpha: 0.3),
              strokeWidth: 2,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => Container(
        color: AppTheme.darkCard,
        height: height,
        child: const Icon(Icons.broken_image_outlined, color: AppTheme.muted),
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.text,
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
