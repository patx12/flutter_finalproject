import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:super_admin_web/main.dart';
import 'package:super_admin_web/ui/super_admin_shell.dart';

void main() {
  test('SuperAdminApp can be constructed', () {
    expect(const SuperAdminApp(), isA<SuperAdminApp>());
  });

  testWidgets('SuperAdminShell follows the admin dashboard layout', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: SuperAdminShell()));
    await tester.pump();

    expect(find.text('OrangeCrush'), findsWidgets);
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Tenants & Admins'), findsOneWidget);
    expect(find.text('System Status'), findsOneWidget);
    expect(find.text('Audit Logs'), findsOneWidget);
  });
}
