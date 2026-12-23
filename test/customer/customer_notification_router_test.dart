import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/core/navigation/notification_router.dart';
import 'package:zaatra_app/views/screens/customer/customer-common/customer_messages_screen.dart';
import 'package:zaatra_app/views/screens/customer/customer-event/event_booking_details_screen.dart';
import 'package:zaatra_app/views/screens/customer/customer-event/event_host_chat_screen.dart';
import 'package:zaatra_app/views/screens/customer/customer-ride/live_ride_tracking_screen_106.dart';
import 'package:zaatra_app/views/screens/customer/customer-ride/ride_awaiting_confirmation_screen.dart';
import 'package:zaatra_app/views/screens/customer/customer-ride/ride_confirmed_detail_screen_112.dart';
import 'package:zaatra_app/views/screens/customer/customer-stay-updated/customer_my_bookings_screen_updated.dart';
import 'package:zaatra_app/views/screens/customer/customer-stay/booking_details_screen_49.dart';
import 'package:zaatra_app/views/screens/customer/customer-stay/stay_event_booking_details_screen.dart';
import 'package:zaatra_app/views/screens/customer/customer-stay/stay_host_chat_screen.dart';
import 'package:zaatra_app/views/screens/customer/customer_collect_advance_screen.dart';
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
              onPressed: () => NotificationRouter.handleCustomerTap(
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

  testWidgets('EVENT advance payment request opens CustomerCollectAdvanceScreen (not Event details)',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Payment',
      'type': 'HOST_ADVANCE_PAYMENT_REQUEST',
      'redirect': {
        'screen': 'CollectAdvanceScreen',
        'route': '/bookings/EVENT-201/payment-requests',
        'params': {
          'requestId': 'REQ-901',
          'bookingId': 'EVENT-201',
          'amount': 45750,
          'kind': 'event',
        },
      },
      'metadata': {
        'type': 'HOST_ADVANCE_PAYMENT_REQUEST',
        'requestId': 'REQ-901',
        'bookingId': 'EVENT-201',
        'confirmId': 'CONF-201',
        'amount': 45750,
        'propertyName': 'Grand Royal Convention',
        'kind': 'event',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<CustomerCollectAdvanceScreen>(
      find.byType(CustomerCollectAdvanceScreen),
    );
    expect(screen.bookingId, 'EVENT-201');
    expect(screen.requestId, 'REQ-901');
    expect(screen.amount, 45750);
    expect(screen.propertyName, 'Grand Royal Convention');
  });

  testWidgets('legacy STAY advance payment (type system + metadata.type) opens CustomerCollectAdvanceScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Payment',
      'type': 'system',
      'metadata': {
        'type': 'HOST_ADVANCE_PAYMENT_REQUEST',
        'requestId': 'REQ-902',
        'bookingId': 'STAY-104',
        'amount': 5000,
        'propertyName': 'The Luxury Resort',
        'kind': 'stay',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<CustomerCollectAdvanceScreen>(
      find.byType(CustomerCollectAdvanceScreen),
    );
    expect(screen.bookingId, 'STAY-104');
    expect(screen.requestId, 'REQ-902');
  });

  testWidgets('Stay message notification opens StayHostChatScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Message',
      'type': 'message_received',
      'metadata': {
        'conversationId': 'HCONV-PROP-101',
        'bookingId': '',
        'rideId': '',
        'propertyId': 'PROP-101',
        'propertyName': 'The Luxury Resort',
        'kind': 'stay',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<StayHostChatScreen>(
      find.byType(StayHostChatScreen),
    );
    expect(screen.conversationId, 'HCONV-PROP-101');
    expect(screen.propertyId, 'PROP-101');
    expect(screen.propertyTitle, 'The Luxury Resort');
  });

  testWidgets('Event message notification opens EventHostChatScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Message',
      'type': 'message_received',
      'metadata': {
        'conversationId': 'HCONV-EV-201',
        'bookingId': 'EVENT-201',
        'propertyId': 'PROP-201',
        'propertyName': 'Royal Hall',
        'kind': 'event',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<EventHostChatScreen>(
      find.byType(EventHostChatScreen),
    );
    expect(screen.conversationId, 'HCONV-EV-201');
    expect(screen.bookingId, 'EVENT-201');
  });

  testWidgets('Ride message notification with conversationId opens RideMessagesScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Message',
      'type': 'driver_message',
      'metadata': {
        'conversationId': 'CONV-R-1',
        'bookingId': 'BK-RIDE-1',
        'rideId': 'RD-1',
        'driverName': 'Suresh Rao',
        'kind': 'ride',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<RideMessagesScreen>(
      find.byType(RideMessagesScreen),
    );
    expect(screen.conversationId, 'CONV-R-1');
    expect(screen.contactName, 'Suresh Rao');
    expect(screen.contactInitials, 'SR');
    expect(screen.isDriver, isFalse);
  });

  testWidgets('Message notification without conversationId or kind opens CustomerMessagesScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Message',
      'type': 'message_received',
      'metadata': {},
    });
    expect(fallback, isFalse);
    expect(find.byType(CustomerMessagesScreen), findsOneWidget);
  });

  testWidgets('OTP_TRIGGERED opens StayEventBookingDetailsScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'OTP_TRIGGERED',
      'redirect': {
        'screen': 'StayEventBookingDetailsScreen',
        'route': '/bookings/STAY-104/details',
        'params': {'bookingId': 'STAY-104', 'otpNumber': 1, 'kind': 'stay'},
      },
      'metadata': {
        'type': 'OTP_TRIGGERED',
        'kind': 'stay',
        'bookingId': 'STAY-104',
        'otpNumber': 1,
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<StayEventBookingDetailsScreen>(
      find.byType(StayEventBookingDetailsScreen),
    );
    expect(screen.bookingId, 'STAY-104');
  });

  testWidgets('event_booking_confirmed opens EventBookingDetailsScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'event_booking_confirmed',
      'metadata': {
        'kind': 'event',
        'bookingId': 'EVENT-301',
        'propertyId': 'PROP-301',
        'status': 'confirmed',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<EventBookingDetailsScreen>(
      find.byType(EventBookingDetailsScreen),
    );
    expect(screen.bookingId, 'EVENT-301');
  });

  testWidgets('stay_confirmed opens CustomerBookingDetailsScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'stay_confirmed',
      'metadata': {
        'kind': 'stay',
        'bookingId': 'STAY-105',
        'propertyId': 'PROP-101',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<CustomerBookingDetailsScreen>(
      find.byType(CustomerBookingDetailsScreen),
    );
    expect(screen.bookingId, 'STAY-105');
  });

  testWidgets('booking_pending opens RideAwaitingConfirmationScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'booking_pending',
      'metadata': {
        'kind': 'ride',
        'bookingId': 'BK-RIDE-200',
        'rideId': 'RD-20',
        'status': 'pending',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<RideAwaitingConfirmationScreen>(
      find.byType(RideAwaitingConfirmationScreen),
    );
    expect(screen.bookingId, 'BK-RIDE-200');
  });

  testWidgets('in_progress ride notification opens LiveRideTrackingScreen',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Ride',
      'type': 'PRE_TRIP_1H_ALARM',
      'metadata': {
        'kind': 'ride',
        'bookingId': 'BK-RIDE-201',
        'rideId': 'RD-21',
        'status': 'in_progress',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<LiveRideTrackingScreen>(
      find.byType(LiveRideTrackingScreen),
    );
    expect(screen.bookingId, 'BK-RIDE-201');
  });

  testWidgets('ride_cancelled_by_driver opens CustomerMyBookingsScreenUpdated Cancelled tab',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Ride',
      'type': 'ride_cancelled_by_driver',
      'metadata': {
        'kind': 'ride',
        'bookingId': 'BK-RIDE-202',
        'rideId': 'RD-22',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<CustomerMyBookingsScreenUpdated>(
      find.byType(CustomerMyBookingsScreenUpdated),
    );
    expect(screen.initialTabIndex, 4);
  });

  testWidgets('booking_confirmed opens RideConfirmedDetailScreen112',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Booking',
      'type': 'booking_confirmed',
      'metadata': {
        'kind': 'ride',
        'bookingId': 'BK-RIDE-101',
        'rideId': 'RD-10',
        'status': 'confirmed',
      },
    });
    expect(fallback, isFalse);
    final screen = tester.widget<RideConfirmedDetailScreen112>(
      find.byType(RideConfirmedDetailScreen112),
    );
    expect(screen.bookingId, 'BK-RIDE-101');
  });

  testWidgets('live_location_request calls fallback',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'Ride',
      'type': 'live_location_request',
      'metadata': {'bookingId': 'BK-RIDE-300', 'rideId': 'RD-30'},
    });
    expect(fallback, isTrue);
  });

  testWidgets('System heritage notification calls fallback',
      (tester) async {
    final fallback = await pumpAndTap(tester, {
      'category': 'System',
      'type': 'system',
      'redirect': {'screen': 'NotificationsScreen', 'route': '/notifications', 'params': {}},
      'metadata': {},
    });
    expect(fallback, isTrue);
  });
}
