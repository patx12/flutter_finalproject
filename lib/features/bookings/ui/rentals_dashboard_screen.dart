import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/main_navigation_screen.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/tracking_milestone_screen.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/utils/booking_cancellation.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/bookings/ui/cancel_booking_dialog.dart';

class RentalsDashboardScreen extends StatefulWidget {
  const RentalsDashboardScreen({super.key});

  @override
  State<RentalsDashboardScreen> createState() => _RentalsDashboardScreenState();
}

class _RentalsDashboardScreenState extends State<RentalsDashboardScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String _selectedTab = 'Upcoming';
  String? _cancellingId;
  final List<String> _tabs = [
    'Upcoming',
    'Ongoing',
    'Past Rentals',
    'Cancelled',
    'No Show',
  ];

  @override
  void initState() {
    super.initState();
    // Proactively cancel any expired holds as soon as the screen opens
    _firestoreService.cleanupExpiredHolds();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text(
          'My Bookings',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 50,
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppTheme.line, width: 1),
              ),
            ),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _tabs.length,
              itemBuilder: (context, index) {
                final tab = _tabs[index];
                final isSelected = tab == _selectedTab;
                return GestureDetector(
                  onTap: () => setState(() => _selectedTab = tab),
                  child: Container(
                    margin: const EdgeInsets.only(right: 24),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isSelected
                              ? AppTheme.orange
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Text(
                      tab,
                      style: TextStyle(
                        color: isSelected
                            ? AppTheme.orangeLight
                            : AppTheme.muted,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Booking>>(
              stream: _firestoreService.getUserBookings(sessionUser.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.orange),
                  );
                }

                final allBookings = snapshot.data ?? [];
                final filteredBookings = allBookings.where((booking) {
                  final status = booking.status.toLowerCase();
                  switch (_selectedTab) {
                    case 'Upcoming':
                      return status == 'awaiting_approval' ||
                          status == 'pending_payment' ||
                          status == 'awaiting_verification' ||
                          status == 'awaiting_payment_verification' ||
                          status == 'partial_paid' ||
                          status == 'fully_paid' ||
                          status == 'confirmed' ||
                          status == 'ready_for_release';
                    case 'Ongoing':
                      return status == 'ongoing';
                    case 'Past Rentals':
                      return status == 'completed';
                    case 'Cancelled':
                      return status == 'cancelled' || status == 'rejected';
                    case 'No Show':
                      return status == 'no_show';
                    default:
                      return false;
                  }
                }).toList();

                if (filteredBookings.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.15,
                      ),
                      Center(
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppTheme.darkCard,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            size: 40,
                            color: AppTheme.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          'No ${_selectedTab.toLowerCase()} bookings found.',
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            context
                                .findAncestorStateOfType<
                                  MainNavigationScreenState
                                >()
                                ?.setIndex(1);
                          },
                          child: const Text(
                            'Browse available vehicles →',
                            style: TextStyle(
                              color: AppTheme.orangeLight,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  itemCount: filteredBookings.length,
                  itemBuilder: (context, index) {
                    final booking = filteredBookings[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Vehicle Photo
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: _buildSmartImage(
                                booking.vehicle.imageUrl,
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
                                        '${booking.vehicle.brand} ${booking.vehicle.name}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${booking.pickupDate.month}/${booking.pickupDate.day} → ${booking.returnDate.month}/${booking.returnDate.day}',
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
                                Flexible(
                                  child: _buildStatusBadge(booking.status),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'TOTAL OUTSTANDING',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.muted,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '₱${booking.outstandingBalance.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.red,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (booking.status == 'pending_payment') ...[
                                  const SizedBox(width: 8),
                                  Builder(
                                    builder: (context) {
                                      final createdAt = booking.timestamp;
                                      if (createdAt == null) {
                                        return const SizedBox.shrink();
                                      }
                                      final elapsed = DateTime.now()
                                          .difference(createdAt)
                                          .inMinutes;
                                      final remaining = (10 - elapsed).clamp(
                                        0,
                                        10,
                                      );
                                      final isUrgent = remaining <= 3;
                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          const Text(
                                            'PAY WITHIN',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppTheme.muted,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.timer_outlined,
                                                size: 14,
                                                color: isUrgent
                                                    ? AppTheme.red
                                                    : AppTheme.yellow,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '$remaining min${remaining == 1 ? '' : 's'}',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: isUrgent
                                                      ? AppTheme.red
                                                      : AppTheme.yellow,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                            const Divider(height: 32, color: AppTheme.line),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        TrackingMilestoneScreen(
                                          booking: booking,
                                        ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.location_searching_sharp,
                                size: 16,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.darkCard,
                                side: const BorderSide(color: AppTheme.line),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              label: const Text(
                                'Track Live Status & Pay →',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (BookingCancellation.canCancel(
                              booking.status,
                            )) ...[
                              const SizedBox(height: 4),
                              TextButton.icon(
                                onPressed: _cancellingId == booking.id
                                    ? null
                                    : () => _cancelBooking(booking),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                    horizontal: 8,
                                  ),
                                ),
                                icon: _cancellingId == booking.id
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppTheme.red,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: AppTheme.red,
                                      ),
                                label: Text(
                                  _cancellingId == booking.id
                                      ? 'Cancelling...'
                                      : 'Cancel booking',
                                  style: const TextStyle(
                                    color: AppTheme.red,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelBooking(Booking booking) async {
    await cancelBookingAsCustomer(
      context,
      service: _firestoreService,
      booking: booking,
      onBusyChanged: (busy) {
        if (!mounted) return;
        setState(() => _cancellingId = busy ? booking.id : null);
      },
    );
  }

  Widget _buildSmartImage(String url, {double height = 140}) {
    if (url.isEmpty) {
      return Container(
        color: AppTheme.darkCard,
        height: height,
        width: double.infinity,
        child: const Icon(
          Icons.directions_car,
          color: AppTheme.muted,
          size: 40,
        ),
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
          errorBuilder: (_, _, _) => Container(
            color: AppTheme.darkCard,
            height: height,
            child: const Icon(
              Icons.broken_image_outlined,
              color: AppTheme.muted,
            ),
          ),
        );
      } catch (_) {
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
      errorBuilder: (_, _, _) => Container(
        color: AppTheme.darkCard,
        height: height,
        child: const Icon(Icons.broken_image_outlined, color: AppTheme.muted),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    switch (status) {
      case 'awaiting_approval':
        bg = Colors.blue.withValues(alpha: 0.08);
        fg = Colors.blue;
        break;
      case 'pending_payment':
        bg = AppTheme.yellow.withValues(alpha: 0.08);
        fg = AppTheme.yellow;
        break;
      case 'awaiting_payment_verification':
        bg = Colors.cyan.withValues(alpha: 0.08);
        fg = Colors.cyan;
        break;
      case 'awaiting_verification':
        bg = Colors.purple.withValues(alpha: 0.08);
        fg = Colors.purpleAccent;
        break;
      case 'partial_paid':
        bg = Colors.orange.withValues(alpha: 0.08);
        fg = Colors.orange;
        break;
      case 'fully_paid':
      case 'confirmed':
      case 'ready_for_release':
        bg = AppTheme.green.withValues(alpha: 0.08);
        fg = AppTheme.green;
        break;
      case 'ongoing':
        bg = AppTheme.orange.withValues(alpha: 0.08);
        fg = AppTheme.orangeLight;
        break;
      case 'completed':
        bg = AppTheme.muted.withValues(alpha: 0.08);
        fg = AppTheme.text;
        break;
      case 'cancelled':
      case 'rejected':
        bg = AppTheme.red.withValues(alpha: 0.08);
        fg = AppTheme.red;
        break;
      case 'no_show':
        bg = Colors.redAccent.withValues(alpha: 0.08);
        fg = Colors.redAccent;
        break;
      default:
        bg = AppTheme.line;
        fg = AppTheme.text;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 10),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
