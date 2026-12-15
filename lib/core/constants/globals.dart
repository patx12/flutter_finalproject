import 'package:orange_crush_mobile/data/models/models.dart';

// ── CUSTOMER PROFILE STATE ──
class UserProfile {
  String uid;
  String firstName;
  String lastName;
  String email;
  String phone;
  String licenseNumber;
  String kycStatus; // unverified, pending, verified
  String tenantId;

  UserProfile({
    this.uid = '',
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.licenseNumber = '',
    this.kycStatus = 'unverified',
    this.tenantId = 'tenant_default',
  });

  String get fullName => '$firstName $lastName'.trim().isEmpty
      ? 'Anonymous User'
      : '$firstName $lastName';
}

// ── GLOBAL STATE ──
UserProfile sessionUser = UserProfile();
List<Booking> userBookings = [];
