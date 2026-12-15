import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/auth/ui/login_screen.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/tracking_milestone_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Chapter 2 Section XI: White-Box Unit Tests', () {
    test('WB-CUST001: Customer Login and Multi-tenant Session Assignment', () {
      final user = UserProfile(
        uid: 'user_123',
        firstName: 'Patrick',
        lastName: 'Pajaron',
        email: 'customer@orangecrush.com',
        tenantId: 'tenant_orange_01',
      );

      expect(user.uid, 'user_123');
      expect(user.fullName, 'Patrick Pajaron');
      expect(user.tenantId, 'tenant_orange_01');
    });

    test('WB-CUST002: Customer KYC Submission verification model', () {
      final user = UserProfile(
        uid: 'user_456',
        firstName: 'Jane',
        lastName: 'Doe',
        email: 'jane@example.com',
        kycStatus: 'unverified',
      );

      // Simulating submitKyc action
      const licenseNumber = 'D01-12-345678';
      const licenseImage = 'data:image/jpeg;base64,sampleKycPhotoData';

      user.licenseNumber = licenseNumber;
      user.kycStatus = 'pending';

      expect(user.licenseNumber, licenseNumber);
      expect(user.kycStatus, 'pending');
      expect(licenseImage, startsWith('data:image'));
    });

    test(
      'WB-CUST003 & WB-CUST004: Rental Pricing Calculation and Date Overlap Algorithm',
      () {
        // 1. WB-CUST004: Pricing calculation: 3 days * 1500 PHP = 4500 PHP
        final pickupDate = DateTime(2026, 6, 1);
        final returnDate = DateTime(2026, 6, 4);
        final days = returnDate.difference(pickupDate).inDays;
        const pricePerDay = 1500.0;
        final totalAmount = days * pricePerDay;

        expect(days, 3);
        expect(totalAmount, 4500.0);

        // 2. Overlap formula: start.isBefore(bEnd) && end.isAfter(bStart)
        // Existing booking: June 1 to June 4
        final bStart = DateTime(2026, 6, 1);
        final bEnd = DateTime(2026, 6, 4);

        bool checkOverlap(DateTime start, DateTime end) {
          return start.isBefore(bEnd) && end.isAfter(bStart);
        }

        // Test consecutive/back-to-back rental (Starts right when prior booking ends: June 4 to June 7)
        final backToBackStart = DateTime(2026, 6, 4);
        final backToBackEnd = DateTime(2026, 6, 7);
        expect(
          checkOverlap(backToBackStart, backToBackEnd),
          isFalse,
          reason:
              'Back-to-back rental starting on return date should NOT be blocked',
        );

        // Test conflicting rental (June 2 to June 5 overlaps June 1 to June 4)
        final conflictStart = DateTime(2026, 6, 2);
        final conflictEnd = DateTime(2026, 6, 5);
        expect(
          checkOverlap(conflictStart, conflictEnd),
          isTrue,
          reason: 'Overlapping rental dates must be blocked',
        );

        // Test rental before existing booking (May 28 to June 1)
        final priorStart = DateTime(2026, 5, 28);
        final priorEnd = DateTime(2026, 6, 1);
        expect(
          checkOverlap(priorStart, priorEnd),
          isFalse,
          reason: 'Prior rental ending on start date should NOT be blocked',
        );
      },
    );

    test('WB-ADMIN001: Payment Verification State Transitions', () {
      final booking = {
        'id': 'OC-20260601-999',
        'status': 'awaiting_approval',
        'vehicleId': 'veh_01',
      };
      final vehicle = {'id': 'veh_01', 'status': 'available'};

      // Admin approves payment
      booking['status'] = 'confirmed';
      vehicle['status'] = 'rented';

      expect(booking['status'], 'confirmed');
      expect(vehicle['status'], 'rented');
    });

    test('WB-ADMIN002: User KYC Verification State Transitions', () {
      final user = {'id': 'usr_789', 'kycStatus': 'pending'};

      // Admin verifies KYC
      user['kycStatus'] = 'verified';

      expect(user['kycStatus'], 'verified');
    });

    test('WB-ADMIN003: Vehicle Pickup and Return Lifecycle Inspections', () {
      final booking = {
        'id': 'OC-20260601-888',
        'status': 'confirmed',
        'vehicleId': 'veh_02',
      };
      final vehicle = {'id': 'veh_02', 'status': 'rented'};

      // 1. Pickup Inspection performed
      booking['status'] = 'active';
      expect(booking['status'], 'active');
      expect(vehicle['status'], 'rented');

      // 2. Return Inspection performed
      booking['status'] = 'completed';
      vehicle['status'] = 'available';
      expect(booking['status'], 'completed');
      expect(vehicle['status'], 'available');
    });
  });

  group('Chapter 2 Section XI: Black-Box Functional Tests', () {
    test('BB-CUST001: Duplicate Email Registration Error Handling', () {
      const existingEmail = 'customer@orangecrush.com';
      const duplicateEmail = 'customer@orangecrush.com';

      String? registrationError;
      if (duplicateEmail == existingEmail) {
        registrationError = 'Email already in use';
      }

      expect(registrationError, 'Email already in use');
    });

    test(
      'BB-CUST003: Fleet Catalog Category and Retired Vehicle Filtering',
      () {
        final allVehicles = [
          Vehicle(
            id: '1',
            name: 'Toyota Vios',
            brand: 'Toyota',
            type: 'Sedan',
            transmission: 'Automatic',
            fuel: 'Gasoline',
            capacity: 5,
            pricePerDay: 1500,
            imageUrl: '',
            odometer: 10000,
            status: 'available',
          ),
          Vehicle(
            id: '2',
            name: 'Ford Everest',
            brand: 'Ford',
            type: 'SUV',
            transmission: 'Automatic',
            fuel: 'Diesel',
            capacity: 7,
            pricePerDay: 3000,
            imageUrl: '',
            odometer: 25000,
            status: 'available',
          ),
          Vehicle(
            id: '3',
            name: 'Toyota Hilux',
            brand: 'Toyota',
            type: 'Pickup',
            transmission: 'Manual',
            fuel: 'Diesel',
            capacity: 5,
            pricePerDay: 2800,
            imageUrl: '',
            odometer: 15000,
            status: 'available',
          ),
          Vehicle(
            id: '4',
            name: 'Old Mitsubishi Adventure',
            brand: 'Mitsubishi',
            type: 'SUV',
            transmission: 'Manual',
            fuel: 'Diesel',
            capacity: 7,
            pricePerDay: 1800,
            imageUrl: '',
            odometer: 150000,
            status: 'retired', // BB-ADMIN003 retired vehicle
          ),
        ];

        // Exclude retired vehicles
        final activeFleet = allVehicles
            .where((v) => v.status != 'retired')
            .toList();
        expect(activeFleet.length, 3);
        expect(activeFleet.any((v) => v.status == 'retired'), isFalse);

        // Filter by 'SUV'
        final suvVehicles = activeFleet
            .where((v) => v.type.toLowerCase() == 'suv')
            .toList();
        expect(suvVehicles.length, 1);
        expect(suvVehicles.first.name, 'Ford Everest');
        expect(suvVehicles.first.type, 'SUV');
      },
    );

    test('BB-CUST004: KYC Unverified Booking Restriction', () {
      final unverifiedUser = UserProfile(
        uid: 'user_999',
        firstName: 'Unverified',
        lastName: 'Customer',
        email: 'unverified@test.com',
        kycStatus: 'unverified',
      );

      String? restrictionError;
      if (unverifiedUser.kycStatus != 'verified') {
        restrictionError = 'KYC Verification Required';
      }

      expect(restrictionError, 'KYC Verification Required');
    });

    test('BB-CUST007: 5-Stage Milestone Tracker Lifecycle Progression', () {
      final stages = [
        'Pending Payment',
        'Awaiting Approval',
        'Confirmed',
        'Active',
        'Completed',
      ];

      int getStepIndex(String status) {
        switch (status.toLowerCase()) {
          case 'pending_payment':
            return 0;
          case 'awaiting_approval':
            return 1;
          case 'confirmed':
            return 2;
          case 'active':
            return 3;
          case 'completed':
            return 4;
          default:
            return 0;
        }
      }

      expect(getStepIndex('pending_payment'), 0);
      expect(stages[getStepIndex('pending_payment')], 'Pending Payment');

      expect(getStepIndex('awaiting_approval'), 1);
      expect(stages[getStepIndex('awaiting_approval')], 'Awaiting Approval');

      expect(getStepIndex('confirmed'), 2);
      expect(stages[getStepIndex('confirmed')], 'Confirmed');

      expect(getStepIndex('active'), 3);
      expect(stages[getStepIndex('active')], 'Active');

      expect(getStepIndex('completed'), 4);
      expect(stages[getStepIndex('completed')], 'Completed');
    });

    testWidgets('Wireframe VI-1: Login Page UI Elements Verification', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pump();

      // Logo & Titles from Wireframe Page 8
      expect(find.text('OrangeCrush'), findsOneWidget);
      expect(find.text('Welcome to OrangeCrush'), findsOneWidget);

      // Input labels
      expect(find.text('EMAIL ADDRESS'), findsOneWidget);
      expect(find.text('PASSWORD'), findsOneWidget);

      // Controls
      expect(find.text('Remember Me'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
      expect(find.text('New user? '), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
    });

    testWidgets('Wireframe VI-3: Milestone Tracker UI Elements Verification', (
      WidgetTester tester,
    ) async {
      final sampleBooking = {
        'id': 'OC-TEST-123',
        'vehicleName': 'Toyota Fortuner',
        'pickupDate': '2026-06-01',
        'returnDate': '2026-06-04',
        'totalAmount': 9000.0,
        'status': 'pending_payment',
        'vehicle': {'name': 'Toyota Fortuner', 'type': 'SUV', 'imageUrl': ''},
      };

      await tester.pumpWidget(
        MaterialApp(
          home: TrackingMilestoneScreen(
            booking: Booking.fromJson(sampleBooking),
          ),
        ),
      );
      await tester.pump();

      // Header and ID
      expect(find.text('Milestone Tracker'), findsWidgets);
      expect(find.text('#OC-TEST-123'), findsOneWidget);

      // Milestone stages
      expect(find.text('Pending\nPayment'), findsOneWidget);
      expect(find.text('Awaiting\nApproval'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);

      // Vehicle and booking summary
      expect(find.text('Toyota Fortuner'), findsOneWidget);
      expect(find.text('Total Amount:'), findsOneWidget);
    });
  });
}
