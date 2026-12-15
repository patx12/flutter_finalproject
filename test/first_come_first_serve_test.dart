import 'package:flutter_test/flutter_test.dart';
import 'package:orange_crush_mobile/core/services/notification_service.dart';
import 'package:orange_crush_mobile/core/utils/booking_overlap.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

Booking _booking({
  String id = 'booking_1',
  String status = 'cancelled',
  String? cancellationReason,
  String? notes,
}) {
  return Booking(
    id: id,
    vehicle: mockVehicles.first,
    pickupDate: DateTime(2026, 12, 20),
    returnDate: DateTime(2026, 12, 22),
    totalAmount: 3000,
    paidAmount: 0,
    balanceAmount: 3000,
    securityDeposit: 0,
    securityDepositStatus: 'pending',
    status: status,
    payments: const [],
    inspections: const [],
    cancellationReason: cancellationReason,
    notes: notes,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NotificationService.resetForTesting();
  });

  group('First come, first serve', () {
    test('overlapping ranges conflict', () {
      expect(
        BookingOverlap.rangesOverlap(
          DateTime(2026, 12, 20),
          DateTime(2026, 12, 22),
          DateTime(2026, 12, 21),
          DateTime(2026, 12, 24),
        ),
        isTrue,
      );
    });

    test('back-to-back ranges do not conflict', () {
      expect(
        BookingOverlap.rangesOverlap(
          DateTime(2026, 12, 20),
          DateTime(2026, 12, 22),
          DateTime(2026, 12, 22),
          DateTime(2026, 12, 24),
        ),
        isFalse,
      );
    });

    test('detects a first-come cancellation reason', () {
      final released = _booking(
        cancellationReason:
            '${NotificationService.firstComeReason} Your reservation was released.',
      );
      expect(NotificationService.isFirstComeCancellation(released), isTrue);
      expect(
        NotificationService.isUnseenFirstComeCancellation(released),
        isTrue,
      );
    });

    test('ignores cancellations with unrelated reasons', () {
      final adminCancelled = _booking(
        cancellationReason: 'Invalid payment reference.',
      );
      expect(
        NotificationService.isFirstComeCancellation(adminCancelled),
        isFalse,
      );
    });

    test('only cancelled bookings produce a first-come notice', () {
      final stillPending = _booking(
        status: 'pending_payment',
        cancellationReason: NotificationService.firstComeReason,
      );
      expect(
        NotificationService.isFirstComeCancellation(stillPending),
        isFalse,
      );
    });

    test('marked notices are not shown again', () async {
      final released = _booking(
        cancellationReason: NotificationService.firstComeReason,
      );

      await NotificationService.markSeen(released.id);

      expect(
        NotificationService.isUnseenFirstComeCancellation(released),
        isFalse,
      );
    });
  });
}
