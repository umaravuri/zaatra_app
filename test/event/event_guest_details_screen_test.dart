import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaatra_app/views/screens/customer/customer-event/event_guest_details_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildTestScreen() {
    return const MaterialApp(
      home: EventGuestDetailsScreen(
        propertyId: 'PROP-1049',
        propertyName: 'TATA convention hall',
        unitId: 'U-1',
        hallName: 'Main Hall',
        eventType: 'Wedding',
        eventDate: '2026-12-31',
        slotType: 'morning',
        startTime: '06:00 AM',
        endTime: '02:00 PM',
        guests: 200,
      ),
    );
  }

  testWidgets('rejects invalid email and invalid phone numbers',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestScreen());
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First Name *'),
      'Uma',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'invalid@domain.c',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone *'),
      '1234567890',
    );

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Enter a valid 10-digit phone number'), findsOneWidget);
  });

  testWidgets('accepts valid email and 10-digit / +91 phone numbers',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestScreen());
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First Name *'),
      'Uma',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'uma.test@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone *'),
      '+91 9794064644',
    );
    await tester.pump();

    expect(find.text('Enter a valid email'), findsNothing);
    expect(find.text('Enter a valid 10-digit phone number'), findsNothing);
  });
}
