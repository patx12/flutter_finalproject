import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:orange_crush_mobile/features/cars/ui/availability_calendar.dart';

void main() {
  testWidgets('shows one month and navigates with the arrows', (
    WidgetTester tester,
  ) async {
    final target = DateTime.now().add(const Duration(days: 40));
    DateTime? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AvailabilityCalendar(
              bookings: const [],
              selectedStart: target,
              onDaySelected: (day) => selected = day,
            ),
          ),
        ),
      ),
    );

    final monthLabel = DateFormat('MMMM yyyy').format(target).toUpperCase();
    expect(find.text(monthLabel), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    final nextMonth = DateTime(target.year, target.month + 1);
    expect(
      find.text(DateFormat('MMMM yyyy').format(nextMonth).toUpperCase()),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.text(monthLabel), findsOneWidget);

    await tester.tap(find.text('${target.day}'));
    await tester.pumpAndSettle();

    expect(selected, isNotNull);
    expect(selected!.day, target.day);
  });
}
