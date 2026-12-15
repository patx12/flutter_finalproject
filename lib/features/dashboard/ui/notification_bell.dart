import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/services/notification_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/notifications_tab_screen.dart';

/// Bell icon with an unread badge for cancelled/released reservations.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Booking>>(
      stream: FirestoreService().getUserBookings(sessionUser.uid),
      builder: (context, snapshot) {
        final bookings = snapshot.data ?? const <Booking>[];

        return ValueListenableBuilder<Set<String>>(
          valueListenable: NotificationService.seenIds,
          builder: (context, seen, _) {
            final unread = bookings
                .where(
                  (booking) =>
                      (booking.status == 'cancelled' ||
                          booking.status == 'rejected') &&
                      !NotificationService.isCustomerCancellation(booking) &&
                      !seen.contains(booking.id),
                )
                .length;

            return IconButton(
              tooltip: 'Notifications',
              onPressed: () async {
                final ids = bookings
                    .where(
                      (booking) =>
                          (booking.status == 'cancelled' ||
                              booking.status == 'rejected') &&
                          !NotificationService.isCustomerCancellation(booking),
                    )
                    .map((booking) => booking.id);
                await NotificationService.markAllSeen(ids);

                if (!context.mounted) return;
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationsTabScreen(),
                  ),
                );
              },
              icon: Badge.count(
                count: unread,
                isLabelVisible: unread > 0,
                backgroundColor: AppTheme.red,
                textColor: Colors.white,
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: unread > 0 ? AppTheme.orangeLight : AppTheme.muted,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
