import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ride_booking_model.dart';
import '../views/screens/customer/customer-ride/driver_booking_detail_screen_104.dart';
import 'auth_service.dart';
import 'customer_payment_request_service.dart';

/// Handles incoming `https://zaatra.app/track/<rideId>` App Links.
///
/// - When the user is logged in and the splash screen has completed, opens
///   [DriverBookingDetailScreen] directly for that `rideId`.
/// - When the user is logged out (or during cold start before splash finishes),
///   persists the `rideId` as pending and opens it once the user reaches an
///   authenticated screen.
class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  static const String _prefsKey = 'pending_deep_link_ride_id';
  static const String _placeholderRideId = 'RIDE-20124568';
  static const Set<String> _supportedHosts = {'zaatra.app', 'www.zaatra.app'};

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _subscription;
  bool _initialized = false;
  bool _splashComplete = false;
  bool _isConsuming = false;
  String? _pendingRideId;

  /// Extracts a valid ride ID from a `https://zaatra.app/track/<rideId>` URI,
  /// or returns `null` if the URI is not a valid ride share link.
  static String? parseRideId(Uri? uri) {
    if (uri == null) return null;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return null;

    final host = uri.host.toLowerCase();
    if (!_supportedHosts.contains(host)) return null;

    final segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (segments.length < 2 || segments[0].toLowerCase() != 'track') return null;

    String rawId;
    try {
      rawId = Uri.decodeComponent(segments[1]).trim();
    } catch (_) {
      rawId = segments[1].trim();
    }
    if (rawId.isEmpty || rawId == '--' || rawId == _placeholderRideId) return null;
    return rawId;
  }

  /// Starts listening for initial and streaming App Links. Safe to call once
  /// from `main()` before `runApp`.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final initialUri = await _appLinks.getInitialLink();
      final initialRideId = parseRideId(initialUri);
      if (initialRideId != null) {
        await _savePendingRideId(initialRideId);
        debugPrint('[DeepLinkService] Stored initial ride link: $initialRideId');
      }
    } catch (e) {
      debugPrint('[DeepLinkService] Failed to read initial link: $e');
    }

    _subscription = _appLinks.uriLinkStream.listen(
      (uri) {
        unawaited(handleIncomingUri(uri));
      },
      onError: (Object err) {
        debugPrint('[DeepLinkService] Link stream error: $err');
      },
    );
  }

  /// Handles a URI received while the app is running (warm start).
  Future<void> handleIncomingUri(Uri uri) async {
    final rideId = parseRideId(uri);
    if (rideId == null) return;

    debugPrint('[DeepLinkService] Incoming ride link: $rideId');
    await _savePendingRideId(rideId);

    if (!_splashComplete) {
      return;
    }

    final isLoggedIn = await AuthService.isSessionValid();
    if (isLoggedIn) {
      await consumePendingRideLink();
    } else {
      final ctx = CustomerPaymentRequestService.navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to view and book this ride.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Marks that the initial splash transition has completed so warm links can
  /// navigate immediately instead of waiting for splash.
  void markSplashComplete() {
    _splashComplete = true;
  }

  /// If a ride deep link is pending and the user has a valid session, clears
  /// the pending link and pushes [DriverBookingDetailScreen] for that ride.
  Future<void> consumePendingRideLink() async {
    if (_isConsuming) return;
    _isConsuming = true;

    try {
      final rideId = await _readPendingRideId();
      if (rideId == null || rideId.isEmpty) return;

      final isLoggedIn = await AuthService.isSessionValid();
      if (!isLoggedIn) return;

      final navigator = CustomerPaymentRequestService.navigatorKey.currentState;
      if (navigator == null || !navigator.mounted) return;

      await _clearPendingRideId();

      navigator.push(
        MaterialPageRoute(
          builder: (_) => DriverBookingDetailScreen(
            session: RideBookingSession(rideId: rideId),
          ),
        ),
      );
    } catch (e) {
      debugPrint('[DeepLinkService] Error consuming pending ride link: $e');
    } finally {
      _isConsuming = false;
    }
  }

  Future<void> _savePendingRideId(String rideId) async {
    _pendingRideId = rideId;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, rideId);
    } catch (_) {}
  }

  Future<String?> _readPendingRideId() async {
    if (_pendingRideId != null && _pendingRideId!.isNotEmpty) {
      return _pendingRideId;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_prefsKey);
      if (stored != null && stored.trim().isNotEmpty) {
        _pendingRideId = stored.trim();
        return _pendingRideId;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _clearPendingRideId() async {
    _pendingRideId = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }

  /// Cancels the link stream subscription (useful for tests/cleanup).
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    _initialized = false;
  }
}
