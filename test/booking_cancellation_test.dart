import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orange_crush_mobile/core/services/notification_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/core/utils/booking_cancellation.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/bookings/ui/cancel_booking_dialog.dart';

Booking _booking({
  String status = 'cancelled',
  String? cancelledBy,
  String? reason,
  String? notes,
  double paidAmount = 0,
}) {
  return Booking(
    id: 'bk_1',
    vehicle: Vehicle(
      id: 'v1',
      name: 'Toyota Vios',
      brand: 'Toyota',
      type: 'Sedan',
      transmission: 'Automatic',
      fuel: 'Gasoline',
      capacity: 5,
      pricePerDay: 1500,
      imageUrl: '',
      odometer: 0,
      status: 'available',
    ),
    pickupDate: DateTime(2026, 12, 20),
    returnDate: DateTime(2026, 12, 22),
    totalAmount: 3000,
    paidAmount: paidAmount,
    balanceAmount: 3000 - paidAmount,
    securityDeposit: 0,
    securityDepositStatus: 'pending',
    status: status,
    payments: const [],
    inspections: const [],
    cancellationReason: reason,
    cancelledBy: cancelledBy,
    notes: notes,
  );
}

void main() {
  group('BookingCancellation policy', () {
    test('allows cancelling before the vehicle is handed over', () {
      for (final status in [
        'pending_payment',
        'awaiting_approval',
        'awaiting_payment_verification',
        'partial_paid',
        'fully_paid',
        'confirmed',
        'ready_for_release',
      ]) {
        expect(
          BookingCancellation.canCancel(status),
          isTrue,
          reason: '$status should be cancellable',
        );
        expect(BookingCancellation.blockMessage(status), isNull);
      }
    });

    test('blocks cancelling once the rental has started or finished', () {
      for (final status in [
        'ongoing',
        'active',
        'rented',
        'completed',
        'no_show',
        'cancelled',
        'rejected',
      ]) {
        expect(
          BookingCancellation.canCancel(status),
          isFalse,
          reason: '$status should not be cancellable',
        );
        expect(BookingCancellation.blockMessage(status), isNotNull);
      }
    });

    test('ongoing rentals are redirected to the return process', () {
      expect(
        BookingCancellation.blockMessage('ongoing'),
        contains('return process'),
      );
    });

    test('buildReason keeps a single customer marker', () {
      expect(
        BookingCancellation.buildReason('Changed my mind'),
        'Cancelled by customer: Changed my mind',
      );
      expect(
        BookingCancellation.buildReason(''),
        BookingCancellation.defaultReason,
      );
      expect(
        BookingCancellation.buildReason(null),
        BookingCancellation.defaultReason,
      );
      const alreadyMarked = 'Cancelled by customer: booked by mistake';
      expect(BookingCancellation.buildReason(alreadyMarked), alreadyMarked);
    });

    test('paid bookings require a refund review', () {
      expect(BookingCancellation.needsRefundReview(0), isFalse);
      expect(BookingCancellation.needsRefundReview(1500), isTrue);
    });
  });

  group('NotificationService cancellation classification', () {
    test('recognises a customer cancellation by field or reason text', () {
      expect(
        NotificationService.isCustomerCancellation(
          _booking(cancelledBy: 'customer'),
        ),
        isTrue,
      );
      expect(
        NotificationService.isCustomerCancellation(
          _booking(reason: 'Cancelled by customer: change of plans'),
        ),
        isTrue,
      );
    });

    test('does not treat first-come releases as customer cancellations', () {
      final released = _booking(
        reason:
            '${NotificationService.firstComeReason} Your reservation was released.',
      );
      expect(NotificationService.isFirstComeCancellation(released), isTrue);
      expect(NotificationService.isCustomerCancellation(released), isFalse);
    });

    test('ignores bookings that are not cancelled', () {
      expect(
        NotificationService.isCustomerCancellation(
          _booking(status: 'confirmed', cancelledBy: 'customer'),
        ),
        isFalse,
      );
    });
  });

  group('Cancel booking dialog', () {
    testWidgets('fits a small phone and returns the chosen reason', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(960, 1920); // 320 x 640 logical
      addTearDown(tester.view.reset);

      String? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showCancelBookingDialog(
                    context,
                    booking: _booking(status: 'confirmed'),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel this booking?'), findsOneWidget);
      expect(find.text('Keep booking'), findsOneWidget);

      await tester.tap(find.text('Change of plans'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();

      expect(result, 'Change of plans');
    });

    testWidgets('requires details when "Other" is picked', (tester) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(960, 1920);
      addTearDown(tester.view.reset);

      String? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showCancelBookingDialog(
                    context,
                    booking: _booking(status: 'confirmed'),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();

      expect(result, isNull);
      expect(
        find.text('Please tell us why you are cancelling.'),
        findsOneWidget,
      );
    });
  });
}
