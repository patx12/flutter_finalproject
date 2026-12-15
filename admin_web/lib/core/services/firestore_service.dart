import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// FirestoreService (Admin) handles real-time streams for all collections.
class FirestoreService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // 1. Booking Tracking & Management
  Stream<List<Map<String, dynamic>>> getBookingStream() {
    if (Firebase.apps.isEmpty) {
      return Stream<List<Map<String, dynamic>>>.error(
        StateError('Firebase is not initialized. Check firebase_options.dart.'),
      );
    }
    return _db
        .collection('bookings')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList(),
        );
  }

  Future<void> updateBookingStatus(
    String bookingId,
    String status, {
    String? vehicleId,
    Map<String, dynamic>? additionalData,
  }) async {
    final Map<String, dynamic> update = {'status': status};
    if (additionalData != null) update.addAll(additionalData);

    await _db.collection('bookings').doc(bookingId).update(update);

    String? vId = vehicleId;
    if (vId == null || vId.isEmpty) {
      try {
        final bDoc = await _db.collection('bookings').doc(bookingId).get();
        vId =
            bDoc.data()?['vehicleId']?.toString() ??
            (bDoc.data()?['vehicle'] as Map?)?['id']?.toString();
      } catch (_) {}
    }

    // WB-ADMIN001: Payment approval updates vehicle status to 'rented'
    if (status == 'confirmed' && vId != null && vId.isNotEmpty) {
      try {
        await _db.collection('vehicles').doc(vId).update({'status': 'rented'});
      } catch (_) {}
      // Confirming payment also finalizes first come, first serve. Any other
      // unpaid hold for the same vehicle/dates is released.
      await _releaseOverlappingPendingBookings(bookingId);
    } else if (status == 'cancelled' && vId != null && vId.isNotEmpty) {
      try {
        await _db.collection('vehicles').doc(vId).update({
          'status': 'available',
        });
      } catch (_) {}
    }

    // Log action automatically into audit_logs and activity_logs
    await logActivity('Updated booking $bookingId to $status');
  }

  /// First come, first serve safeguard on the admin side: once one booking is
  /// confirmed, release every other unpaid hold that overlaps its dates.
  Future<void> _releaseOverlappingPendingBookings(
    String winningBookingId,
  ) async {
    try {
      final winner = await _db
          .collection('bookings')
          .doc(winningBookingId)
          .get();
      final winnerData = winner.data();
      if (winnerData == null) return;

      final vehicleId =
          winnerData['vehicleId']?.toString() ??
          (winnerData['vehicle'] is Map
              ? (winnerData['vehicle'] as Map)['id']?.toString()
              : null);
      final winningStart = DateTime.tryParse(
        winnerData['pickupDate']?.toString() ?? '',
      );
      final winningEnd = DateTime.tryParse(
        winnerData['returnDate']?.toString() ?? '',
      );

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

      final batch = _db.batch();
      var released = 0;

      for (final doc in snapshot.docs) {
        if (doc.id == winningBookingId) continue;

        final data = doc.data();
        final status = data['status']?.toString().toLowerCase() ?? '';
        if (status != 'pending_payment') continue;

        final otherStart = DateTime.tryParse(
          data['pickupDate']?.toString() ?? '',
        );
        final otherEnd = DateTime.tryParse(
          data['returnDate']?.toString() ?? '',
        );
        if (otherStart == null || otherEnd == null) continue;

        final overlaps =
            winningStart.isBefore(otherEnd) && winningEnd.isAfter(otherStart);
        if (!overlaps) continue;

        batch.update(doc.reference, {
          'status': 'cancelled',
          'cancellationReason':
              'First come, first serve: another customer completed payment for this vehicle and these dates first. Your reservation was released and you were not charged.',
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
      }
    } catch (_) {
      // Never block the status update if the cleanup fails.
    }
  }

  Future<void> completeReturn({
    required String bookingId,
    required String vehicleId,
    required Map<String, dynamic> inspection,
    required int newOdometer,
  }) async {
    final batch = _db.batch();

    // 1. Update Booking
    batch.update(_db.collection('bookings').doc(bookingId), {
      'status': 'completed',
      'inspections': FieldValue.arrayUnion([inspection]),
    });

    // 2. Update Vehicle
    batch.update(_db.collection('vehicles').doc(vehicleId), {
      'status': 'available',
      'odometer': newOdometer,
    });

    await batch.commit();

    // Log action automatically into audit_logs
    await logActivity(
      'Completed return for booking $bookingId. Vehicle $vehicleId updated to $newOdometer KM.',
    );
  }

  Stream<List<Map<String, dynamic>>> getVehicleStream() {
    if (Firebase.apps.isEmpty) {
      return Stream<List<Map<String, dynamic>>>.error(
        StateError('Firebase is not initialized. Check firebase_options.dart.'),
      );
    }
    return _db
        .collection('vehicles')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList(),
        );
  }

  // 2. Vehicle Management
  Future<void> addVehicle(Map<String, dynamic> data) =>
      _db.collection('vehicles').add(data);

  Future<void> updateVehicle(String vehicleId, Map<String, dynamic> data) =>
      _db.collection('vehicles').doc(vehicleId).update(data);

  // 3. Activity & Audit Logs (WB-ADMIN001, WB-ADMIN002, BB-ADMIN006)
  Future<void> logActivity(String action) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'admin_system';
    final entry = {
      'adminId': uid,
      'action': action,
      'timestamp': FieldValue.serverTimestamp(),
    };
    await _db.collection('audit_logs').add(entry);
    await _db.collection('activity_logs').add(entry);
  }

  // 4. User Management & Verification
  Stream<List<Map<String, dynamic>>> getUserStream() {
    if (Firebase.apps.isEmpty) {
      return Stream<List<Map<String, dynamic>>>.error(
        StateError('Firebase is not initialized. Check firebase_options.dart.'),
      );
    }
    return _db
        .collection('users')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList(),
        );
  }

  Future<void> updateUserStatus(
    String userId,
    String status, {
    Map<String, dynamic>? additionalData,
  }) async {
    final Map<String, dynamic> update = {'kycStatus': status};
    if (additionalData != null) update.addAll(additionalData);

    await _db.collection('users').doc(userId).update(update);
    await logActivity('Verified KYC for user $userId to $status');
  }

  Future<void> createStaffMember(Map<String, dynamic> userData) async {
    final data = {
      ...userData,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'active',
      'kycStatus': 'verified',
    };

    await _db.collection('users').add(data);
    await logActivity(
      'Created new staff member: ${userData['firstName']} ${userData['lastName']}',
    );
  }

  // 5. Activity & Audit Logs Stream
  Stream<List<Map<String, dynamic>>> getActivityStream() {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return _db
        .collection('audit_logs')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList(),
        );
  }

  // 6. Terms and Conditions
  Future<void> updateTerms(String text) async {
    await _db.collection('settings').doc('terms_and_conditions').set({
      'text': text,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
