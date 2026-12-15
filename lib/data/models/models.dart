import 'package:cloud_firestore/cloud_firestore.dart';

class Vehicle {
  final String id;
  final String name;
  final String brand;
  final String type;
  final String transmission;
  final String fuel;
  final int capacity;
  final double pricePerDay;
  final String imageUrl;
  final int odometer;
  final String status;

  Vehicle({
    required this.id,
    required this.name,
    required this.brand,
    required this.type,
    required this.transmission,
    required this.fuel,
    required this.capacity,
    required this.pricePerDay,
    required this.imageUrl,
    required this.odometer,
    required this.status,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      brand: json['brand'] ?? '',
      type: json['type'] ?? '',
      transmission: json['transmission'] ?? '',
      fuel: json['fuel'] ?? '',
      capacity: json['capacity'] ?? 0,
      pricePerDay: (json['pricePerDay'] ?? 0.0).toDouble(),
      imageUrl: json['imageUrl'] ?? '',
      odometer: json['odometer'] ?? 0,
      status: json['status'] ?? 'available',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'type': type,
    'transmission': transmission,
    'fuel': fuel,
    'capacity': capacity,
    'pricePerDay': pricePerDay,
    'imageUrl': imageUrl,
    'odometer': odometer,
    'status': status,
  };
}

class Booking {
  final String id;
  final Vehicle vehicle;
  final DateTime pickupDate;
  final DateTime returnDate;
  final double totalAmount;
  final double paidAmount;
  final double balanceAmount;
  final double securityDeposit;
  final String securityDepositStatus;
  String status;
  final List<PaymentRecord> payments;
  final List<InspectionRecord> inspections;
  final DateTime? timestamp; // when the booking was created
  final String? cancellationReason;
  final String? cancelledBy; // 'customer', 'admin' or null (system release)
  final String? refundStatus; // 'pending_review' when the customer paid
  final String? notes;

  Booking({
    required this.id,
    required this.vehicle,
    required this.pickupDate,
    required this.returnDate,
    required this.totalAmount,
    required this.paidAmount,
    required this.balanceAmount,
    required this.securityDeposit,
    required this.securityDepositStatus,
    required this.status,
    required this.payments,
    required this.inspections,
    this.timestamp,
    this.cancellationReason,
    this.cancelledBy,
    this.refundStatus,
    this.notes,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id']?.toString() ?? '',
      vehicle: json['vehicle'] != null
          ? Vehicle.fromJson(json['vehicle'])
          : Vehicle(
              id: json['vehicleId'] ?? '',
              name: json['vehicleName'] ?? '',
              brand: '',
              type: '',
              transmission: '',
              fuel: '',
              capacity: 0,
              pricePerDay: 0,
              imageUrl: '',
              odometer: 0,
              status: '',
            ),
      pickupDate: json['pickupDate'] != null
          ? DateTime.parse(json['pickupDate'])
          : DateTime.now(),
      returnDate: json['returnDate'] != null
          ? DateTime.parse(json['returnDate'])
          : DateTime.now(),
      totalAmount: (json['totalAmount'] ?? 0.0).toDouble(),
      paidAmount: (json['paidAmount'] ?? 0.0).toDouble(),
      balanceAmount:
          ((json['totalAmount'] ?? 0.0) - (json['paidAmount'] ?? 0.0))
              .toDouble(), // Note: legacy, outstandingBalance is preferred
      securityDeposit: (json['securityDeposit'] ?? 0.0).toDouble(),
      securityDepositStatus: json['securityDepositStatus'] ?? 'pending',
      status: json['status'] ?? 'awaiting_approval',
      payments:
          (json['payments'] as List?)
              ?.map((p) => PaymentRecord.fromJson(p))
              .toList() ??
          [],
      inspections:
          (json['inspections'] as List?)
              ?.map((i) => InspectionRecord.fromJson(i))
              .toList() ??
          [],
      timestamp: (json['timestamp'] is Timestamp)
          ? (json['timestamp'] as Timestamp).toDate()
          : null,
      cancellationReason: json['cancellationReason']?.toString(),
      cancelledBy: json['cancelledBy']?.toString(),
      refundStatus: json['refundStatus']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  double get totalVerifiedAndPendingPaid {
    final verified = paidAmount;
    final pending = payments
        .where((p) => p.status == 'pending')
        .fold(0.0, (total, p) => total + p.amount);
    return verified + pending;
  }

  double get outstandingBalance => totalAmount - totalVerifiedAndPendingPaid;
}

class PaymentRecord {
  final String date;
  final String method;
  final double amount;
  final String status;
  final String notes;

  PaymentRecord({
    required this.date,
    required this.method,
    required this.amount,
    required this.status,
    required this.notes,
  });

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      date: json['date'] ?? '',
      method: json['method'] ?? '',
      amount: (json['amount'] ?? 0.0).toDouble(),
      status: json['status'] ?? '',
      notes: json['notes'] ?? '',
    );
  }
}

class InspectionRecord {
  final String type; // 'pickup' or 'return'
  final String date;
  final int odometer;
  final int fuel;
  final String notes;

  InspectionRecord({
    required this.type,
    required this.date,
    required this.odometer,
    required this.fuel,
    required this.notes,
  });

  factory InspectionRecord.fromJson(Map<String, dynamic> json) {
    return InspectionRecord(
      type: json['type'] ?? '',
      date: json['date'] ?? '',
      odometer: json['odometer'] ?? 0,
      fuel: json['fuel'] ?? 0,
      notes: json['notes'] ?? '',
    );
  }
}

// ── MOCK FLEET DATA ──
final List<Vehicle> mockVehicles = [
  Vehicle(
    id: '1',
    name: 'Toyota Vios',
    brand: 'Toyota',
    type: 'Sedan',
    transmission: 'Automatic',
    fuel: 'Gasoline',
    capacity: 5,
    pricePerDay: 1500.0,
    imageUrl:
        'https://images.unsplash.com/photo-1617788138017-80ad40651399?auto=format&fit=crop&w=600&q=80',
    odometer: 12000,
    status: 'available',
  ),
  Vehicle(
    id: '2',
    name: 'Honda HR-V',
    brand: 'Honda',
    type: 'Crossover',
    transmission: 'Automatic',
    fuel: 'Gasoline',
    capacity: 5,
    pricePerDay: 2200.0,
    imageUrl:
        'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=600&q=80',
    odometer: 8500,
    status: 'available',
  ),
  Vehicle(
    id: '3',
    name: 'Mitsubishi Montero Sport',
    brand: 'Mitsubishi',
    type: 'SUV',
    transmission: 'Automatic',
    fuel: 'Diesel',
    capacity: 7,
    pricePerDay: 3500.0,
    imageUrl:
        'https://images.unsplash.com/photo-1503376780353-7e6692767b70?auto=format&fit=crop&w=600&q=80',
    odometer: 24000,
    status: 'available',
  ),
  Vehicle(
    id: '4',
    name: 'Ford Ranger',
    brand: 'Ford',
    type: 'Pickup Truck',
    transmission: 'Automatic',
    fuel: 'Diesel',
    capacity: 5,
    pricePerDay: 3000.0,
    imageUrl:
        'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=600&q=80',
    odometer: 15400,
    status: 'available',
  ),
  Vehicle(
    id: '5',
    name: 'Toyota Innova',
    brand: 'Toyota',
    type: 'MPV',
    transmission: 'Automatic',
    fuel: 'Diesel',
    capacity: 8,
    pricePerDay: 2800.0,
    imageUrl:
        'https://images.unsplash.com/photo-1617788138017-80ad40651399?auto=format&fit=crop&w=600&q=80',
    odometer: 32000,
    status: 'available',
  ),
];
