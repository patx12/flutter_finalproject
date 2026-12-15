/// Customer-side cancellation rules.
///
/// The documented process only describes the admin rejecting a payment, but a
/// customer may also release their own reservation before the vehicle is handed
/// over (for example when they change their mind). Once the rental is ongoing
/// the return/inspection flow has to be used instead of a cancellation.
class BookingCancellation {
  BookingCancellation._();

  /// Prefix stored in `cancellationReason` so the admin portal and the
  /// notifications screen can tell a customer cancellation apart from an
  /// admin rejection or a first-come-first-serve release.
  static const String customerMarker = 'Cancelled by customer';

  static const String defaultReason =
      'Cancelled by customer (change of plans).';

  /// Statuses where the customer still owns the reservation and can release it.
  static const Set<String> cancellableStatuses = {
    'pending_payment',
    'awaiting_approval',
    'awaiting_verification',
    'awaiting_payment_verification',
    'partial_paid',
    'fully_paid',
    'confirmed',
    'ready_for_release',
  };

  static bool canCancel(String status) =>
      cancellableStatuses.contains(status.toLowerCase());

  /// Human readable explanation for statuses that must not be cancelled.
  static String? blockMessage(String status) {
    switch (status.toLowerCase()) {
      case 'ongoing':
      case 'active':
      case 'rented':
        return 'This vehicle is already with you. Please use the return process instead of cancelling.';
      case 'completed':
        return 'This rental is already completed.';
      case 'no_show':
        return 'This booking was already marked as a no-show.';
      case 'cancelled':
      case 'rejected':
        return 'This booking is already cancelled.';
      default:
        return null;
    }
  }

  /// Combines the quick reason picked in the dialog with optional free text.
  static String buildReason(String? reason) {
    final trimmed = (reason ?? '').trim();
    if (trimmed.isEmpty) return defaultReason;
    if (trimmed.toLowerCase().startsWith(customerMarker.toLowerCase())) {
      return trimmed;
    }
    return '$customerMarker: $trimmed';
  }

  /// A paid booking needs a refund review before the shop closes the case.
  static bool needsRefundReview(double paidAmount) => paidAmount > 0;
}
