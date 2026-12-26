import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/modals/notification_settings_sheet.dart';

void main() {
  testWidgets('DriverNotificationSettingsSheet keeps toggle locked ON and shows notice on tap',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DriverNotificationSettingsSheet(),
        ),
      ),
    );

    expect(find.text('Notification Settings'), findsOneWidget);
    expect(find.text('All Driver Notifications'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(find.text('Ride requests & booking updates'), findsOneWidget);
    expect(find.text('Passenger messages'), findsOneWidget);
    expect(find.text('Trip start, pickup & completion alerts'), findsOneWidget);
    expect(find.text('Important account & safety updates'), findsOneWidget);

    final switchFinder = find.byType(Switch);
    expect(switchFinder, findsOneWidget);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(
      find.text(DriverNotificationSettingsSheet.mandatoryNotice),
      findsAtLeastNWidgets(1),
    );
  });
}
