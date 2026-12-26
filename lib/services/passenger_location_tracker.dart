import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'ride_service.dart';
import 'ride_socket_service.dart';

/// Shared helper: strip `#` and whitespace from booking/ride IDs.
String cleanLocationId(dynamic raw) =>
    (raw ?? '').toString().replaceAll('#', '').trim();

/// Shared driver helper: calls `request-location` and returns a snackbar-ready result.
Future<({bool success, String message, Map<String, dynamic> response})>
    requestPassengerLocationWithFeedback({
  required String rideId,
  required Map<String, dynamic> passenger,
}) async {
  final rId = cleanLocationId(rideId);
  final bId = cleanLocationId(passenger['bookingId'] ?? passenger['id']);
  final name = (passenger['name'] ?? passenger['passengerName'] ?? 'Passenger').toString();
  if (rId.isEmpty || bId.isEmpty) {
    return (success: false, message: 'Missing ride or booking ID.', response: const <String, dynamic>{});
  }

  final res = await RideService.requestPassengerLocation(rId, bId);
  final apiMsg = (res['message'] ?? '').toString().trim();
  if (res['success'] == true) {
    return (
      success: true,
      message: apiMsg.isNotEmpty ? apiMsg : 'Live location request sent to $name.',
      response: res,
    );
  }

  final code = (res['code'] ?? res['error'] ?? '').toString().toUpperCase();
  final retrySecs = res['retryAfterSeconds'];
  final fallback = code == 'DECLINE_COOLDOWN_ACTIVE' && retrySecs != null
      ? '$name recently declined. Call/message them or retry in ${(retrySecs is num ? (retrySecs / 60).ceil() : retrySecs)} min.'
      : (code == 'DECLINE_RETRY_LIMIT_REACHED'
          ? 'Manual retry limit reached for $name. Please call or message them.'
          : 'Could not request location from $name.');
  return (
    success: false,
    message: apiMsg.isNotEmpty ? apiMsg : fallback,
    response: res,
  );
}

/// Singleton managing the passenger's single 1-minute live GPS sharing loop per booking.
///
/// Uses `geolocator`'s built-in Android foreground notification config so updates
/// survive screen lock / backgrounding without requiring extra native plugins.
class PassengerLocationTracker {
  PassengerLocationTracker._();
  static final PassengerLocationTracker instance = PassengerLocationTracker._();

  static const Duration _updateInterval = Duration(minutes: 1);

  final Map<String, Timer> _timers = {};
  final ValueNotifier<Set<String>> activeBookingIds =
      ValueNotifier<Set<String>>(<String>{});

  bool isTracking(String bookingId) =>
      _timers.containsKey(cleanLocationId(bookingId));

  /// Single shared GPS service & permission check used by popup and Booking Details.
  Future<({bool ready, String? message, bool openAppSettings})> ensureGpsReady(
    String driverName,
  ) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return (
        ready: false,
        message:
            'Please turn on your device Location/GPS to share your live location with $driverName.',
        openAppSettings: false,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return (
        ready: false,
        message:
            'Location permission is required to share your live location with $driverName.',
        openAppSettings: false,
      );
    }
    if (permission == LocationPermission.deniedForever) {
      return (
        ready: false,
        message:
            'Location permission is permanently denied. Please enable it in App Settings to share with $driverName.',
        openAppSettings: true,
      );
    }
    return (ready: true, message: null, openAppSettings: false);
  }

  LocationSettings _buildLocationSettings(String? driverName) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final subtitle = (driverName != null && driverName.trim().isNotEmpty)
          ? 'Sharing live location with ${driverName.trim()} until boarding'
          : 'Sharing live location with your driver until boarding';
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: _updateInterval,
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'Zaatra Live Location Active',
          notificationText: subtitle,
          enableWakeLock: true,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.otherNavigation,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 0);
  }

  /// Fetches a GPS fix once (assumes permission/service already checked or best-effort).
  Future<Position?> fetchCurrentPosition({String? driverName}) async {
    try {
      final check = await ensureGpsReady(driverName ?? 'your driver');
      if (!check.ready) return null;
      return await Geolocator.getCurrentPosition(
        locationSettings: _buildLocationSettings(driverName),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  /// Starts (or replaces) the single 1-minute GPS push loop for [bookingId].
  Future<void> startTracking({
    required String bookingId,
    String? driverName,
    Position? initialPosition,
    bool sendInitialFixImmediately = false,
  }) async {
    final clean = cleanLocationId(bookingId);
    if (clean.isEmpty) return;

    stopTracking(clean);

    if (sendInitialFixImmediately) {
      final pos =
          initialPosition ?? await fetchCurrentPosition(driverName: driverName);
      if (pos != null) await _pushFix(clean, pos);
    }

    _timers[clean] = Timer.periodic(_updateInterval, (_) async {
      final pos = await fetchCurrentPosition(driverName: driverName);
      if (pos == null || !_timers.containsKey(clean)) return;
      await _pushFix(clean, pos);
    });

    activeBookingIds.value = Set<String>.from(_timers.keys);
  }

  Future<void> _pushFix(String bookingId, Position pos) async {
    final sock = RideSocketService.socket;
    final heading = pos.heading.isFinite ? pos.heading : null;
    final accuracy = pos.accuracy.isFinite ? pos.accuracy : null;
    if (sock != null && sock.connected) {
      RideSocketService.emitPassengerLocation(
        bookingId: bookingId,
        lat: pos.latitude,
        lng: pos.longitude,
        heading: heading,
        accuracyMeters: accuracy,
      );
      return;
    }

    final res = await RideService.sendPassengerLiveLocation(
      bookingId,
      lat: pos.latitude,
      lng: pos.longitude,
      heading: heading,
      accuracyMeters: accuracy,
    );
    final code = (res['code'] ?? res['error'] ?? '').toString().toUpperCase();
    if (res['statusCode'] == 403 && code.contains('TRACKING_TERMINATED')) {
      stopTracking(bookingId);
    }
  }

  void stopTracking(String bookingId) {
    final clean = cleanLocationId(bookingId);
    final timer = _timers.remove(clean);
    if (timer != null) {
      timer.cancel();
      activeBookingIds.value = Set<String>.from(_timers.keys);
    }
  }

  void stopAll() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    activeBookingIds.value = <String>{};
  }
}
