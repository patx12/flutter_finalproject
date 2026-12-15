import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/services/notification_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

class NotificationsTabScreen extends StatefulWidget {
  const NotificationsTabScreen({super.key});

  @override
  State<NotificationsTabScreen> createState() => _NotificationsTabScreenState();
}

class _NotificationsTabScreenState extends State<NotificationsTabScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.dark,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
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
              itemCount: ['All', 'Cancelled', 'System'].length,
              itemBuilder: (context, index) {
                final tab = ['All', 'Cancelled', 'System'][index];
                final isSelected = tab == _selectedFilter;
                return GestureDetector(
                  onTap: () => setState(() => _selectedFilter = tab),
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
              stream: FirestoreService().getUserBookings(sessionUser.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.orange),
                  );
                }

                final bookings = snapshot.data ?? [];
                var notifications = bookings
                    .where(
                      (b) => [
                        'cancelled',
                        'rejected',
                        'no_show',
                      ].contains(b.status.toLowerCase()),
                    )
                    .toList();

                if (_selectedFilter == 'Cancelled') {
                  notifications = notifications
                      .where((b) => b.status.toLowerCase() == 'cancelled')
                      .toList();
                } else if (_selectedFilter == 'System') {
                  notifications = notifications
                      .where((b) => b.status.toLowerCase() != 'cancelled')
                      .toList();
                }

                if (notifications.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          size: 64,
                          color: AppTheme.muted.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No new notifications',
                          style: TextStyle(color: AppTheme.muted, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final b = notifications[index];
                    final isFirstCome =
                        NotificationService.isFirstComeCancellation(b);
                    final isSelfCancelled =
                        NotificationService.isCustomerCancellation(b);
                    final accent = isFirstCome
                        ? AppTheme.orange
                        : (isSelfCancelled ? AppTheme.muted : AppTheme.red);
                    final vehicleName = b.vehicle.name.isNotEmpty
                        ? b.vehicle.name
                        : 'your vehicle';
                    final shortId = b.id.length > 6
                        ? b.id.substring(0, 6)
                        : b.id;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.dialog,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isFirstCome
                                  ? Icons.timer_outlined
                                  : (isSelfCancelled
                                        ? Icons.person_outline
                                        : Icons.cancel_outlined),
                              color: accent,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isSelfCancelled
                                      ? 'You cancelled: $vehicleName'
                                      : (isFirstCome
                                            ? '⏱️ Released: $vehicleName'
                                            : 'Booking Cancelled: $vehicleName'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                if (isFirstCome) ...[
                                  const SizedBox(height: 2),
                                  const Text(
                                    'First come, first serve',
                                    style: TextStyle(
                                      color: AppTheme.orangeLight,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  'Booking ID: #$shortId',
                                  style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  b.cancellationReason ??
                                      b.notes ??
                                      (isSelfCancelled
                                          ? 'You cancelled this reservation.'
                                          : 'Admin cancelled this booking.'),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
}
