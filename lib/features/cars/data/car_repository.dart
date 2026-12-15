import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

/// CarRepository fetches vehicle catalog directly from Firestore.
class CarRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<List<Vehicle>> fetchVehicles({
    String? pickupDate,
    String? returnDate,
    String? type,
    int? capacity,
  }) async {
    try {
      Query query = _db.collection('vehicles');

      if (type != null && type != 'All') {
        query = query.where('type', isEqualTo: type);
      }

      if (capacity != null) {
        query = query.where('capacity', isGreaterThanOrEqualTo: capacity);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Vehicle.fromJson({...data, 'id': doc.id});
      }).toList();
    } catch (e) {
      debugPrint('Firestore error fetchVehicles: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> fetchPricingPreview(
    String vehicleId,
    String pickupDate,
    String returnDate,
  ) async {
    try {
      final doc = await _db.collection('vehicles').doc(vehicleId).get();
      if (!doc.exists) return null;

      final data = doc.data()!;
      final pDate = DateTime.parse(pickupDate);
      final rDate = DateTime.parse(returnDate);
      final days = rDate.difference(pDate).inDays;
      final dailyRate = (data['pricePerDay'] ?? 0.0).toDouble();

      // Simple calculation (can be made smarter later)
      final total = dailyRate * (days > 0 ? days : 1);

      return {
        'days': days > 0 ? days : 1,
        'daily_rate': dailyRate,
        'total_amount': total,
        'security_deposit': 5000.0, // Standard deposit for now
      };
    } catch (e) {
      debugPrint('Firestore error fetchPricingPreview: $e');
      return null;
    }
  }
}
