import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:orange_crush_mobile/core/services/notification_service.dart';
import 'package:orange_crush_mobile/core/services/storage_service.dart';
import 'package:orange_crush_mobile/core/utils/booking_cancellation.dart';
import 'package:orange_crush_mobile/core/utils/booking_overlap.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

/// FirestoreService (Mobile) handles customer-facing data fetching and submissions.
class FirestoreService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // 1. Fetch Fleet
  Stream<List<Vehicle>> getVehicles() {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return _db
        .collection('vehicles')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Vehicle.fromJson(doc.data()..['id'] = doc.id))
              .toList(),
        );
  }

  // 2. Fetch User Bookings
  Stream<List<Booking>> getUserBookings(String userId) {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Booking.fromJson(doc.data()..['id'] = doc.id))
              .toList(),
        );
  }

  // 2.0 Single Booking Stream for Real-time Milestone Tracking
  Stream<Booking> getBookingStream(String bookingId) {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return _db.collection('bookings').doc(bookingId).snapshots().map((doc) {
      final data = doc.data() ?? {};
      return Booking.fromJson({...data, 'id': doc.id});
    });
  }

  // 2.1 Check Availability & Overlap
  Stream<List<Map<String, dynamic>>> getVehicleBookingsStream(
    String vehicleId,
  ) {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return _db
        .collection('bookings')
        .where('vehicleId', isEqualTo: vehicleId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {...doc.data(), 'id': doc.id})
              .toList(),
        );
  }

  Future<void> cleanupExpiredHolds() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final now = DateTime.now();
      final expiredQuery = await _db
          .collection('bookings')
          .where('status', isEqualTo: 'pending_payment')
          .get();

      for (var doc in expiredQuery.docs) {
        final data = doc.data();
        final timestamp = data['timestamp'] as Timestamp?;
        if (timestamp != null) {
          final diff = now.difference(timestamp.toDate());
          if (diff.inMinutes >= 10) {
            await doc.reference.update({
              'status': 'cancelled',
              'notes': 'Hold expired after 10 mins without payment.',
            });
            final vehicleId = data['vehicleId']?.toString();
            if (vehicleId != null && vehicleId.isNotEmpty) {
              await _db.collection('vehicles').doc(vehicleId).update({
                'status': 'available',
              });
            }
            debugPrint('Auto-cancelled expired hold: ${doc.id}');
          }
        }
      }
    } catch (e) {
      debugPrint('cleanupExpiredHolds notice: $e');
    }
  }

  Future<bool> isVehicleAvailable(
    String vehicleId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      final snapshot = await _db
          .collection('bookings')
          .where('vehicleId', isEqualTo: vehicleId)
          .get();

      final now = DateTime.now();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final status = data['status']?.toString().toLowerCase() ?? '';
        if (status == 'cancelled' || status == 'rejected') continue;

        // If hold expired after 10 mins, do not block the vehicle
        if (status == 'pending_payment') {
          final timestamp = data['timestamp'] as Timestamp?;
          if (timestamp != null &&
              now.difference(timestamp.toDate()).inMinutes >= 10) {
            continue;
          }
        }

        final bStart = DateTime.parse(data['pickupDate']);
        final bEnd = DateTime.parse(data['returnDate']);

        // Overlap logic: starts before existing ends, and ends after existing starts.
        // A range starting right when or after existing ends is accepted.
        final isOverlapping = start.isBefore(bEnd) && end.isAfter(bStart);
        if (isOverlapping) {
          return false;
        }
      }
      return true;
    } catch (e) {
      debugPrint('isVehicleAvailable check: $e');
      return true;
    }
  }

  // 3. Create Booking — starts as 'pending_payment' (10-min hold to pay)
  Future<void> createBooking(Map<String, dynamic> data) async {
    await _db.collection('bookings').add({
      'status': 'pending_payment',
      ...data,
      'timestamp': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(minutes: 10)),
      ),
    });
  }

  // 3.1 Customer Cancellation
  //
  // A customer can release their own reservation before the vehicle is handed
  // over (change of mind, wrong dates, booked twice, ...). Ongoing/completed
  // rentals must go through the return flow instead.
  Future<void> cancelBooking({
    required String bookingId,
    String? reason,
    String cancelledBy = 'customer',
  }) async {
    final bookingRef = _db.collection('bookings').doc(bookingId);
    final snapshot = await bookingRef.get();
    final data = snapshot.data();

    if (data == null) {
      throw Exception('This reservation no longer exists.');
    }

    final status = data['status']?.toString() ?? '';
    if (!BookingCancellation.canCancel(status)) {
      throw Exception(
        BookingCancellation.blockMessage(status) ??
            'This reservation can no longer be cancelled.',
      );
    }

    final paidAmount = (data['paidAmount'] ?? 0).toDouble();
    final vehicleId =
        data['vehicleId']?.toString() ??
        (data['vehicle'] is Map
            ? (data['vehicle'] as Map)['id']?.toString()
            : null);

    await bookingRef.update({
      'status': 'cancelled',
      'cancellationReason': BookingCancellation.buildReason(reason),
      'cancelledAt': FieldValue.serverTimestamp(),
      'cancelledBy': cancelledBy,
      'notes': 'Customer cancelled the reservation before pickup.',
      if (BookingCancellation.needsRefundReview(paidAmount))
        'refundStatus': 'pending_review',
    });

    await _freeVehicleIfUnused(vehicleId, bookingId);
  }

  /// Only flips the vehicle back to `available` when no other confirmed or
  /// ongoing booking still needs it.
  Future<void> _freeVehicleIfUnused(
    String? vehicleId,
    String cancelledBookingId,
  ) async {
    if (vehicleId == null || vehicleId.isEmpty) return;
    try {
      final snapshot = await _db
          .collection('bookings')
          .where('vehicleId', isEqualTo: vehicleId)
          .get();

      final stillBooked = snapshot.docs.any((doc) {
        if (doc.id == cancelledBookingId) return false;
        final status = doc.data()['status']?.toString().toLowerCase() ?? '';
        return status == 'confirmed' ||
            status == 'active' ||
            status == 'ongoing' ||
            status == 'rented' ||
            status == 'ready_for_release';
      });

      if (!stillBooked) {
        await _db.collection('vehicles').doc(vehicleId).update({
          'status': 'available',
        });
      }
    } catch (e) {
      // The cancellation itself already succeeded; freeing the vehicle is
      // best-effort so a missing vehicle document cannot undo it.
      debugPrint('Vehicle release after cancellation notice: $e');
    }
  }

  // 4. User Profile
  Stream<Map<String, dynamic>> getUserStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.data() ?? {});
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    await _db
        .collection('users')
        .doc(userId)
        .set(data, SetOptions(merge: true));
  }

  // 5. Submit Payment
  //
  // Paying first secures the vehicle. Once this payment proof is submitted,
  // every other unpaid hold that overlaps the same dates is released and the
  // affected customer is notified that the booking went to the first payer.
  Future<void> submitPayment({
    required String bookingId,
    required double amount,
    required String reference,
    required String filePath,
  }) async {
    final bookingRef = _db.collection('bookings').doc(bookingId);
    final bookingSnap = await bookingRef.get();
    final bookingData = bookingSnap.data();

    if (bookingData == null) {
      throw Exception('This reservation no longer exists.');
    }

    final currentStatus = bookingData['status']?.toString().toLowerCase() ?? '';
    if (currentStatus == 'cancelled' || currentStatus == 'rejected') {
      throw Exception(
        'This reservation was already released because another customer paid first (first come, first serve).',
      );
    }
    if (currentStatus != 'pending_payment' &&
        currentStatus != 'awaiting_approval') {
      throw Exception('This reservation is not awaiting payment.');
    }

    final downloadUrl = await StorageService().uploadReceipt(
      filePath,
      bookingId,
    );

    final payment = {
      'date': DateTime.now().toIso8601String().split('T')[0],
      'amount': amount,
      'method': 'GCash',
      'reference': reference,
      'receiptUrl': downloadUrl,
      'status': 'pending',
      'notes': 'Submitted via Mobile App',
    };

    await bookingRef.update({
      'payments': FieldValue.arrayUnion([payment]),
      'receiptUrl': downloadUrl,
      'referenceNumber': reference,
      'status': 'awaiting_approval',
      'paidAt': FieldValue.serverTimestamp(),
    });

    await _releaseOverlappingHolds(bookingId, bookingData);
  }

  /// First come, first serve: cancel other unpaid holds that cover the same
  /// vehicle and dates so only the customer who paid keeps the reservation.
  Future<void> _releaseOverlappingHolds(
    String winningBookingId,
    Map<String, dynamic> winner,
  ) async {
    try {
      final vehicleId =
          winner['vehicleId']?.toString() ??
          (winner['vehicle'] is Map
              ? (winner['vehicle'] as Map)['id']?.toString()
              : null);
      final winningStart = BookingOverlap.parseDate(winner['pickupDate']);
      final winningEnd = BookingOverlap.parseDate(winner['returnDate']);

      if (vehicleId == null ||
          vehicleId.isEmpty ||
          winningStart == null ||
          winningEnd == null) {
        return;
      }

      final snapshot = await _db
          .collection('bookings')
          .where('vehicleId', isEqualTo: vehicleId)
          .get();

      final now = DateTime.now();
      final batch = _db.batch();
      var released = 0;

      for (final doc in snapshot.docs) {
        if (doc.id == winningBookingId) continue;

        final data = doc.data();
        final status = data['status']?.toString().toLowerCase() ?? '';
        if (status != 'pending_payment') continue;

        // Expired holds no longer reserve anything.
        final timestamp = data['timestamp'];
        if (timestamp is Timestamp &&
            now.difference(timestamp.toDate()).inMinutes >= 10) {
          continue;
        }

        final otherStart = BookingOverlap.parseDate(data['pickupDate']);
        final otherEnd = BookingOverlap.parseDate(data['returnDate']);
        if (otherStart == null || otherEnd == null) continue;

        final overlaps = BookingOverlap.rangesOverlap(
          winningStart,
          winningEnd,
          otherStart,
          otherEnd,
        );
        if (!overlaps) continue;

        batch.update(doc.reference, {
          'status': 'cancelled',
          'cancellationReason':
              '${NotificationService.firstComeReason} Your reservation was released and you were not charged. Please choose another vehicle or dates.',
          'notes':
              'Auto-released after another customer paid first (first come, first serve).',
          'cancelledAt': FieldValue.serverTimestamp(),
          'releasedBy': 'first_come_first_serve',
          'releasedForBooking': winningBookingId,
        });
        released++;
      }

      if (released > 0) {
        await batch.commit();
        debugPrint(
          'First-come-first-serve: released $released conflicting hold(s) for vehicle $vehicleId.',
        );
      }
    } catch (e) {
      // Never fail a successful payment because the release step failed.
      debugPrint('First-come-first-serve release notice: $e');
    }
  }

  // 6. Transactions List (Including Outstanding Bills)
  Stream<List<Map<String, dynamic>>> getTransactionsStream(String userId) {
    return _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final List<Map<String, dynamic>> allTransactions = [];
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final payments = data['payments'] as List<dynamic>? ?? [];

            // 1. Add actual payments
            for (var p in payments) {
              allTransactions.add({
                ...p as Map<String, dynamic>,
                'type': 'payment',
                'booking_id': doc.id,
                'vehicle_name': data['vehicleName'] ?? 'Vehicle Rental',
                'vehicle_image_url':
                    (data['vehicle'] as Map<String, dynamic>?)?['imageUrl'] ??
                    '',
              });
            }

            // 2. Add "Pending Bill" if status is pending_payment and there's an outstanding balance
            final totalAmount = (data['totalAmount'] ?? 0.0).toDouble();
            final paidAmount = (data['paidAmount'] ?? 0.0).toDouble();
            if (data['status'] == 'pending_payment' &&
                totalAmount > paidAmount) {
              allTransactions.add({
                'date': data['pickupDate'] ?? '',
                'amount': totalAmount - paidAmount,
                'method': 'N/A',
                'reference': 'DUE',
                'status': 'unpaid',
                'type': 'bill',
                'notes': 'Bill for ${data['vehicleName'] ?? 'Reservation'}',
                'booking_id': doc.id,
                'vehicle_name': data['vehicleName'] ?? 'Vehicle Rental',
                'vehicle_image_url':
                    (data['vehicle'] as Map<String, dynamic>?)?['imageUrl'] ??
                    '',
              });
            }
          }
          // Sort by date descending
          allTransactions.sort(
            (a, b) => (b['date'] ?? '').toString().compareTo(
              (a['date'] ?? '').toString(),
            ),
          );
          return allTransactions;
        });
  }
}
