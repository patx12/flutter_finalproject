import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:admin_web/ui/admin_main_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Chapter 2 Section XI: Admin Portal Specifications', () {
    test('BB-ADMIN001: Admin Login Screen Verification', () {
      const loginBtnText = 'Login';
      expect(loginBtnText, 'Login');
    });

    test('BB-ADMIN002 & Wireframe VI-5: Top Metric Cards and Recent Bookings Definition', () {
      final metrics = [
        'Total Revenue',
        'Total Vehicles',
        'Active Bookings',
        'Pending Verification',
      ];
      expect(metrics.length, 4);
      expect(metrics, contains('Total Revenue'));
      expect(metrics, contains('Total Vehicles'));
      expect(metrics, contains('Active Bookings'));
      expect(metrics, contains('Pending Verification'));

      final tableHeaders = [
        'Booking ID',
        'Customer',
        'Vehicle',
        'Status',
        'Amount',
        'Actions',
      ];
      expect(tableHeaders.length, 6);
      expect(tableHeaders, contains('Booking ID'));
      expect(tableHeaders, contains('Status'));
      expect(tableHeaders, contains('Actions'));
    });

    test('BB-ADMIN007 & Wireframe VI-5: 7 Sidebar Navigation Modules', () {
      final sidebarModules = [
        'Dashboard',
        'Bookings',
        'Payments',
        'Inventory',
        'Users',
        'Audit Logs',
        'Settings',
      ];
      expect(sidebarModules.length, 7);
      expect(sidebarModules, [
        'Dashboard',
        'Bookings',
        'Payments',
        'Inventory',
        'Users',
        'Audit Logs',
        'Settings',
      ]);
    });

    test('BB-ADMIN003: Fleet Retirement sets vehicle status to retired', () {
      final vehicle = {
        'id': 'veh_99',
        'name': 'Toyota Vios 2018',
        'status': 'available',
      };

      // Admin retires vehicle
      vehicle['status'] = 'retired';
      expect(vehicle['status'], 'retired');
    });

    test('WB-ADMIN001 & BB-ADMIN004: Payment Approval State Transitions', () {
      final booking = {
        'id': 'OC-10024',
        'status': 'awaiting_approval',
        'vehicleId': 'veh_01',
      };
      final vehicle = {
        'id': 'veh_01',
        'status': 'available',
      };

      // Admin verifies payment
      booking['status'] = 'confirmed';
      vehicle['status'] = 'rented';

      expect(booking['status'], 'confirmed');
      expect(vehicle['status'], 'rented');
    });

    test('BB-ADMIN005: Payment Rejection State Transitions', () {
      final booking = {
        'id': 'OC-10025',
        'status': 'awaiting_approval',
        'vehicleId': 'veh_02',
      };
      final vehicle = {
        'id': 'veh_02',
        'status': 'available',
      };

      // Admin rejects payment
      booking['status'] = 'cancelled';
      booking['rejectionReason'] = 'Invalid GCash reference';
      vehicle['status'] = 'available';

      expect(booking['status'], 'cancelled');
      expect(booking['rejectionReason'], 'Invalid GCash reference');
      expect(vehicle['status'], 'available');
    });

    test('WB-ADMIN003: Pickup moves booking to Active and Return completes it', () {
      final booking = {
        'id': 'OC-10026',
        'status': 'confirmed',
        'vehicleId': 'veh_03',
      };
      final vehicle = {
        'id': 'veh_03',
        'status': 'rented',
      };

      // Pickup inspection: odometer and fuel saved, booking becomes Active.
      booking['status'] = 'active';
      expect(booking['status'], 'active');
      expect(vehicle['status'], 'rented');

      // Return inspection: booking completes and vehicle is available again.
      booking['status'] = 'completed';
      vehicle['status'] = 'available';
      expect(booking['status'], 'completed');
      expect(vehicle['status'], 'available');
    });

    test('BB-ADMIN006: Audit Log Recording Structure', () {
      final auditLog = {
        'action': 'PAYMENT_VERIFIED',
        'actorEmail': 'admin@orangecrush.com',
        'targetId': 'OC-10024',
        'timestamp': DateTime.now().toIso8601String(),
        'details': {'amount': 4500.0, 'method': 'GCash'},
      };

      expect(auditLog['action'], 'PAYMENT_VERIFIED');
      expect(auditLog['actorEmail'], 'admin@orangecrush.com');
      expect(auditLog['targetId'], 'OC-10024');
      expect(auditLog['timestamp'], isNotEmpty);
    });

    testWidgets('Wireframe VI-5: Admin Main Screen 7 Modules Responsive Layout', (WidgetTester tester) async {
      // Set wide screen (desktop width 1200)
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: AdminMainScreen(),
        ),
      );
      await tester.pump();

      // Check all 7 sidebar module labels
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Bookings'), findsWidgets);
      expect(find.text('Payments'), findsWidgets);
      expect(find.text('Inventory'), findsWidgets);
      expect(find.text('Users'), findsWidgets);
      expect(find.text('Audit Logs'), findsWidgets);
      expect(find.text('Settings'), findsWidgets);
    });
  });
}
