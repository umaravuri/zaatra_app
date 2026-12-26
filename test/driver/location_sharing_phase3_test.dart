import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/core/theme/app_theme.dart';
import 'package:zaatra_app/services/location_request_coordinator.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_on_trip_screen_39.dart';
import 'package:zaatra_app/views/widgets/location_consent_popup.dart';

void main() {
  test('LocationRequestCoordinator dedup key & expiry check work accurately', () {
    final key1 = LocationRequestCoordinator.attemptKey({
      'requestId': 'LOC-1',
      'attemptNumber': 2,
      'scheduleVersion': 3,
      'bookingId': 'BK-99',
    });
    final key2 = LocationRequestCoordinator.attemptKey({
      'requestId': 'LOC-1',
      'attemptNumber': 2,
      'scheduleVersion': 3,
      'bookingId': 'BK-99',
    });
    final key3 = LocationRequestCoordinator.attemptKey({
      'requestId': 'LOC-1',
      'attemptNumber': 3,
      'scheduleVersion': 3,
      'bookingId': 'BK-99',
    });
    expect(key1, equals(key2));
    expect(key1, isNot(equals(key3)));

    final now = DateTime.utc(2026, 12, 24, 10, 0, 0);
    expect(
      LocationRequestCoordinator.isExpired(
        {'popupExpiresAt': '2026-12-24T09:59:59.000Z'},
        now: now,
      ),
      isTrue,
    );
    expect(
      LocationRequestCoordinator.isExpired(
        {'popupExpiresAt': '2026-12-24T10:00:20.000Z'},
        now: now,
      ),
      isFalse,
    );
  });

  testWidgets('LocationConsentPopup auto-dismisses silently on timeout', (tester) async {
    LocationConsentResult? popped;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                popped = await showDialog<LocationConsentResult>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const LocationConsentPopup(
                    driverName: 'Ramesh',
                    pickupLocation: 'KPHB',
                    scheduledPickupTimeDisplay: '01:10 PM',
                    title: 'Live Location Request',
                    message: 'Share your location with Ramesh.',
                    displayDurationSeconds: 2,
                  ),
                );
              },
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(find.text('Live Location Request'), findsOneWidget);
    expect(find.text('KPHB · 01:10 PM'), findsOneWidget);
    expect(find.text('2s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(popped?.action, equals(LocationConsentAction.timedOut));
  });

  testWidgets('LocationConsentPopup shows GPS-off warning and keeps dialog open', (tester) async {
    LocationConsentResult? popped;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                popped = await showDialog<LocationConsentResult>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => LocationConsentPopup(
                    driverName: 'Ramesh',
                    pickupLocation: 'KPHB',
                    scheduledPickupTimeDisplay: '01:10 PM',
                    title: 'Live Location Request',
                    message: 'Share your location with Ramesh.',
                    displayDurationSeconds: 20,
                    gpsCheckOverride: (name) async => (
                      ready: false,
                      message: 'Please turn on GPS for $name.',
                      openAppSettings: false,
                    ),
                  ),
                );
              },
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.tap(find.text('Agree & Share'));
    await tester.pump();

    expect(find.text('Please turn on GPS for Ramesh.'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
    expect(popped, isNull);

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(popped?.action, equals(LocationConsentAction.decline));
  });

  testWidgets('DriverOnTripScreen renders all status chips and Location backup button', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const DriverOnTripScreen(
          enableLiveSync: false,
          rideId: 'RD-2090',
          origin: 'Miyapur',
          destination: 'Vijayawada',
          passengers: [
            {'bookingId': 'BK-1', 'name': 'A', 'pickupLocation': 'Miyapur', 'liveLocationStatus': 'none', 'scheduledPickupTimeDisplay': '01:00 PM'},
            {'bookingId': 'BK-2', 'name': 'B', 'pickupLocation': 'KPHB', 'liveLocationStatus': 'pending', 'requestCount': 2},
            {'bookingId': 'BK-3', 'name': 'C', 'pickupLocation': 'Suryapet', 'liveLocationStatus': 'paused'},
            {'bookingId': 'BK-4', 'name': 'D', 'pickupLocation': 'Nalgonda', 'liveLocationStatus': 'accepted', 'isLiveLocationSharing': true},
            {'bookingId': 'BK-5', 'name': 'E', 'pickupLocation': 'Guntur', 'liveLocationStatus': 'declined'},
            {'bookingId': 'BK-6', 'name': 'F', 'pickupLocation': 'Kodad', 'isBoarded': true},
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Auto-request · 01:00 PM'), findsOneWidget);
    expect(find.text('Waiting (Attempt 2)'), findsOneWidget);
    expect(find.text('No response yet'), findsOneWidget);
    expect(find.text('Sharing Live'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);
    expect(find.text('Boarded'), findsOneWidget);
    // 4 unboarded non-sharing passengers get Location button (A, B, C, E)
    expect(find.text('Location'), findsNWidgets(4));
  });
}
