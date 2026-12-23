import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/core/navigation/notification_router.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_booking_requests_screen_99.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_messages_screen_88246846.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_ratings_screen_83.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_ride_management_screen_98.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_ride_start_details_screen_88.dart';
import 'package:zaatra_app/views/screens/shared/ride_messages_screen.dart';

void main() {
  Future<bool> pumpAndTap(
    WidgetTester tester,
    Map<String, dynamic> notif,
  ) async {
    var fallbackCalled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => NotificationRouter.handleDriverTap(
                context,
                notif,
                () => fallbackCalled = true,
              ),
              child: const Text('Tap'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    return fallbackCalled;
  }

  testWidgets('message notification with conversationId opens RideMessagesScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Message',
      'type': 'message_received',
      'metadata': {
        'conversationId': 'CONV-8821',
        'bookingId': 'BK-90421',
        'rideId': 'RD-30112',
        'customerName': 'Ravi Kumar',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<RideMessagesScreen>(find.byType(RideMessagesScreen));
    expect(screen.conversationId, 'CONV-8821');
    expect(screen.bookingId, 'BK-90421');
    expect(screen.rideId, 'RD-30112');
    expect(screen.contactName, 'Ravi Kumar');
    expect(screen.contactInitials, 'RK');
    expect(screen.isDriver, isTrue);
  });

  testWidgets('admin/support system message with conversationId opens RideMessagesScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Support',
      'type': 'system',
      'metadata': {
        'conversationId': 'CONV-SUP-1',
        'adminName': 'Zaatra Support',
      },
    });
    expect(fallback, isFalse);
    expect(find.byType(RideMessagesScreen), findsOneWidget);
  });

  testWidgets('message notification without conversationId opens DriverMessagesScreen88246846',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Message',
      'type': 'message_received',
      'metadata': {},
    });
    expect(fallback, isFalse);
    expect(find.byType(DriverMessagesScreen88246846), findsOneWidget);
  });

  testWidgets('PRE_TRIP_1H_ALARM with rideId opens DriverRideStartDetailsScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Ride',
      'type': 'PRE_TRIP_1H_ALARM',
      'metadata': {
        'rideId': 'RD-555',
        'canStartRide': true,
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverRideStartDetailsScreen>(
      find.byType(DriverRideStartDetailsScreen),
    );
    expect(screen.rideId, 'RD-555');
  });

  testWidgets('PRE_TRIP_1H_ALARM without rideId opens DriverRideManagementScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Ride',
      'type': 'PRE_TRIP_1H_ALARM',
      'metadata': {'canStartRide': true},
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverRideManagementScreen>(
      find.byType(DriverRideManagementScreen),
    );
    expect(screen.initialTabIndex, 0);
  });

  testWidgets('booking_cancelled with rideId opens View Rides (Upcoming tab)',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'booking_cancelled',
      'metadata': {
        'bookingId': 'BK-123',
        'rideId': 'RD-789',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverRideManagementScreen>(
      find.byType(DriverRideManagementScreen),
    );
    expect(screen.initialTabIndex, 1);
  });

  testWidgets('booking_confirmed with rideId opens View Rides (Upcoming tab)',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'booking_confirmed',
      'metadata': {
        'bookingId': 'BK-124',
        'rideId': 'RD-790',
        'from': 'Vijayawada',
        'to': 'Hyderabad',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverRideManagementScreen>(
      find.byType(DriverRideManagementScreen),
    );
    expect(screen.initialTabIndex, 1);
  });

  testWidgets('instant booking (type system + boardingPin) opens View Rides (Upcoming tab)',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'system',
      'metadata': {
        'bookingId': 'BK-125',
        'rideId': 'RD-791',
        'boardingPin': '4821',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverRideManagementScreen>(
      find.byType(DriverRideManagementScreen),
    );
    expect(screen.initialTabIndex, 1);
  });

  testWidgets('booking_cancelled without rideId opens Upcoming rides tab',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'booking_cancelled',
      'metadata': {'bookingId': 'BK-123'},
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverRideManagementScreen>(
      find.byType(DriverRideManagementScreen),
    );
    expect(screen.initialTabIndex, 1);
  });

  testWidgets('booking_received opens DriverBookingRequestsScreen tab 0',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'booking_received',
      'metadata': {
        'bookingId': 'BK-90421',
        'rideId': 'RD-30112',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverBookingRequestsScreen>(
      find.byType(DriverBookingRequestsScreen),
    );
    expect(screen.initialTabIndex, 0);
  });

  testWidgets('review-required booking (type system + requiresApproval) opens requests tab 0',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'system',
      'metadata': {
        'bookingId': 'BK-90422',
        'rideId': 'RD-30113',
        'requiresApproval': true,
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<DriverBookingRequestsScreen>(
      find.byType(DriverBookingRequestsScreen),
    );
    expect(screen.initialTabIndex, 0);
  });

  testWidgets('Rating notification (type system + category Rating) opens DriverRatingsScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Rating',
      'type': 'system',
      'metadata': {
        'rating': 5,
        'reviewId': 'REV-1',
        'bookingId': 'BK-12',
      },
    });
    expect(fallback, isFalse);
    expect(find.byType(DriverRatingsScreen), findsOneWidget);
  });

  testWidgets('Payment notification falls back to detail sheet (no payment in ride module)',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Payment',
      'type': 'system',
      'metadata': {'amount': 500, 'rideId': 'RD-1'},
    });
    expect(fallback, isTrue);
  });

  testWidgets('deprecated detour notification falls back to detail sheet',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'system',
      'metadata': {
        'requestId': 'DET-1',
        'rideId': 'RD-1',
        'detourDistanceKm': 14.5,
        'extraDetourPay': 180,
      },
    });
    expect(fallback, isTrue);
  });

  testWidgets('passenger_location_consent falls back to detail sheet',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Ride',
      'type': 'passenger_location_consent',
      'metadata': {},
    });
    expect(fallback, isTrue);
  });
}
