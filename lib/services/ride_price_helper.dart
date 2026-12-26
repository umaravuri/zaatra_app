import '../models/customer_booking_model.dart';

/// Shared pricing display helpers for Driver "My Rides" and Customer ride cards.
///
/// Door-to-door / whole-car rides display per-ride pricing (`/ride` or
/// `Cost Per Ride`). Shared rides display per-seat pricing (`/seat` or
/// `Cost Per Seat`).
class RidePriceHelper {
  RidePriceHelper._();

  /// Returns `true` when the raw ride/booking map represents a door-to-door
  /// or whole-car ride using the same field conventions as `RideDriver.fromJson`.
  static bool isDoorToDoorRide(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) return false;

    final rawRideType = (json['rideType'] ??
            json['bookingType'] ??
            json['rideBookingCategory'] ??
            (json['driverPreferences'] is Map ? json['driverPreferences']['rideType'] : null) ??
            (json['preferences'] is Map ? json['preferences']['rideType'] : null) ??
            '')
        .toString()
        .toLowerCase()
        .trim();

    if (rawRideType == 'door_to_door' ||
        rawRideType == 'door-to-door' ||
        rawRideType.contains('door')) {
      return true;
    }

    final pricingType = (json['pricingType'] ??
            (json['pricing'] is Map ? json['pricing']['pricingType'] : null) ??
            '')
        .toString()
        .toLowerCase()
        .trim();

    return json['isWholeCar'] == true ||
        json['isWholeCarOnly'] == true ||
        pricingType == 'whole_vehicle' ||
        json['acceptDoorToDoorRequest'] == true ||
        json['acceptDoorToDoor'] == true ||
        json['isDoorstepAllowed'] == true ||
        json['offerDoorstepPickupDrop'] == true ||
        json['doorstepPickupAllowed'] == true ||
        json['doorstepAllowed'] == true ||
        json['doorstepPickupDrop'] == true ||
        (json['driverPreferences'] is Map && json['driverPreferences']['acceptDoorToDoor'] == true) ||
        (json['preferences'] is Map &&
            (json['preferences']['doorstepPickupDrop'] == true ||
                json['preferences']['isDoorstepAllowed'] == true ||
                json['preferences']['offerDoorstepPickupDrop'] == true));
  }

  /// Returns `true` when a [CustomerBookingItem] is a door-to-door / whole-car ride.
  static bool isDoorToDoorBooking(CustomerBookingItem booking) {
    final category = booking.rideBookingCategory.toLowerCase().trim();
    return booking.isWholeCar ||
        category == 'door_to_door' ||
        category == 'door-to-door' ||
        category.contains('door') ||
        isDoorToDoorRide(booking.rawJson) ||
        isDoorToDoorRide(booking.driverPreferences);
  }

  /// Label for customer ride cards (`Cost Per Ride` vs `Cost Per Seat`).
  static String costLabelForBooking(CustomerBookingItem booking) {
    return isDoorToDoorBooking(booking) ? 'Cost Per Ride' : 'Cost Per Seat';
  }

  /// Formats the price badge on Driver "My Rides" screens (34 & 98).
  ///
  /// - Door-to-door / whole-car: prefers `wholeCarPrice` / `totalPrice` (or
  ///   `price` when `pricingType == 'whole_vehicle'`) formatted as `₹X/ride`.
  ///   If only `priceFormatted` is provided, rewrites any `/seat` or `per seat`
  ///   suffix to `/ride`.
  /// - Shared ride: returns `priceFormatted` as-is when provided, or
  ///   `₹X/seat` when `price` is present, otherwise `'--'`.
  static String formatDriverMyRidePrice(Map<String, dynamic> ride) {
    if (isDoorToDoorRide(ride)) {
      final pricingMap = ride['pricing'] is Map ? ride['pricing'] as Map : null;
      final pricingType = (ride['pricingType'] ?? pricingMap?['pricingType'] ?? '')
          .toString()
          .toLowerCase()
          .trim();

      final explicitRideTotal = _parsePositiveAmount(ride['wholeCarPrice']) ??
          _parsePositiveAmount(ride['totalPrice']) ??
          _parsePositiveAmount(pricingMap?['wholeCarPrice']) ??
          _parsePositiveAmount(pricingMap?['totalPrice']) ??
          (pricingType == 'whole_vehicle' ? _parsePositiveAmount(ride['price']) : null);

      if (explicitRideTotal != null) {
        return '₹${_formatAmount(explicitRideTotal)}/ride';
      }

      final rawFormatted = ride['priceFormatted']?.toString().trim() ?? '';
      if (rawFormatted.isNotEmpty) {
        final replaced = rawFormatted.replaceAll(
          RegExp(r'(\s*/\s*seat\b|\s+per\s+seat\b)', caseSensitive: false),
          '/ride',
        );
        if (replaced != rawFormatted) return replaced;
        if (RegExp(r'/ride\b', caseSensitive: false).hasMatch(replaced)) {
          return replaced;
        }
        return '$replaced/ride';
      }

      final fallbackPrice = _parsePositiveAmount(ride['price']);
      if (fallbackPrice != null) {
        return '₹${_formatAmount(fallbackPrice)}/ride';
      }
      return '--';
    }

    final rawFormatted = ride['priceFormatted']?.toString().trim() ?? '';
    if (rawFormatted.isNotEmpty) return rawFormatted;

    final rawPrice = ride['price'];
    if (rawPrice != null) {
      final parsed = _parsePositiveAmount(rawPrice);
      if (parsed != null) return '₹${_formatAmount(parsed)}/seat';
      final s = rawPrice.toString().trim();
      if (s.isNotEmpty) return '₹$s/seat';
    }
    return '--';
  }

  static double? _parsePositiveAmount(dynamic value) {
    if (value == null) return null;
    if (value is num) return value > 0 ? value.toDouble() : null;
    final cleaned = value.toString().replaceAll(RegExp(r'[^0-9.]'), '');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  static String _formatAmount(double amount) {
    return amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
  }
}
