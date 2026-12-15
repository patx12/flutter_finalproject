import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

/// BookingRepository handles creating and fetching bookings from Firestore.
class BookingRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<List<Booking>> fetchBookings() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final snapshot = await _db
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .orderBy('pickupDate', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Booking.fromJson({...data, 'id': doc.id});
      }).toList();
    } catch (e) {
      debugPrint('Firestore error fetchBookings: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> createBooking({
    required Vehicle vehicle,
    required String pickupDate,
    required String returnDate,
    required double totalAmount,
    required double securityDeposit,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final bookingData = {
        'userId': user.uid,
        'customerName': user.displayName ?? user.email,
        'vehicleId': vehicle.id,
        'vehicleName': vehicle.name,
        'vehicle': vehicle.toJson(),
        'pickupDate': pickupDate,
        'returnDate': returnDate,
        'totalAmount': totalAmount,
        'paidAmount': 0.0,
        'securityDeposit': securityDeposit,
        'securityDepositStatus': 'pending',
        'status': 'pending_payment',
        'payments': [],
        'inspections': [],
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await _db.collection('bookings').add(bookingData);

      return {'success': true, 'bookingId': docRef.id};
    } catch (e) {
      debugPrint('Firestore error createBooking: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>?> submitPayment({
    required String bookingId,
    required double amount,
    required String refNumber,
    required String accountName,
    required String filePath,
  }) async {
    try {
      // 1. Convert image to base64 for simplicity (matches our admin web logic)
      final bytes = await File(filePath).readAsBytes();
      final base64Image = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      final payment = {
        'date': DateTime.now().toIso8601String(),
        'method': 'GCash',
        'amount': amount,
        'referenceNumber': refNumber,
        'accountName': accountName,
        'receiptUrl': base64Image,
        'status': 'pending',
      };

      // 2. Update booking in Firestore
      await _db.collection('bookings').doc(bookingId).update({
        'status': 'awaiting_approval',
        'payments': FieldValue.arrayUnion([payment]),
      });

      return {'success': true};
    } catch (e) {
      debugPrint('Firestore error submitPayment: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}
