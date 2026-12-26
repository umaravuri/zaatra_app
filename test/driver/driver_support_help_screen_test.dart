import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_support_help_screen_86.dart';

void main() {
  testWidgets('DriverSupportHelpScreen opens Help Center sheet and full pages for Ticket/FAQ/Terms',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: DriverSupportHelpScreen()),
    );

    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('Support & Help'), findsNothing);
    expect(find.text('Call Support'), findsNothing);

    // Help Center remains a slide-up sheet
    await tester.tap(find.text('Help Center'));
    await tester.pumpAndSettle();
    expect(find.text(DriverSupportHelpScreen.supportEmail), findsOneWidget);
    expect(find.text(DriverSupportHelpScreen.supportPhone), findsOneWidget);
    Navigator.of(tester.element(find.text(DriverSupportHelpScreen.supportEmail))).pop();
    await tester.pumpAndSettle();

    // Raise a Ticket opens a new full page with Ticket History tab
    await tester.tap(find.text('Raise a Ticket'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverSupportTicketsScreen), findsOneWidget);
    expect(find.text('Ticket History'), findsOneWidget);
    await tester.tap(find.text('Submit Ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Subject is required'), findsOneWidget);
    expect(find.text('Description is required'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // FAQ opens a new full page
    await tester.tap(find.text('FAQ'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverFaqScreen), findsOneWidget);
    expect(find.text('How do I post a new ride?'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Terms & Policies opens a new full page
    await tester.tap(find.text('Terms & Policies'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverTermsPoliciesScreen), findsOneWidget);
    expect(find.textContaining('Lorem ipsum'), findsOneWidget);
  });
}
