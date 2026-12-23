import 'package:flutter/material.dart';
import '../../views/screens/customer/customer-common/customer_messages_screen.dart';
import '../../views/screens/customer/customer-event/event_booking_details_screen.dart';
import '../../views/screens/customer/customer-event/event_host_chat_screen.dart';
import '../../views/screens/customer/customer-ride/live_ride_tracking_screen_106.dart';
import '../../views/screens/customer/customer-ride/ride_awaiting_confirmation_screen.dart';
import '../../views/screens/customer/customer-ride/ride_confirmed_detail_screen_112.dart';
import '../../views/screens/customer/customer-stay-updated/customer_my_bookings_screen_updated.dart';
import '../../views/screens/customer/customer-stay/booking_details_screen_49.dart';
import '../../views/screens/customer/customer-stay/stay_event_booking_details_screen.dart';
import '../../views/screens/customer/customer-stay/stay_host_chat_screen.dart';
import '../../views/screens/customer/customer_collect_advance_screen.dart';
import '../../views/screens/driver/driver-main/driver_booking_requests_screen_99.dart';
import '../../views/screens/driver/driver-main/driver_messages_screen_88246846.dart';
import '../../views/screens/driver/driver-main/driver_ratings_screen_83.dart';
import '../../views/screens/driver/driver-main/driver_ride_management_screen_98.dart';
import '../../views/screens/driver/driver-main/driver_ride_start_details_screen_88.dart';
import '../../views/screens/shared/ride_messages_screen.dart';
import '../../views/screens/host_updated/host_bookings_list_screen.dart';
import '../../views/screens/host_updated/host_listings_screen.dart';
import '../../views/screens/host_updated/host_messages_screen.dart';

/// Centralized tap-to-navigate router for in-app notifications across
/// Customer, Driver, and Host modules.
class NotificationRouter {
  NotificationRouter._();

  static String _extractBookingId(Map<String, dynamic> notif) {
    final redirect = notif['redirect'];
    final metadata = notif['metadata'];
    String bookingId = notif['bookingId']?.toString() ?? '';
    if (bookingId.isEmpty && metadata is Map) {
      bookingId = metadata['bookingId']?.toString() ?? '';
    }
    if (redirect is Map && redirect['params'] is Map) {
      final params = redirect['params'] as Map;
      bookingId =
          params['bookingId']?.toString() ?? params['id']?.toString() ?? bookingId;
    }
    return bookingId.trim();
  }

  static bool _isEventBooking({
    required String bookingId,
    required String category,
    required String type,
    required String kind,
    required String screen,
    required String route,
  }) {
    final upperId = bookingId.toUpperCase();
    if (upperId.startsWith('EVENT')) return true;
    if (kind == 'event' || kind == 'banquet') return true;
    if (category.contains('event') || type.contains('event')) return true;
    if (screen == 'EventDetailsScreen' ||
        screen == 'EventBookingDetailsScreen' ||
        route.contains('/event')) {
      return true;
    }
    return false;
  }

  static bool _isStayBooking({
    required String bookingId,
    required String category,
    required String type,
    required String kind,
    required String screen,
    required String route,
  }) {
    final upperId = bookingId.toUpperCase();
    if (upperId.startsWith('STAY')) return true;
    if (kind == 'stay' || kind == 'heritage') return true;
    if (category.contains('stay') ||
        category.contains('hotel') ||
        type.contains('stay')) {
      return true;
    }
    if (screen == 'StayDetailsScreen' ||
        screen == 'CustomerBookingDetailsScreen' ||
        screen.toLowerCase().contains('stay') ||
        route.contains('/stay')) {
      return true;
    }
    return false;
  }

  /// Routes a tapped Customer notification by priority:
  /// 1. Advance Payment Request (`HOST_ADVANCE_PAYMENT_REQUEST`)
  /// 2. Messages / Chat (Event, Stay, or Ride)
  /// 3. OTP / explicit `StayEventBookingDetailsScreen`
  /// 4. Event Booking details
  /// 5. Stay Booking details
  /// 6. Ride lifecycle (pending / active / cancelled / confirmed)
  /// 7. [onFallback] detail bottom sheet (System, live_location_request, unknown)
  static void handleCustomerTap(
    BuildContext context,
    Map<String, dynamic> notif,
    VoidCallback onFallback,
  ) {
    final redirect = notif['redirect'] is Map ? notif['redirect'] as Map : null;
    final params = (redirect != null && redirect['params'] is Map)
        ? redirect['params'] as Map
        : null;
    final metadata = notif['metadata'] is Map ? notif['metadata'] as Map : null;

    final bookingId = _extractBookingId(notif);
    final rideId = _extractField(notif, const ['rideId']);
    final conversationId = _extractField(notif, const ['conversationId']);
    final propertyId = _extractField(notif, const ['propertyId']);
    final propertyName = _extractField(notif, const ['propertyName']);
    final category = (notif['category'] ?? '').toString().trim().toLowerCase();
    final type = (notif['type'] ?? '').toString().trim().toLowerCase();
    final metaType = (metadata?['type'] ?? '').toString().trim().toLowerCase();
    final kind = (metadata?['kind'] ??
            metadata?['bookingType'] ??
            params?['kind'] ??
            notif['kind'] ??
            '')
        .toString()
        .trim()
        .toLowerCase();
    final status =
        _extractField(notif, const ['status', 'bookingStatus']).toLowerCase();

    final screen = (redirect?['screen'] ?? '').toString().trim();
    final route = (redirect?['route'] ?? '').toString().trim().toLowerCase();
    final metaScreen = (metadata?['screen'] ?? '').toString().trim();

    // 1. Advance / Payment Request (MUST run before Event/Stay checks because
    //    bookingId often starts with EVENT or STAY.)
    if (category == 'payment' ||
        type.contains('advance') ||
        type.contains('payment_request') ||
        metaType.contains('advance') ||
        metaType.contains('payment_request') ||
        screen == 'CollectAdvanceScreen') {
      final requestId = _extractField(notif, const ['requestId']);
      final rawAmt = notif['amount'] ?? metadata?['amount'] ?? params?['amount'] ?? 0;
      final amount = double.tryParse(rawAmt.toString()) ?? 0.0;
      if (bookingId.isNotEmpty && requestId.isNotEmpty && amount > 0) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CustomerCollectAdvanceScreen(
              bookingId: bookingId,
              requestId: requestId,
              amount: amount,
              propertyName: propertyName,
            ),
          ),
        );
        return;
      }
    }

    // 2. Messages / Chat (Event, Stay, Ride, or inbox fallback)
    if (conversationId.isNotEmpty ||
        category == 'message' ||
        type == 'message_received' ||
        type == 'driver_message' ||
        type == 'driver_broadcast' ||
        screen == 'MessagesScreen' ||
        route.contains('/messages/') ||
        route.endsWith('/chat')) {
      final isEventChat = kind == 'event' || bookingId.toUpperCase().startsWith('EVENT');
      final isStayChat = kind == 'stay' ||
          bookingId.toUpperCase().startsWith('STAY') ||
          (propertyId.isNotEmpty && rideId.isEmpty);

      if (isEventChat) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventHostChatScreen(
              conversationId: conversationId.isNotEmpty ? conversationId : null,
              bookingId: bookingId.isNotEmpty ? bookingId : null,
              propertyId: propertyId.isNotEmpty ? propertyId : null,
              propertyTitle: propertyName.isNotEmpty ? propertyName : null,
            ),
          ),
        );
      } else if (isStayChat) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StayHostChatScreen(
              conversationId: conversationId.isNotEmpty ? conversationId : null,
              bookingId: bookingId.isNotEmpty ? bookingId : null,
              propertyId: propertyId.isNotEmpty ? propertyId : null,
              propertyTitle: propertyName.isNotEmpty ? propertyName : null,
            ),
          ),
        );
      } else if (conversationId.isNotEmpty) {
        final rawName = _extractField(
          notif,
          const ['driverName', 'hostName', 'propertyName', 'senderName'],
        );
        final contactName = rawName.isNotEmpty ? rawName : 'Chat';
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RideMessagesScreen(
              conversationId: conversationId,
              bookingId: bookingId.isNotEmpty ? bookingId : null,
              rideId: rideId.isNotEmpty ? rideId : null,
              contactName: contactName,
              contactInitials: _initialsForName(contactName),
              isDriver: false,
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CustomerMessagesScreen()),
        );
      }
      return;
    }

    // 3. Post-booking Stay / Event OTP_TRIGGERED or explicit screen target
    if ((screen == 'StayEventBookingDetailsScreen' ||
            metaScreen == 'StayEventBookingDetailsScreen' ||
            type == 'otp_triggered' ||
            metaType == 'otp_triggered') &&
        bookingId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StayEventBookingDetailsScreen(bookingId: bookingId),
        ),
      );
      return;
    }

    // 4. Event Booking details
    if (_isEventBooking(
      bookingId: bookingId,
      category: category,
      type: type,
      kind: kind,
      screen: screen,
      route: route,
    )) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventBookingDetailsScreen(
            bookingId: bookingId.isNotEmpty ? bookingId : null,
          ),
        ),
      );
      return;
    }

    // 5. Stay Booking details (checked before generic Ride bookingId so STAY...
    //    never hits Ride Pass APIs)
    if (_isStayBooking(
      bookingId: bookingId,
      category: category,
      type: type,
      kind: kind,
      screen: screen,
      route: route,
    )) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerBookingDetailsScreen(
            bookingId: bookingId.isNotEmpty ? bookingId : null,
          ),
        ),
      );
      return;
    }

    // Keep live location consent popups and system announcements in fallback
    if (type == 'live_location_request' ||
        metaType == 'live_location_request' ||
        screen == 'LiveLocationConsentPopup' ||
        category == 'system') {
      onFallback();
      return;
    }

    // 6. Ride notifications (lifecycle-aware)
    if (bookingId.isNotEmpty ||
        category.contains('ride') ||
        screen == 'TripDetailsScreen' ||
        route.contains('/pass') ||
        route.contains('/confirmation')) {
      if (type == 'booking_pending' || metaType == 'booking_pending' || status == 'pending') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RideAwaitingConfirmationScreen(
              bookingId: bookingId.isNotEmpty ? bookingId : null,
            ),
          ),
        );
        return;
      }

      if (status == 'in_progress' || status == 'active' || status == 'started') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LiveRideTrackingScreen(
              bookingId: bookingId.isNotEmpty ? bookingId : null,
            ),
          ),
        );
        return;
      }

      if (type == 'ride_cancelled_by_driver' ||
          type == 'booking_declined' ||
          status == 'cancelled' ||
          status == 'declined') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const CustomerMyBookingsScreenUpdated(
              initialTabIndex: 4,
            ),
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RideConfirmedDetailScreen112(
            bookingId: bookingId,
            bookingData: notif['raw'] is Map<String, dynamic>
                ? notif['raw'] as Map<String, dynamic>
                : notif,
          ),
        ),
      );
      return;
    }

    // 7. Fallback to detail bottom sheet
    onFallback();
  }

  static String _extractField(Map<String, dynamic> notif, List<String> keys) {
    final metadata = notif['metadata'];
    final redirect = notif['redirect'];
    final params = (redirect is Map && redirect['params'] is Map)
        ? redirect['params'] as Map
        : null;

    for (final key in keys) {
      final top = notif[key]?.toString().trim() ?? '';
      if (top.isNotEmpty) return top;
      if (metadata is Map) {
        final metaVal = metadata[key]?.toString().trim() ?? '';
        if (metaVal.isNotEmpty) return metaVal;
      }
      if (params != null) {
        final paramVal = params[key]?.toString().trim() ?? '';
        if (paramVal.isNotEmpty) return paramVal;
      }
    }
    return '';
  }

  static String _initialsForName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'CH';
    return parts.map((p) => p[0]).join().toUpperCase();
  }

  static void _pushDriverRide(
    BuildContext context, {
    required String rideId,
    String origin = '',
    String destination = '',
    int fallbackTabIndex = 1,
  }) {
    if (rideId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DriverRideStartDetailsScreen(
            rideId: rideId,
            origin: origin.isNotEmpty ? origin : null,
            destination: destination.isNotEmpty ? destination : null,
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DriverRideManagementScreen(
          initialTabIndex: fallbackTabIndex,
        ),
      ),
    );
  }

  /// Routes a tapped Driver notification based on backend `category`, `type`,
  /// `metadata`, and `redirect` fields. Deprecated detour requests, Payment
  /// notices (no online payment in ride module), live-location status notices,
  /// and general announcements flow through [onFallback].
  static void handleDriverTap(
    BuildContext context,
    Map<String, dynamic> notif,
    VoidCallback onFallback,
  ) {
    final metadata = notif['metadata'] is Map ? notif['metadata'] as Map : null;
    final redirect = notif['redirect'] is Map ? notif['redirect'] as Map : null;
    final params =
        (redirect != null && redirect['params'] is Map) ? redirect['params'] as Map : null;

    final category = (notif['category'] ?? '').toString().trim().toLowerCase();
    final type = (notif['type'] ?? '').toString().trim().toLowerCase();
    final metaType = (metadata?['type'] ?? '').toString().trim().toLowerCase();
    final screen = (redirect?['screen'] ?? '').toString().trim();

    final bookingId = _extractBookingId(notif);
    final rideId = _extractField(notif, const ['rideId']);
    final conversationId = _extractField(notif, const ['conversationId']);
    final boardingPin = _extractField(notif, const ['boardingPin']);
    final origin = _extractField(notif, const ['from', 'pickup', 'pickupLocation']);
    final destination =
        _extractField(notif, const ['to', 'destination', 'destinationLocation']);

    final requiresApproval = metadata?['requiresApproval'] == true ||
        params?['requiresApproval'] == true ||
        notif['requiresApproval'] == true;
    final canStartRide =
        metadata?['canStartRide'] == true || params?['canStartRide'] == true;

    // 1. Messages (Passenger, Admin, Support)
    if (conversationId.isNotEmpty ||
        category == 'message' ||
        type == 'message_received' ||
        screen == 'MessagesScreen') {
      if (conversationId.isNotEmpty) {
        final rawName = _extractField(
          notif,
          const ['customerName', 'passengerName', 'adminName'],
        );
        final contactName = rawName.isNotEmpty ? rawName : 'Chat';
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RideMessagesScreen(
              conversationId: conversationId,
              bookingId: bookingId.isNotEmpty ? bookingId : null,
              rideId: rideId.isNotEmpty ? rideId : null,
              contactName: contactName,
              contactInitials: _initialsForName(contactName),
              isDriver: true,
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const DriverMessagesScreen88246846(
              initialTabIndex: 0,
            ),
          ),
        );
      }
      return;
    }

    // 2. Pre-Trip 1H Alarm
    if (type == 'pre_trip_1h_alarm' || metaType == 'pre_trip_1h_alarm') {
      _pushDriverRide(
        context,
        rideId: rideId,
        origin: origin,
        destination: destination,
        fallbackTabIndex: canStartRide ? 0 : 1,
      );
      return;
    }

    // 3. Booking cancelled by customer -> View Rides (Upcoming tab)
    if (type == 'booking_cancelled') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DriverRideManagementScreen(initialTabIndex: 1),
        ),
      );
      return;
    }

    // 4. Booking confirmed / instant -> View Rides (Upcoming tab)
    if (type == 'booking_confirmed' || boardingPin.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DriverRideManagementScreen(initialTabIndex: 1),
        ),
      );
      return;
    }

    // 5. Booking request / received / review-required -> Booking request tab
    if (type == 'booking_received' ||
        type == 'booking_request' ||
        type == 'new_booking' ||
        requiresApproval) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DriverBookingRequestsScreen(initialTabIndex: 0),
        ),
      );
      return;
    }

    // 6. Rating received
    if (category == 'rating') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DriverRatingsScreen(
            rideId: rideId.isNotEmpty ? rideId : null,
          ),
        ),
      );
      return;
    }

    // 7. Fallback detail sheet (Payment, live location status, deprecated detour, system/support)
    onFallback();
  }

  /// Routes a tapped Host notification to Messages, Bookings, Listings, or
  /// [onFallback] detail sheet.
  static void handleHostTap(
    BuildContext context,
    Map<String, dynamic> notif,
    VoidCallback onFallback,
  ) {
    final category = (notif['category'] ?? '').toString().trim().toLowerCase();
    final type = (notif['type'] ?? '').toString().trim().toLowerCase();

    if (category == 'message' ||
        type.contains('message') ||
        type.contains('inquiry')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HostMessagesScreen()),
      );
      return;
    }

    if (category == 'booking' ||
        type.contains('booking') ||
        type.contains('confirmed') ||
        type.contains('reminder')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HostBookingsListScreen()),
      );
      return;
    }

    if (type.contains('listing') || type.contains('property')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => HostListingsScreen(onAdd: () async {}),
        ),
      );
      return;
    }

    onFallback();
  }
}
