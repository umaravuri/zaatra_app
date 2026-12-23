import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/route_map_webview.dart';

/// Live On Trip screen reached from Ride Start Details ("Start Navigation").
/// Shows the active route, stops timeline, passengers, and a "Start Navigation"
/// button that launches turn-by-turn directions in Google Maps.
class DriverOnTripScreen extends StatefulWidget {
  final String? rideId;
  final Map<String, dynamic>? rideData;
  final String? origin;
  final String? destination;
  final String? departureTime;
  final String? totalDistance;
  final List<Map<String, dynamic>>? stops;
  final List<Map<String, dynamic>>? passengers;

  const DriverOnTripScreen({
    super.key,
    this.rideId,
    this.rideData,
    this.origin,
    this.destination,
    this.departureTime,
    this.totalDistance,
    this.stops,
    this.passengers,
  });

  @override
  State<DriverOnTripScreen> createState() => _DriverOnTripScreenState();
}

class _DriverOnTripScreenState extends State<DriverOnTripScreen> {
  bool _isLaunchingNav = false;

  String get _rideId =>
      (widget.rideId ?? widget.rideData?['rideId'] ?? widget.rideData?['id'] ?? '')
          .toString();

  String get _origin =>
      (widget.origin ??
              widget.rideData?['from'] ??
              widget.rideData?['pickupLocation'] ??
              '')
          .toString();

  String get _destination =>
      (widget.destination ??
              widget.rideData?['to'] ??
              widget.rideData?['destinationLocation'] ??
              '')
          .toString();

  String get _shortOrigin => _origin.split(',').first.trim();
  String get _shortDest => _destination.split(',').first.trim();

  List<Map<String, dynamic>> get _stops {
    if (widget.stops != null && widget.stops!.isNotEmpty) {
      return widget.stops!;
    }
    final raw = widget.rideData?['routeTimeline'] ??
        widget.rideData?['routePlan'] ??
        widget.rideData?['intermediatePickups'];
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  List<Map<String, dynamic>> get _passengers {
    if (widget.passengers != null && widget.passengers!.isNotEmpty) {
      return widget.passengers!;
    }
    final raw = widget.rideData?['passengers'] ?? widget.rideData?['bookings'];
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  Future<void> _openGoogleMaps() async {
    if (_isLaunchingNav) return;
    setState(() => _isLaunchingNav = true);
    try {
      Map<String, dynamic> navData = {};
      if (_rideId.isNotEmpty) {
        try {
          final apiRes = await RideService.startNavigation(
            rideId: _rideId,
            origin: _origin,
            destination: _destination,
          );
          if (apiRes['navigation'] is Map) {
            navData = Map<String, dynamic>.from(apiRes['navigation'] as Map);
          }
        } catch (_) {}
      }

      final navIntentUrl = (navData['googleMapsNavigationUrl'] ??
              'google.navigation:q=${Uri.encodeComponent(_destination)}&mode=d')
          .toString();
      final webUrl = (navData['googleMapsWebUrl'] ??
              'https://www.google.com/maps/dir/?api=1&origin=${Uri.encodeComponent(_origin)}&destination=${Uri.encodeComponent(_destination)}&travelmode=driving')
          .toString();

      bool launched = false;
      try {
        launched = await launchUrl(Uri.parse(navIntentUrl),
            mode: LaunchMode.externalApplication);
      } catch (_) {}

      if (!launched) {
        try {
          launched = await launchUrl(Uri.parse(webUrl),
              mode: LaunchMode.externalApplication);
        } catch (_) {}
      }
      if (!launched) {
        await launchUrl(Uri.parse(webUrl), mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open Google Maps for $_shortDest.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLaunchingNav = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final distance =
        (widget.totalDistance ?? widget.rideData?['distance'] ?? '').toString();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'On Trip',
          style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Route Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F5FE),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE4DDF4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'IN PROGRESS',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ),
                            if (distance.isNotEmpty) ...[
                              const Spacer(),
                              Text(
                                distance,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _shortOrigin.isNotEmpty ? _shortOrigin : 'Origin',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(Icons.arrow_forward_rounded,
                                  size: 16, color: AppColors.primary),
                            ),
                            Flexible(
                              child: Text(
                                _shortDest.isNotEmpty ? _shortDest : 'Destination',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Map preview (tapping also opens Google Maps)
                  RouteMapWebView(
                    pickup: _origin,
                    destination: _destination,
                    rideId: _rideId.isNotEmpty ? _rideId : null,
                    height: 220,
                    borderRadius: 18,
                    showNavigationOverlay: true,
                    onTap: _openGoogleMaps,
                  ),

                  if (_stops.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Route Stops',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(_stops.length, (i) {
                      final s = _stops[i];
                      final isLast = i == _stops.length - 1;
                      final time = (s['time'] ?? s['pickupTime'] ?? '').toString();
                      final loc = (s['location'] ?? s['name'] ?? s['address'] ?? '')
                          .toString()
                          .split(',')
                          .first
                          .trim();
                      return Padding(
                        padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                        child: Row(
                          children: [
                            Icon(
                              isLast
                                  ? Icons.location_on_rounded
                                  : Icons.circle,
                              size: isLast ? 16 : 9,
                              color: isLast
                                  ? const Color(0xFF16A34A)
                                  : AppColors.primary,
                            ),
                            const SizedBox(width: 10),
                            if (time.isNotEmpty) ...[
                              Text(
                                time,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Text(
                                loc,
                                style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  if (_passengers.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Passengers (${_passengers.length})',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 10),
                    ..._passengers.map((p) {
                      final name =
                          (p['name'] ?? p['passengerName'] ?? 'Passenger')
                              .toString();
                      final pickup = (p['pickupLocation'] ?? p['from'] ?? '')
                          .toString()
                          .split(',')
                          .first
                          .trim();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F6FD),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: const Color(0xFFE9E2FE),
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'P',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary),
                                  ),
                                  if (pickup.isNotEmpty)
                                    Text(
                                      pickup,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),

          // Bottom Start Navigation button → launches Google Maps
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: CustomButton(
                text: _isLaunchingNav
                    ? 'Opening Google Maps...'
                    : 'Start Navigation',
                isLoading: _isLaunchingNav,
                backgroundColor: AppColors.primary,
                textColor: Colors.white,
                onPressed: _isLaunchingNav ? null : _openGoogleMaps,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
