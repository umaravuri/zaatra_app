import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/intermediate_pickup_model.dart';
import '../../../../models/place_location_model.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/route_map_webview.dart';
import 'driver_customer_preferences_screen_93.dart';

class DriverRoutePreviewScreen extends StatefulWidget {
  final String? draftId;
  final Map<String, dynamic>? draftData;
  final LocationPoint? pickup;
  final LocationPoint? destination;
  final RouteResult? route;
  final String? date;
  final DateTime? selectedDateTime;
  final List<DateTime>? selectedDates;
  final String? time;
  final String? seats;
  final String? fare;
  final String? luggage;
  final String? preference;
  final double? basePricePerKm;
  final double? pricePerSeat;
  final bool? offerDoorstepPickupDrop;
  final double? detourRadiusKm;
  final double? detourRatePerKm;
  final List<IntermediatePickupModel>? intermediatePickups;

  const DriverRoutePreviewScreen({
    super.key,
    this.draftId,
    this.draftData,
    this.pickup,
    this.destination,
    this.route,
    this.date,
    this.selectedDateTime,
    this.selectedDates,
    this.time,
    this.seats,
    this.fare,
    this.luggage,
    this.preference,
    this.basePricePerKm,
    this.pricePerSeat,
    this.offerDoorstepPickupDrop,
    this.detourRadiusKm,
    this.detourRatePerKm,
    this.intermediatePickups,
  });

  @override
  State<DriverRoutePreviewScreen> createState() => _DriverRoutePreviewScreenState();
}

class _DriverRoutePreviewScreenState extends State<DriverRoutePreviewScreen> {
  late LocationPoint _pickup;
  late LocationPoint _destination;
  RouteResult? _routeResult;
  bool _isLoadingRoute = false;
  Map<String, dynamic>? _draftData;
  List<IntermediatePickupModel> _intermediatePickups = [];

  @override
  void initState() {
    super.initState();
    _pickup = widget.pickup ??
        const LocationPoint(
          name: 'Pickup Location',
          formattedAddress: '',
          latitude: 0.0,
          longitude: 0.0,
        );

    _destination = widget.destination ??
        const LocationPoint(
          name: 'Destination Location',
          formattedAddress: '',
          latitude: 0.0,
          longitude: 0.0,
        );

    _routeResult = widget.route;
    _intermediatePickups = List<IntermediatePickupModel>.from(widget.intermediatePickups ?? const []);
    _draftData = widget.draftData;

    if (_draftData != null) {
      _applyDraftData(_draftData!);
    }

    if (widget.draftId != null && widget.draftId!.isNotEmpty) {
      _fetchLiveDraftState();
    }
  }

  void _applyDraftData(Map<String, dynamic> data) {
    _draftData = data;
    if (data['pickup'] is Map) {
      final p = data['pickup'] as Map;
      _pickup = LocationPoint(
        name: (p['name'] ?? _pickup.name).toString(),
        formattedAddress: (p['address'] ?? _pickup.formattedAddress).toString(),
        latitude: (p['lat'] as num?)?.toDouble() ?? _pickup.latitude,
        longitude: (p['lng'] as num?)?.toDouble() ?? _pickup.longitude,
        placeId: (p['placeId'] ?? _pickup.placeId)?.toString(),
      );
    }
    if (data['destination'] is Map) {
      final d = data['destination'] as Map;
      _destination = LocationPoint(
        name: (d['name'] ?? _destination.name).toString(),
        formattedAddress: (d['address'] ?? _destination.formattedAddress).toString(),
        latitude: (d['lat'] as num?)?.toDouble() ?? _destination.latitude,
        longitude: (d['lng'] as num?)?.toDouble() ?? _destination.longitude,
        placeId: (d['placeId'] ?? _destination.placeId)?.toString(),
      );
    }
    if (data['selectedRoute'] is Map) {
      final sr = data['selectedRoute'] as Map;
      final distKm = (sr['distanceKm'] as num?)?.toDouble() ?? 0.0;
      final candidate = CandidateRoute(
        routeIndex: (sr['routeIndex'] as num?)?.toInt() ?? 0,
        summary: (sr['summary'] ?? sr['routeName'] ?? 'Selected Route').toString(),
        name: (sr['routeName'] ?? sr['summary'] ?? 'Selected Route').toString(),
        distanceText: (sr['distanceText'] ?? '${distKm.toStringAsFixed(1)} km').toString(),
        distanceMeters: (distKm * 1000).round(),
        durationText: (sr['durationText'] ?? '0 mins').toString(),
        durationSeconds: (sr['durationSeconds'] as num?)?.toInt() ?? 0,
        overviewPolyline: (sr['overviewPolyline'] ?? '').toString(),
        isRecommended: true,
      );
      _routeResult = RouteResult(
        distanceText: candidate.distanceText,
        distanceMeters: candidate.distanceMeters,
        durationText: candidate.durationText,
        durationSeconds: candidate.durationSeconds,
        overviewPolyline: candidate.overviewPolyline,
        startAddress: _pickup.formattedAddress,
        endAddress: _destination.formattedAddress,
        candidateRoutes: [candidate],
      );
    }
    if (data['intermediatePickups'] is List) {
      final list = data['intermediatePickups'] as List;
      _intermediatePickups = list.whereType<Map>().map((raw) {
        final m = Map<String, dynamic>.from(raw);
        final priceVal = (m['finalPrice'] ?? m['calculatedPrice'] ?? m['price'] ?? 0).toString();
        return IntermediatePickupModel(
          location: (m['name'] ?? m['location'] ?? '').toString(),
          pinCode: (m['pincode'] ?? '').toString(),
          landmark: (m['landmark'] ?? '').toString(),
          time: (m['pickupTime'] ?? '').toString(),
          price: priceVal,
          locationPoint: LocationPoint(
            name: (m['name'] ?? m['location'] ?? '').toString(),
            formattedAddress: (m['location'] ?? m['address'] ?? '').toString(),
            latitude: (m['lat'] as num?)?.toDouble() ?? 0.0,
            longitude: (m['lng'] as num?)?.toDouble() ?? 0.0,
            placeId: m['placeId']?.toString(),
          ),
        );
      }).toList();
    }
  }

  Future<void> _fetchLiveDraftState() async {
    final draftId = widget.draftId;
    if (draftId == null || draftId.isEmpty) return;

    setState(() => _isLoadingRoute = true);
    final res = await RideService.getRouteDraft(draftId);
    if (!mounted) return;
    setState(() {
      _isLoadingRoute = false;
      if (res['success'] == true && res['data'] is Map) {
        _applyDraftData(Map<String, dynamic>.from(res['data'] as Map));
      }
    });
  }

  Future<void> _goToNext() async {
    // Parse seats count
    int seatCount = 3;
    if (widget.seats != null) {
      final digits = RegExp(r'\d+').stringMatch(widget.seats!);
      if (digits != null) seatCount = int.tryParse(digits) ?? 3;
    }

    // Parse fare value
    double parsedFare = 0;
    if (widget.fare != null) {
      final digits = RegExp(r'\d+').stringMatch(widget.fare!);
      if (digits != null) parsedFare = double.tryParse(digits) ?? 0;
    }

    // Build intermediate pickups array
    final List<Map<String, dynamic>> dynamicIntermediatePickups = _intermediatePickups.map((p) {
      return {
        'location': p.location,
        'pincode': p.pinCode,
        'landmark': p.landmark ?? '',
        'time': p.time.isNotEmpty ? p.time : (widget.time ?? ''),
        'price': double.tryParse(p.price) ?? 0.0,
      };
    }).toList();

    // Build route timeline plan
    final List<Map<String, dynamic>> routePlan = [];
    routePlan.add({
      'location': _pickup.formattedAddress.isNotEmpty ? _pickup.formattedAddress : _pickup.name,
      'pincode': '',
      'time': widget.time ?? '',
      'type': 'start',
    });

    for (final p in _intermediatePickups) {
      routePlan.add({
        'location': p.location,
        'pincode': p.pinCode,
        'time': p.time.isNotEmpty ? p.time : (widget.time ?? ''),
        'type': 'pickup',
        'landmark': p.landmark ?? '',
      });
    }

    routePlan.add({
      'location': _destination.formattedAddress.isNotEmpty ? _destination.formattedAddress : _destination.name,
      'pincode': '',
      'time': _draftData?['arrivalTime']?.toString() ?? '',
      'type': 'destination',
    });

    final displayDistance = _routeResult?.distanceText ?? '--';
    final displayDuration = _routeResult?.durationText ?? '--';

    final apiDates = (widget.selectedDates != null && widget.selectedDates!.isNotEmpty)
        ? widget.selectedDates!
            .map((d) => '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}')
            .toList()
        : (widget.selectedDateTime != null
            ? <String>[
                '${widget.selectedDateTime!.day.toString().padLeft(2, '0')}-${widget.selectedDateTime!.month.toString().padLeft(2, '0')}-${widget.selectedDateTime!.year}'
              ]
            : <String>[]);

    final ridePayload = <String, dynamic>{
      if (widget.draftId != null && widget.draftId!.isNotEmpty) 'draftId': widget.draftId,
      if (apiDates.isNotEmpty) 'dates': apiDates,
      'from': _pickup.formattedAddress.isNotEmpty ? _pickup.formattedAddress : _pickup.name,
      'pickupLocation': _pickup.name,
      'pickupPincode': '',
      'pickupLandmark': 'Near Pickup Point',
      'to': _destination.formattedAddress.isNotEmpty ? _destination.formattedAddress : _destination.name,
      'destinationLocation': _destination.name,
      'destinationPincode': '',
      'destinationLandmark': 'Near Destination Point',
      'duration': displayDuration,
      'distance': displayDistance,
      'seats': seatCount,
      'booked': 0,
      'price': widget.pricePerSeat ?? parsedFare,
      'pricePerSeat': widget.pricePerSeat ?? parsedFare,
      'basePricePerKm': widget.basePricePerKm ?? 2.0,
      'offerDoorstepPickupDrop': widget.offerDoorstepPickupDrop ?? false,
      'detourRadiusKm': widget.detourRadiusKm ?? 0.0,
      'detourRatePerKm': widget.detourRatePerKm ?? 0.0,
      'maxLuggagePerPassenger': 2,
      'departs': widget.selectedDateTime?.toIso8601String() ?? widget.date ?? DateTime.now().add(const Duration(days: 1)).toIso8601String(),
      'date': widget.selectedDateTime?.toIso8601String() ?? widget.date ?? DateTime.now().add(const Duration(days: 1)).toIso8601String(),
      'departureDate': widget.date ?? (widget.selectedDateTime != null ? '${widget.selectedDateTime!.month}-${widget.selectedDateTime!.year}' : ''),
      'departureTime': widget.time ?? '',
      'arrivalTime': _draftData?['arrivalTime']?.toString() ?? '',
      'intermediatePickups': dynamicIntermediatePickups,
      'routePlan': routePlan,
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DriverCustomerPreferencesScreen(
          draftId: widget.draftId,
          rideDetails: ridePayload,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayDistance = _isLoadingRoute ? 'Calculating...' : (_routeResult?.distanceText ?? '--');
    final displayDuration = _isLoadingRoute ? 'Calculating...' : (_routeResult?.durationText ?? '--');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Route Preview',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Bottom Background Graphic
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/image 31.png',
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.bottomCenter,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  // Pickup Badge matching Image 3
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, color: Color(0xFF4CAF50), size: 14),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _pickup.formattedAddress.isNotEmpty ? _pickup.formattedAddress : _pickup.name,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Intermediate Pickups Badges (if any)
                  if (_intermediatePickups.isNotEmpty) ...[
                    ..._intermediatePickups.map((stop) => Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.primary.withAlpha(77)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.radio_button_checked_rounded, color: AppColors.primary, size: 16),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Stop: ${stop.location}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textPrimary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (stop.time.isNotEmpty || (stop.landmark != null && stop.landmark!.isNotEmpty))
                                      Text(
                                        [if (stop.time.isNotEmpty) stop.time, if (stop.landmark != null && stop.landmark!.isNotEmpty) 'Near ' + stop.landmark!].join(' • '),
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3EDF7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '₹ ${stop.price}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],

                  // Destination Badge matching Image 3
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, color: Color(0xFFE53935), size: 14),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _destination.formattedAddress.isNotEmpty ? _destination.formattedAddress : _destination.name,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Map route container with Live Interactive Google Map WebView
                  SizedBox(
                    height: 380,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        // Live Interactive Google Map WebView
                        Positioned.fill(
                          child: RouteMapWebView(
                            draftId: widget.draftId,
                            pickup: _pickup.name,
                            destination: _destination.name,
                            pickupPoint: _pickup,
                            destPoint: _destination,
                            candidateRoutes: _routeResult?.candidateRoutes ?? const [],
                            height: 380,
                            borderRadius: 20,
                            interactive: true,
                          ),
                        ),

                        if (_isLoadingRoute)
                          const Positioned.fill(
                            child: Center(
                              child: CircularProgressIndicator(color: AppColors.primary),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Distance & Duration Metrics Row matching Image 3
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard('Distance', displayDistance),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard('Duration', displayDuration),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Next CTA Button
                  CustomButton(
                    text: 'Next',
                    onPressed: _goToNext,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}