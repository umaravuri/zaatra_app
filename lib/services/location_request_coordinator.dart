import 'package:flutter/material.dart';
import '../views/widgets/location_consent_popup.dart';
import 'auth_service.dart';
import 'customer_payment_request_service.dart';
import 'passenger_location_tracker.dart';
import 'ride_service.dart';
import 'ride_socket_service.dart';

/// Global authenticated app-shell coordinator for customer live-location consent
/// popups, deduplication, stale expiry checks, cancellation, and OTP termination.
class LocationRequestCoordinator {
  LocationRequestCoordinator._();
  static final LocationRequestCoordinator instance =
      LocationRequestCoordinator._();

  final Set<String> _shownAttemptKeys = <String>{};
  bool _initialized = false;
  bool _isPopupOpen = false;
  String? _activeBookingId;
  String? _activeRequestId;
  BuildContext? _activeDialogContext;

  /// Pure helper for deduplicating incoming attempts.
  static String attemptKey(Map<String, dynamic> payload) {
    final reqId = (payload['requestId'] ?? '').toString().trim();
    final attempt = (payload['attemptNumber'] ?? payload['requestCount'] ?? 1).toString();
    final version = (payload['scheduleVersion'] ?? 1).toString();
    final bookingId = cleanLocationId(payload['bookingId']);
    return '${reqId.isNotEmpty ? reqId : bookingId}:$attempt:$version';
  }

  /// Pure helper checking if `popupExpiresAt` is already in the past.
  static bool isExpired(Map<String, dynamic> payload, {DateTime? now}) {
    final raw = (payload['popupExpiresAt'] ?? '').toString().trim();
    if (raw.isEmpty) return false;
    final expiresAt = DateTime.tryParse(raw);
    if (expiresAt == null) return false;
    final reference = now ?? DateTime.now().toUtc();
    return expiresAt.toUtc().isBefore(reference);
  }

  /// Attaches global Socket.IO listeners once for the lifetime of the app.
  Future<void> initializeGlobalListeners() async {
    if (_initialized) return;
    _initialized = true;

    await RideSocketService.addMapListener(
      'passenger:location_requested',
      handleIncomingRequest,
    );
    await RideSocketService.addMapListener(
      'passenger:location_request_cancelled',
      handleRequestCancelled,
    );
    await RideSocketService.addMapListener(
      'passenger:location_terminated',
      handleTrackingTerminated,
    );
    await RideSocketService.addMapListener(
      'booking:boarded',
      handleTrackingTerminated,
    );
    RideSocketService.addOnConnectListener(_onSocketReconnected);
  }

  void _onSocketReconnected() {
    checkActiveLocationRequest();
  }

  /// Recovers any pending, unexpired location request on app launch, resume,
  /// or socket reconnect (`GET /api/bookings/me/active-location-request`).
  Future<void> checkActiveLocationRequest() async {
    try {
      final user = await AuthService.getCurrentUser();
      if (user == null) return;
      final role = (user['role'] ?? '').toString().toLowerCase();
      if (role == 'driver' || role == 'host') return;

      final res = await RideService.getActiveLocationRequest();
      if (res['success'] == true && res['activeRequest'] is Map) {
        await handleIncomingRequest(
          Map<String, dynamic>.from(res['activeRequest'] as Map),
        );
      }
    } catch (_) {}
  }

  /// Handles `passenger:location_requested` from Socket.IO, REST recovery,
  /// FCM, or a manual tap on a `live_location_request` notification.
  /// When [forceShow] is true (explicit user tap), bypasses stale expiry and
  /// attempt deduplication so the customer can always respond immediately.
  Future<void> handleIncomingRequest(
    Map<String, dynamic> payload, {
    BuildContext? contextOverride,
    bool skipRoleCheck = false,
    bool forceShow = false,
  }) async {
    if (!forceShow && isExpired(payload)) return;

    final bookingId = cleanLocationId(payload['bookingId']);
    if (bookingId.isEmpty) return;

    final key = attemptKey(payload);
    if (_isPopupOpen || (!forceShow && _shownAttemptKeys.contains(key))) return;

    if (!skipRoleCheck) {
      final user = await AuthService.getCurrentUser();
      final role = (user?['role'] ?? '').toString().toLowerCase();
      if (role == 'driver' || role == 'host') return;
    }

    final ctx = contextOverride ?? CustomerPaymentRequestService.navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    _shownAttemptKeys.add(key);
    _isPopupOpen = true;
    _activeBookingId = bookingId;
    _activeRequestId = (payload['requestId'] ?? '').toString().trim();

    final driverName = (payload['driverName'] ?? 'your driver').toString();
    final pickup = (payload['pickupLocation'] ?? '').toString();
    final pickupTime = (payload['scheduledPickupTimeDisplay'] ?? '').toString();
    final title = (payload['title'] ?? 'Live Location Request').toString();
    final message = (payload['message'] ??
            'Your driver is requesting your live location to find your pickup point. Would you like to share your live location?')
        .toString();
    final rawDuration = payload['displayDurationSeconds'];
    final durationSecs = rawDuration is num
        ? rawDuration.toInt().clamp(1, 120)
        : (int.tryParse(rawDuration?.toString() ?? '') ?? 20);

    final result = await showDialog<LocationConsentResult>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) {
        _activeDialogContext = dialogCtx;
        return LocationConsentPopup(
          driverName: driverName,
          pickupLocation: pickup,
          scheduledPickupTimeDisplay: pickupTime,
          title: title,
          message: message,
          displayDurationSeconds: durationSecs,
        );
      },
    );

    _activeDialogContext = null;
    _isPopupOpen = false;
    _activeBookingId = null;
    _activeRequestId = null;

    if (result == null ||
        result.action == LocationConsentAction.timedOut ||
        result.action == LocationConsentAction.cancelled) {
      return;
    }

    if (result.action == LocationConsentAction.decline) {
      await RideService.respondToLocationRequest(
        bookingId,
        accept: false,
        requestId: (payload['requestId'] ?? '').toString(),
      );
      return;
    }

    if (result.action == LocationConsentAction.accept) {
      final pos = result.position;
      final res = await RideService.respondToLocationRequest(
        bookingId,
        accept: true,
        lat: pos?.latitude,
        lng: pos?.longitude,
        heading: (pos != null && pos.heading.isFinite) ? pos.heading : null,
        accuracyMeters:
            (pos != null && pos.accuracy.isFinite) ? pos.accuracy : null,
        requestId: (payload['requestId'] ?? '').toString(),
      );

      final messengerCtx =
          CustomerPaymentRequestService.navigatorKey.currentContext;
      if (res['success'] == true) {
        await PassengerLocationTracker.instance.startTracking(
          bookingId: bookingId,
          driverName: driverName,
          initialPosition: pos,
          sendInitialFixImmediately: pos == null,
        );
        if (messengerCtx != null && messengerCtx.mounted) {
          ScaffoldMessenger.of(messengerCtx).showSnackBar(
            const SnackBar(
              content: Text('Live location sharing enabled until boarding.'),
              backgroundColor: Color(0xFF2E7D32),
            ),
          );
        }
      } else if (messengerCtx != null && messengerCtx.mounted) {
        ScaffoldMessenger.of(messengerCtx).showSnackBar(
          SnackBar(
            content: Text(
              res['message']?.toString() ?? 'Could not enable live location sharing.',
            ),
            backgroundColor: Colors.orange.shade800,
          ),
        );
      }
    }
  }

  void _closeActivePopupIfMatching(String bookingId, {String? requestId}) {
    if (!_isPopupOpen || _activeDialogContext == null) return;
    final matchBooking =
        bookingId.isEmpty || _activeBookingId == bookingId;
    final matchRequest = requestId == null ||
        requestId.isEmpty ||
        _activeRequestId == requestId;
    if (matchBooking && matchRequest) {
      final dCtx = _activeDialogContext!;
      _activeDialogContext = null;
      if (dCtx.mounted) {
        Navigator.of(dCtx).pop(
          const LocationConsentResult(action: LocationConsentAction.cancelled),
        );
      }
    }
  }

  void handleRequestCancelled(Map<String, dynamic> payload) {
    _closeActivePopupIfMatching(
      cleanLocationId(payload['bookingId']),
      requestId: (payload['requestId'] ?? '').toString().trim(),
    );
  }

  void handleTrackingTerminated(Map<String, dynamic> payload) {
    final bookingId = cleanLocationId(payload['bookingId']);
    _closeActivePopupIfMatching(
      bookingId,
      requestId: (payload['requestId'] ?? '').toString().trim(),
    );
    if (bookingId.isNotEmpty) {
      PassengerLocationTracker.instance.stopTracking(bookingId);
    }
  }

  /// Clears dedup cache (useful on logout or in tests).
  void resetForTest() {
    _shownAttemptKeys.clear();
    _isPopupOpen = false;
    _activeBookingId = null;
    _activeRequestId = null;
    _activeDialogContext = null;
  }
}
