import 'package:flutter/foundation.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tracks which "first come, first serve" cancellation notices the customer
/// has already seen. Used by both the home-screen bell badge and the one-time
/// popup that explains why a reservation was released.
class NotificationService {
  NotificationService._();

  static const String _prefsKey = 'fcf_seen_booking_ids';
  static const String firstComeReason =
      'First come, first serve: another customer completed payment for this vehicle and these dates first.';

  static final ValueNotifier<Set<String>> seenIds = ValueNotifier<Set<String>>(
    <String>{},
  );

  static bool _loaded = false;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      seenIds.value = (prefs.getStringList(_prefsKey) ?? const <String>[])
          .toSet();
    } catch (_) {
      seenIds.value = <String>{};
    }
    _loaded = true;
  }

  static Future<void> markSeen(String bookingId) async {
    if (bookingId.isEmpty) return;
    await markAllSeen([bookingId]);
  }

  static Future<void> markAllSeen(Iterable<String> bookingIds) async {
    await ensureLoaded();

    final incoming = bookingIds.where((id) => id.isNotEmpty);
    final next = <String>{...seenIds.value, ...incoming};
    if (next.length == seenIds.value.length) return;

    seenIds.value = next;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, next.toList());
    } catch (_) {
      // Local persistence is best-effort; the in-memory value still works for
      // the current session.
    }
  }

  static bool isFirstComeCancellation(Booking booking) {
    if (booking.status.toLowerCase() != 'cancelled') return false;

    final reason = '${booking.cancellationReason ?? ''} ${booking.notes ?? ''}'
        .toLowerCase();

    return reason.contains('first come') ||
        reason.contains('first-come') ||
        reason.contains('first serve') ||
        reason.contains('paid first') ||
        reason.contains('another customer');
  }

  /// True when the customer released their own reservation, so the bell should
  /// not count it as an unread shop notification.
  static bool isCustomerCancellation(Booking booking) {
    if (booking.status.toLowerCase() != 'cancelled') return false;
    final by = (booking.cancelledBy ?? '').toLowerCase();
    if (by == 'customer') return true;
    return (booking.cancellationReason ?? '').toLowerCase().contains(
      'cancelled by customer',
    );
  }

  static bool isUnseenFirstComeCancellation(Booking booking) {
    return isFirstComeCancellation(booking) &&
        !seenIds.value.contains(booking.id);
  }

  @visibleForTesting
  static void resetForTesting() {
    _loaded = false;
    seenIds.value = <String>{};
  }
}
