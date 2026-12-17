import 'package:flutter/material.dart';
import '../../views/screens/customer/customer-ride/ride_confirmed_detail_screen_112.dart';
import '../../views/screens/customer/customer-stay/booking_details_screen_49.dart';
import '../../views/screens/customer/customer_collect_advance_screen.dart';
import '../../views/screens/driver/driver-main/driver_my_ride_screen_30.dart';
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

  static bool _isStayOrEventBooking({
    required String bookingId,
    required String category,
    required String type,
    required String kind,
    required String screen,
    required String route,
  }) {
    final upperId = bookingId.toUpperCase();
    if (upperId.startsWith('STAY') || upperId.startsWith('EVENT')) {
      return true;
    }
    if (kind == 'stay' || kind == 'event' || kind == 'banquet' || kind == 'heritage') {
      return true;
    }
    if (category.contains('stay') ||
        category.contains('hotel') ||
        category.contains('event') ||
        type.contains('stay') ||
        type.contains('event')) {
      return true;
    }
    if (screen.toLowerCase().contains('stay') ||
        screen == 'CustomerBookingDetailsScreen' ||
        route.contains('/stay') ||
        route.contains('/event')) {
      return true;
    }
    return false;
  }

  /// Routes a tapped Customer notification to Stay/Event, Advance Payment,
  /// Ride Pass/Details, or [onFallback] detail sheet.
  static void handleCustomerTap(
    BuildContext context,
    Map<String, dynamic> notif,
    VoidCallback onFallback,
  ) {
    final redirect = notif['redirect'];
    final metadata = notif['metadata'];
    final bookingId = _extractBookingId(notif);
    final category = (notif['category'] ?? '').toString().trim().toLowerCase();
    final type = (notif['type'] ?? '').toString().trim().toLowerCase();
    final kind = (metadata is Map ? (metadata['kind'] ?? metadata['bookingType'] ?? '') : '')
        .toString()
        .trim()
        .toLowerCase();

    String screen = '';
    String route = '';
    if (redirect is Map) {
      screen = (redirect['screen'] ?? '').toString();
      route = (redirect['route'] ?? '').toString();
    }

    // 1. Check Stay / Event BEFORE generic bookingId so STAY... never hits Ride Pass APIs
    if (_isStayOrEventBooking(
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

    // 2. Check Advance / Payment Request
    if (category == 'payment' ||
        type.contains('advance') ||
        type.contains('payment_request')) {
      final requestId = (notif['requestId'] ??
              (metadata is Map ? metadata['requestId'] : null) ??
              '')
          .toString();
      final rawAmt = notif['amount'] ??
          (metadata is Map ? metadata['amount'] : null) ??
          0;
      final amount = double.tryParse(rawAmt.toString()) ?? 0.0;
      if (bookingId.isNotEmpty && requestId.isNotEmpty && amount > 0) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CustomerCollectAdvanceScreen(
              bookingId: bookingId,
              requestId: requestId,
              amount: amount,
              propertyName: (notif['propertyName'] ??
                      (metadata is Map ? metadata['propertyName'] : null) ??
                      '')
                  .toString(),
            ),
          ),
        );
        return;
      }
    }

    // 3. Ride booking / Pass / Confirmation
    if (bookingId.isNotEmpty ||
        category.contains('ride') ||
        screen == 'TripDetailsScreen' ||
        route.contains('/pass') ||
        route.contains('/confirmation')) {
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

    // 4. Fallback to detail bottom sheet
    onFallback();
  }

  /// Routes a tapped Driver notification. Detour/doorstep and generic details
  /// continue to flow through [onFallback].
  static void handleDriverTap(
    BuildContext context,
    Map<String, dynamic> notif,
    VoidCallback onFallback,
  ) {
    final type = (notif['type'] ?? notif['category'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    if (type.contains('booking_request') || type.contains('new_booking')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DriverMyRideScreen()),
      );
      return;
    }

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
