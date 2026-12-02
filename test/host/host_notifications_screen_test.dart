import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/views/screens/host_updated/host_notifications_screen.dart';

void main() {
  testWidgets('HostNotificationsScreen renders header, filter, and mock items',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HostNotificationsScreen(),
      ),
    );

    expect(find.text('Notification'), findsOneWidget);
    expect(find.text('ALL'), findsOneWidget);
    expect(find.text('New Booking Received'), findsOneWidget);
    expect(find.text('Booking Confirmed'), findsOneWidget);
    expect(find.text('Listing Approved'), findsOneWidget);
  });

  testWidgets('HostNotificationsScreen filters by Read and Unread',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HostNotificationsScreen(),
      ),
    );

    // Open filter menu and select Unread
    await tester.tap(find.text('ALL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unread'));
    await tester.pumpAndSettle();

    expect(find.text('New Booking Received'), findsOneWidget);
    expect(find.text('Listing Approved'), findsNothing);

    // Open filter menu and select Read
    await tester.tap(find.text('Unread'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();

    expect(find.text('Listing Approved'), findsOneWidget);
    expect(find.text('New Booking Received'), findsNothing);
  });

  testWidgets('HostNotificationsScreen marks all as read',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HostNotificationsScreen(),
      ),
    );

    expect(find.text('Mark all as read'), findsOneWidget);
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();

    expect(find.text('Mark all as read'), findsNothing);

    // Filter by Unread should now show empty state
    await tester.tap(find.text('ALL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unread'));
    await tester.pumpAndSettle();

    expect(find.text('No unread notifications'), findsOneWidget);
  });
}
