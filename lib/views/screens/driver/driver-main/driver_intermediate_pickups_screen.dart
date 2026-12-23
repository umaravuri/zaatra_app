import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/intermediate_pickup_model.dart';
import '../../../../models/place_location_model.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/adding_pickup_overlay.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/location_autocomplete_picker_modal.dart';
import '../../../widgets/route_map_webview.dart';
import 'driver_route_preview_screen_32.dart';

/// Redesigned Intermediate Pickup & Drop Screen.
/// Features:
/// 1. Pickup & Destination summary card (green & red pin indicator).
/// 2. Interactive Route Map Preview (`RouteMapWebView`).
/// 3. Corridor Validation: Validates whether added stops fall on the main highway corridor
///    and alerts the driver if a point requires an unrealistic detour (e.g., Bengaluru for a Miyapur ➔ Vijayawada ride).
/// 4. Price Display & Customization: Shows calculated proportional fare per seat (e.g. ₹ 400)
///    with tap-to-edit capability for each stop.
/// 5. "Route Plan" vertical timeline with departure, intermediate stop ETAs + fares, and destination.
/// 6. Sticky "Next" button forwarding to DriverRoutePreviewScreen.
class DriverIntermediatePickupsScreen extends StatefulWidget {
  final String? rideId;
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
  final double? basePricePerKm;
  final double? pricePerSeat;
  final bool? offerDoorstepPickupDrop;
  final double? detourRadiusKm;
  final double? detourRatePerKm;

  const DriverIntermediatePickupsScreen({
    super.key,
    this.rideId,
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
    this.basePricePerKm,
    this.pricePerSeat,
    this.offerDoorstepPickupDrop,
    this.detourRadiusKm,
    this.detourRatePerKm,
  });

  @override
  State<DriverIntermediatePickupsScreen> createState() =>
      _DriverIntermediatePickupsScreenState();
}

class _SelectablePickupPoint {
  final String? pickupId;
  final String name;
  String? landmark;
  String? pincode;
  LocationPoint? locationPoint;
  bool isSelected;
  double? price;
  double? minPrice;
  double? maxPrice;
  double? priceFromOrigin;
  double? priceToDestination;
  double? distanceFromOriginKm;
  double? distanceToDestinationKm;
  String? amountText;
  String? etaTime;
  bool isOffCorridor;
  int? stopNumber;

  _SelectablePickupPoint({
    this.pickupId,
    required this.name,
    this.landmark,
    this.pincode,
    this.locationPoint,
    this.isSelected = true,
    this.price,
    this.minPrice,
    this.maxPrice,
    this.priceFromOrigin,
    this.priceToDestination,
    this.distanceFromOriginKm,
    this.distanceToDestinationKm,
    this.amountText,
    this.etaTime,
    this.isOffCorridor = false,
    this.stopNumber,
  });
}

class _RoutePlanItem {
  final String time;
  final String location;
  final double? price;
  final bool isStart;
  final bool isEnd;
  final _SelectablePickupPoint? pointRef;

  const _RoutePlanItem({
    required this.time,
    required this.location,
    this.price,
    this.isStart = false,
    this.isEnd = false,
    this.pointRef,
  });
}

class _DriverIntermediatePickupsScreenState
    extends State<DriverIntermediatePickupsScreen> {
  // Starts empty: the driver adds their desired pickup points explicitly
  final List<_SelectablePickupPoint> _pickupPoints = [];
  Map<String, dynamic>? _draftData;
  bool _isUpdatingPickup = false;

  @override
  void initState() {
    super.initState();
    if (widget.draftData != null) {
      _syncPickupsFromDraftData(widget.draftData!);
    } else if (widget.draftId != null && widget.draftId!.isNotEmpty) {
      _refreshDraftState();
    }
  }

  Future<void> _refreshDraftState() async {
    final draftId = widget.draftId;
    if (draftId == null || draftId.isEmpty) return;
    final res = await RideService.getRouteDraft(draftId);
    if (!mounted) return;
    if (res['success'] == true && res['data'] is Map) {
      setState(() {
        _syncPickupsFromDraftData(Map<String, dynamic>.from(res['data'] as Map));
      });
    }
  }

  void _syncPickupsFromDraftData(Map<String, dynamic> data) {
    _draftData = data;
    final list = data['intermediatePickups'];
    if (list is! List) return;

    _pickupPoints.clear();
    for (final raw in list) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      final name = (m['name'] ?? m['location'] ?? 'Stop').toString();
      final locStr = (m['location'] ?? m['address'] ?? name).toString();
      final lat = (m['lat'] as num?)?.toDouble() ?? 0.0;
      final lng = (m['lng'] as num?)?.toDouble() ?? 0.0;
      final finalPrice = (m['finalPrice'] as num?)?.toDouble() ??
          (m['calculatedPrice'] as num?)?.toDouble() ??
          (m['price'] as num?)?.toDouble();

      _pickupPoints.add(
        _SelectablePickupPoint(
          pickupId: m['pickupId']?.toString(),
          name: name,
          locationPoint: LocationPoint(
            name: name,
            formattedAddress: locStr,
            latitude: lat,
            longitude: lng,
            placeId: m['placeId']?.toString(),
          ),
          isSelected: true,
          price: finalPrice,
          minPrice: (m['minPrice'] as num?)?.toDouble(),
          maxPrice: (m['maxPrice'] as num?)?.toDouble(),
          priceToDestination: finalPrice,
          distanceFromOriginKm: (m['distanceFromOriginKm'] as num?)?.toDouble(),
          distanceToDestinationKm: (m['distanceToDestinationKm'] as num?)?.toDouble(),
          amountText: m['amountText']?.toString(),
          etaTime: m['pickupTime']?.toString(),
          stopNumber: (m['order'] as num?)?.toInt(),
        ),
      );
    }
    _pickupPoints.sort((a, b) {
      final sa = a.stopNumber ?? 999999;
      final sb = b.stopNumber ?? 999999;
      return sa.compareTo(sb);
    });
  }

  Future<_RouteDraftStopSearchResult?> _showRouteDraftStopSearchModal(String draftId) {
    return showModalBottomSheet<_RouteDraftStopSearchResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _RouteDraftStopSearchSheet(draftId: draftId),
    );
  }

  Future<void> _submitDraftPickupPoint(LocationPoint picked) async {
    final draftId = widget.draftId;
    if (draftId == null || draftId.isEmpty) return;

    setState(() => _isUpdatingPickup = true);
    AddingPickupOverlay.show(context, message: 'Adding pickup point...');
    Map<String, dynamic> res = {'success': false};
    try {
      res = await RideService.addRouteDraftPickupPoints(
        draftId: draftId,
        location: picked.formattedAddress.isNotEmpty ? picked.formattedAddress : picked.name,
        placeId: picked.placeId ?? '',
        lat: picked.latitude != 0.0 ? picked.latitude : null,
        lng: picked.longitude != 0.0 ? picked.longitude : null,
      );
    } finally {
      if (mounted) {
        AddingPickupOverlay.hide(context);
        setState(() => _isUpdatingPickup = false);
      }
    }
    if (!mounted) return;

    if (res['success'] == true && res['data'] is Map) {
      setState(() {
        _syncPickupsFromDraftData(Map<String, dynamic>.from(res['data'] as Map));
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'Pickup point added along selected route.'),
          backgroundColor: const Color(0xFF2E7D32),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      final msg = res['message']?.toString() ??
          'The selected pickup point is not available on your chosen route.';
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pickup Validation',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: Text(msg, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _onAddPickupPoint() async {
    if (widget.draftId == null || widget.draftId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Route draft not ready. Please go back and select a route.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final res = await _showRouteDraftStopSearchModal(widget.draftId!);
    if (!mounted || res == null) return;
    LocationPoint? picked = res.point;
    if (res.useFallback) {
      picked = await LocationAutocompletePickerModal.show(
        context,
        title: 'Add Pickup Point',
        initialQuery: res.fallbackQuery,
      );
    }
    if (picked != null && mounted) {
      await _submitDraftPickupPoint(picked);
    }
  }

  Future<void> _stepStopPrice(_SelectablePickupPoint point, int delta) async {
    if (_isUpdatingPickup) return;
    final current = point.price ?? 0;
    final minBound = point.minPrice ?? 10;
    double next = current + delta;
    if (next < minBound) next = minBound;
    if (point.maxPrice != null && next > point.maxPrice!) next = point.maxPrice!;
    if (next == current) return;

    final previousPrice = point.price;
    final previousAmountText = point.amountText;
    setState(() {
      point.price = next;
      point.priceToDestination = next;
      point.amountText = '₹ ${next.toStringAsFixed(0)}';
    });

    if (widget.draftId != null &&
        widget.draftId!.isNotEmpty &&
        point.pickupId != null &&
        point.pickupId!.isNotEmpty) {
      setState(() => _isUpdatingPickup = true);
      try {
        final res = await RideService.updateRouteDraftPickupPrice(
          draftId: widget.draftId!,
          pickupId: point.pickupId!,
          finalPrice: next,
        );
        if (!mounted) return;
        if (res['success'] == true && res['data'] is Map) {
          setState(() {
            _syncPickupsFromDraftData(Map<String, dynamic>.from(res['data'] as Map));
          });
        } else {
          setState(() {
            point.price = previousPrice;
            point.priceToDestination = previousPrice;
            point.amountText = previousAmountText;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(res['message']?.toString() ?? 'Failed to update stop price.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isUpdatingPickup = false);
      }
    }
  }

  // ── Edit Stop Price Modal ───────────────────────────────────────────────────
  void _editStopPrice(_SelectablePickupPoint point) {
    final controller = TextEditingController(
      text: point.price != null && point.price! > 0 ? point.price!.toStringAsFixed(0) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Set Fare for ${point.name}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the price per passenger seat for this intermediate stop:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                prefixText: '₹ ',
                prefixStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
                labelText: 'Fare per seat',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          if (widget.draftId != null &&
              widget.draftId!.isNotEmpty &&
              point.pickupId != null &&
              point.pickupId!.isNotEmpty)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final res = await RideService.updateRouteDraftPickupPrice(
                  draftId: widget.draftId!,
                  pickupId: point.pickupId!,
                  resetToCalculated: true,
                );
                if (mounted && res['success'] == true && res['data'] is Map) {
                  setState(() {
                    _syncPickupsFromDraftData(Map<String, dynamic>.from(res['data'] as Map));
                  });
                }
              },
              child: const Text('Reset', style: TextStyle(color: AppColors.primary)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final newP = double.tryParse(controller.text.trim());
              Navigator.pop(ctx);
              if (newP == null || newP < 0) return;

              if (widget.draftId != null &&
                  widget.draftId!.isNotEmpty &&
                  point.pickupId != null &&
                  point.pickupId!.isNotEmpty) {
                final res = await RideService.updateRouteDraftPickupPrice(
                  draftId: widget.draftId!,
                  pickupId: point.pickupId!,
                  finalPrice: newP,
                );
                if (!mounted) return;
                if (res['success'] == true && res['data'] is Map) {
                  setState(() {
                    _syncPickupsFromDraftData(Map<String, dynamic>.from(res['data'] as Map));
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(res['message']?.toString() ?? 'Failed to update price'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              } else if (newP > 0) {
                setState(() {
                  point.price = newP;
                });
              }
            },
            child: const Text('Save Fare', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _formatTimeAligned(String raw) {
    final trimmed = raw.trim();
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM|am|pm)?$').firstMatch(trimmed);
    if (match == null) return trimmed;
    final h = match.group(1)!.padLeft(2, '0');
    final m = match.group(2)!;
    final p = match.group(3)?.toUpperCase();
    return p != null ? '$h:$m $p' : '$h:$m';
  }

  // ── Route Plan Calculation ──────────────────────────────────────────────────
  List<_RoutePlanItem> _buildRoutePlan() {
    final items = <_RoutePlanItem>[];

    // 1. Departure Start Point
    final startTimeStr = (widget.time != null && widget.time!.isNotEmpty)
        ? _formatTimeAligned(widget.time!)
        : '09:00 AM';
    final pickupName = widget.pickup?.name.isNotEmpty == true
        ? widget.pickup!.name
        : (widget.route?.startAddress.isNotEmpty == true
            ? widget.route!.startAddress
            : 'Madhapur');

    items.add(
      _RoutePlanItem(
        time: startTimeStr,
        location: pickupName,
        isStart: true,
      ),
    );

    // 2. Active Added Intermediate Stops
    final activeStops = _pickupPoints.where((p) => p.isSelected).toList();

    // Parse start time to calculate realistic progression
    int startHour = 9;
    int startMinute = 0;
    try {
      final clean = startTimeStr.replaceAll(RegExp(r'\s+'), ' ').trim();
      final parts = clean.split(' ');
      final timeParts = parts[0].split(':');
      startHour = int.parse(timeParts[0]);
      startMinute = timeParts.length > 1 ? int.parse(timeParts[1]) : 0;
      if (parts.length > 1 && parts[1].toUpperCase() == 'PM' && startHour < 12) {
        startHour += 12;
      }
    } catch (_) {}

    // Total estimated duration in minutes
    final durSec = widget.route?.durationSeconds ?? (4 * 3600 + 30 * 60);
    final totalMinutes = durSec ~/ 60;
    final int stepCount = activeStops.length + 1;
    final int intervalMinutes = (totalMinutes / stepCount).round().clamp(15, 180);

    int currentTotalMinutes = startHour * 60 + startMinute;

    for (int i = 0; i < activeStops.length; i++) {
      final stop = activeStops[i];
      String formattedTime;
      if (stop.etaTime != null && stop.etaTime!.isNotEmpty && stop.etaTime != '-- : --') {
        formattedTime = stop.etaTime!;
      } else {
        currentTotalMinutes += intervalMinutes;
        final stopH = (currentTotalMinutes ~/ 60) % 24;
        final stopM = currentTotalMinutes % 60;
        formattedTime =
            '${stopH.toString().padLeft(2, '0')} : ${stopM.toString().padLeft(2, '0')}';
        stop.etaTime = formattedTime;
      }

      items.add(
        _RoutePlanItem(
          time: formattedTime,
          location: stop.name,
          price: stop.price,
          pointRef: stop,
        ),
      );
    }

    // 3. Destination Final Point
    final draftArrival = _draftData?['arrivalTime']?.toString();
    final finalArrivalMinutes = (startHour * 60 + startMinute) + totalMinutes;
    final finalH = (finalArrivalMinutes ~/ 60) % 24;
    final finalM = finalArrivalMinutes % 60;
    final destTimeStr = (draftArrival != null && draftArrival.isNotEmpty)
        ? draftArrival
        : '${finalH.toString().padLeft(2, '0')} : ${finalM.toString().padLeft(2, '0')}';

    final destName = widget.destination?.name.isNotEmpty == true
        ? widget.destination!.name
        : (widget.route?.endAddress.isNotEmpty == true
            ? widget.route!.endAddress
            : 'Destination');

    final totalFare = widget.pricePerSeat ??
        double.tryParse(widget.fare?.replaceAll(RegExp(r'[^0-9.]'), '') ?? '') ??
        0.0;

    items.add(
      _RoutePlanItem(
        time: destTimeStr,
        location: destName,
        price: totalFare,
        isEnd: true,
      ),
    );

    return items;
  }

  // ── Next Button Handler ─────────────────────────────────────────────────────
  void _handleNext() {
    final activeStops = _pickupPoints.where((p) => p.isSelected).toList();

    final intermediateList = activeStops.map((p) {
      final priceVal = p.price != null && p.price! > 0
          ? p.price!.toStringAsFixed(0)
          : '';

      return IntermediatePickupModel(
        location: p.name,
        pinCode: p.pincode ?? '',
        landmark: p.landmark ?? '',
        time: (p.etaTime != null && p.etaTime!.isNotEmpty) ? p.etaTime! : (widget.time ?? ''),
        price: priceVal,
        locationPoint: p.locationPoint,
      );
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DriverRoutePreviewScreen(
          draftId: widget.draftId,
          draftData: _draftData,
          pickup: widget.pickup,
          destination: widget.destination,
          route: widget.route,
          date: widget.date,
          selectedDateTime: widget.selectedDateTime,
          selectedDates: widget.selectedDates,
          time: widget.time,
          seats: widget.seats,
          fare: widget.fare,
          luggage: widget.luggage,
          preference: 'Standard Ride',
          basePricePerKm: widget.basePricePerKm,
          pricePerSeat: widget.pricePerSeat,
          offerDoorstepPickupDrop: widget.offerDoorstepPickupDrop,
          detourRadiusKm: widget.detourRadiusKm,
          detourRatePerKm: widget.detourRatePerKm,
          intermediatePickups: intermediateList,
        ),
      ),
    );
  }

  // ── Build UI ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final pickupDisplayName = widget.pickup?.formattedAddress.isNotEmpty == true
        ? widget.pickup!.formattedAddress
        : (widget.pickup?.name.isNotEmpty == true
            ? widget.pickup!.name
            : 'Pickup Location');

    final destDisplayName = widget.destination?.formattedAddress.isNotEmpty == true
        ? widget.destination!.formattedAddress
        : (widget.destination?.name.isNotEmpty == true
            ? widget.destination!.name
            : 'Destination Location');

    final routePlan = _buildRoutePlan();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Post Ride',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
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
            Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 1. Pickup & Destination Summary Card ────────────────────
                    _buildPickupDestinationCard(pickupDisplayName, destDisplayName),

                    const SizedBox(height: 18),

                    // ── 2. Route Map Preview ────────────────────────────────────
                    _buildMapPreview(),

                    const SizedBox(height: 22),

                    // ── 3. Pickup Points Header & Options ───────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pickup points',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (_pickupPoints.isNotEmpty)
                          Text(
                            '${_pickupPoints.length} stop${_pickupPoints.length > 1 ? 's' : ''} added',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // When no stops are added yet: show clean prompt to add
                    if (_pickupPoints.isEmpty)
                      _buildEmptyPickupPrompt()
                    else ...[
                      // List of driver-added stops with price badge and remove controls
                      ..._pickupPoints.map((point) => _buildAddedPickupCard(point)),
                      const SizedBox(height: 8),
                      // Button to add more stops
                      _buildAddAnotherPointButton(),
                    ],

                    const SizedBox(height: 24),

                    // ── 4. Route Plan Timeline ──────────────────────────────────
                    const Text(
                      'Route Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildRoutePlanTimeline(routePlan),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),

            // ── 5. Sticky Bottom Action Button ────────────────────────────────
            _buildBottomBar(),
          ],
        ),
          ],
        ),
      ),
    );
  }

  // ── Widget Builders ─────────────────────────────────────────────────────────

  /// 30x30 pin icon: exported Figma PNG, with a drawn fallback if missing.
  Widget _buildLocationIcon({
    required String asset,
    required IconData fallbackIcon,
    required Color color,
  }) {
    return SizedBox(
      width: 30,
      height: 30,
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(fallbackIcon, color: color, size: 18),
        ),
      ),
    );
  }

  // Figma 88246851: two stacked white cards (68px, radius 10, shadow
  // 0 0 4 #EDE8FF, no gap); icon 30x30, label 12 #A1A1A1, address 12 black.
  Widget _buildLocationCard({
    required String label,
    required String address,
    required Widget icon,
  }) {
    return Container(
      width: double.infinity,
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Color(0xFFEDE8FF), blurRadius: 4)],
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 19),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Color(0xFFA1A1A1)),
                ),
                const SizedBox(height: 4),
                Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.black),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickupDestinationCard(String pickupText, String destText) {
    return Column(
      children: [
        _buildLocationCard(
          label: 'Pickup location',
          address: pickupText,
          icon: _buildLocationIcon(
            asset:
                'assets/images/ChatGPT_Image_Aug_4__2026__11_34_09_AM-removebg-preview 1.png',
            fallbackIcon: Icons.my_location_rounded,
            color: const Color(0xFF4CAF50),
          ),
        ),
        _buildLocationCard(
          label: 'Destination',
          address: destText,
          icon: _buildLocationIcon(
            asset: 'assets/images/image 23.png',
            fallbackIcon: Icons.flag_rounded,
            color: const Color(0xFFE53935),
          ),
        ),
      ],
    );
  }

  Widget _buildMapPreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 190,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300, width: 1),
        ),
        child: RouteMapWebView(
          draftId: widget.draftId,
          draftRefreshKey: _pickupPoints.length,
          pickup: widget.pickup?.name ?? 'Pickup',
          destination: widget.destination?.name ?? 'Destination',
          pickupPoint: widget.pickup,
          destPoint: widget.destination,
          candidateRoutes: widget.route?.candidateRoutes ?? const [],
          height: 190,
          borderRadius: 16,
          interactive: true,
          selectedRouteIndex: 0,
        ),
      ),
    );
  }

  Widget _buildEmptyPickupPrompt() {
    return InkWell(
      onTap: _onAddPickupPoint,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFBFBFE),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_location_alt_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '+ Add Pickup Point',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Search stops along the highway corridor (e.g. Suryapet, Kodad)',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddedPickupCard(_SelectablePickupPoint point) {
    final fareDisplay = point.price != null && point.price! > 0
        ? '₹ ' + point.price!.toStringAsFixed(0)
        : '₹ --';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: point.isOffCorridor ? Colors.orange.shade300 : Colors.grey.shade200,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: point.isOffCorridor ? const Color(0xFFFFF3E0) : const Color(0xFFF3EDF7),
            ),
            child: Center(
              child: Icon(
                Icons.location_on_rounded,
                size: 18,
                color: point.isOffCorridor ? Colors.orange : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        point.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (point.isOffCorridor)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.orange.shade300),
                        ),
                        child: const Text(
                          'Detour',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Estimated stop time: ${point.etaTime ?? "-- : --"}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (point.distanceToDestinationKm != null ||
                    point.distanceFromOriginKm != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'To destination: ${point.distanceToDestinationKm?.toStringAsFixed(0) ?? "--"} km • From origin: ${point.distanceFromOriginKm?.toStringAsFixed(0) ?? "--"} km',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),

          // ── Price Stepper (₹10 step) & Edit Action ────────────────────────
          Builder(
            builder: (_) {
              final currentPrice = point.price ?? 0;
              final minBound = point.minPrice ?? 10;
              final canDec = !_isUpdatingPickup && currentPrice > minBound;
              final canInc = !_isUpdatingPickup &&
                  (point.maxPrice == null || currentPrice < point.maxPrice!);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0EDFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: canDec ? () => _stepStopPrice(point, -10) : null,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.remove_rounded,
                              size: 16,
                              color: canDec ? AppColors.primary : Colors.grey.shade400,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => _editStopPrice(point),
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Text(
                              fareDisplay,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: canInc ? () => _stepStopPrice(point, 10) : null,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.add_rounded,
                              size: 16,
                              color: canInc ? AppColors.primary : Colors.grey.shade400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'per seat',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(width: 4),

          // ── Remove Button ─────────────────────────────────────────────────
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 22,
              color: Color(0xFFE53935),
            ),
            tooltip: 'Remove stop',
            onPressed: _isUpdatingPickup
                ? null
                : () async {
                    if (widget.draftId != null &&
                        widget.draftId!.isNotEmpty &&
                        point.pickupId != null &&
                        point.pickupId!.isNotEmpty) {
                      setState(() => _isUpdatingPickup = true);
                      final res = await RideService.removeRouteDraftPickupPoint(
                        draftId: widget.draftId!,
                        pickupId: point.pickupId!,
                      );
                      if (!mounted) return;
                      setState(() {
                        _isUpdatingPickup = false;
                        if (res['success'] == true && res['data'] is Map) {
                          _syncPickupsFromDraftData(Map<String, dynamic>.from(res['data'] as Map));
                        } else {
                          _pickupPoints.remove(point);
                        }
                      });
                    } else {
                      setState(() {
                        _pickupPoints.remove(point);
                      });
                    }
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildAddAnotherPointButton() {
    return InkWell(
      onTap: _onAddPickupPoint,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary, width: 1.2),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline_rounded, color: AppColors.primary, size: 18),
            SizedBox(width: 8),
            Text(
              '+ Add Another Pickup Point',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Figma 88246851 route plan: 12px grey (#D9D9D9) stop dots joined by a 1px
  // line, car glyph (20x17) on the first stop. The marker column has a fixed
  // width and the line is drawn inside it, so the line always runs through
  // the centre of every marker.
  static const Color _timelineGrey = Color(0xFFD9D9D9);
  static const double _timelineMarkerY = 10;

  Widget _buildRoutePlanTimeline(List<_RoutePlanItem> items) {
    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];
        final isFirst = index == 0;
        final isLast = index == items.length - 1;

        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Time column
                SizedBox(
                  width: 72,
                  child: Text(
                    _formatTimeAligned(item.time),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                ),

                // Marker column with the connector line inside it
                SizedBox(
                  width: 20,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        top: isFirst ? _timelineMarkerY : 0,
                        bottom: isLast ? null : 0,
                        height: isLast ? _timelineMarkerY : null,
                        child: Container(width: 1, color: _timelineGrey),
                      ),
                      Positioned(
                        top: item.isStart ? 1 : _timelineMarkerY - 6,
                        child: item.isStart
                            ? Container(
                                width: 20,
                                height: 17,
                                color: Colors.white,
                                child: Image.asset(
                                  'assets/images/glyphs-poly_car-wash.png',
                                  width: 20,
                                  height: 17,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.directions_car_filled_rounded,
                                    size: 17,
                                    color: AppColors.primary,
                                  ),
                                ),
                              )
                            : Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: _timelineGrey,
                                  shape: BoxShape.circle,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 14),

                // Location name & price badge
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.location,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      if (item.price != null && item.price! > 0 && !item.isStart)
                        Container(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0EDFC),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '₹ ${item.price!.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: CustomButton(
        text: 'Next',
        onPressed: _handleNext,
      ),
    );
  }
}

class _RouteDraftStopSearchResult {
  final LocationPoint? point;
  final bool useFallback;
  final String fallbackQuery;

  const _RouteDraftStopSearchResult({
    this.point,
    this.useFallback = false,
    this.fallbackQuery = '',
  });
}

class _RouteDraftStopSearchSheet extends StatefulWidget {
  final String draftId;

  const _RouteDraftStopSearchSheet({required this.draftId});

  @override
  State<_RouteDraftStopSearchSheet> createState() => _RouteDraftStopSearchSheetState();
}

class _RouteDraftStopSearchSheetState extends State<_RouteDraftStopSearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _suggestions = [];
  bool _isSearching = false;
  String? _errorText;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _runSearch(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _suggestions = [];
        _isSearching = false;
        _errorText = null;
      });
      return;
    }
    setState(() {
      _isSearching = true;
      _errorText = null;
    });
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final res = await RideService.searchRouteDraftStops(
        draftId: widget.draftId,
        query: query,
      );
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        if (res['success'] == true && res['suggestions'] is List) {
          _suggestions = List<Map<String, dynamic>>.from(
            (res['suggestions'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e)),
          );
        } else {
          _suggestions = [];
          _errorText = res['message']?.toString();
        }
      });
    });
  }

  void _selectStop(Map<String, dynamic> s) {
    FocusManager.instance.primaryFocus?.unfocus();
    final name = (s['name'] ?? '').toString();
    final addr = (s['address'] ?? name).toString();
    Navigator.pop(
      context,
      _RouteDraftStopSearchResult(
        point: LocationPoint(
          name: name,
          formattedAddress: addr,
          latitude: (s['lat'] as num?)?.toDouble() ?? 0.0,
          longitude: (s['lng'] as num?)?.toDouble() ?? 0.0,
          placeId: s['placeId']?.toString(),
        ),
      ),
    );
  }

  void _openFallback() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(
      context,
      _RouteDraftStopSearchResult(
        useFallback: true,
        fallbackQuery: _searchController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomInset + 20,
      ),
      child: SizedBox(
        height: screenHeight * 0.65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Add Pickup Point Along Route',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: _runSearch,
              decoration: InputDecoration(
                hintText: 'Search stops along your selected route...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                        ),
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF6F6F9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_errorText != null && _errorText!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_errorText!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
              ),
            Expanded(
              child: _suggestions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _searchController.text.trim().length < 2
                                ? 'Type at least 2 characters to search stops on your route'
                                : (_isSearching ? 'Searching stops...' : 'No stops found on route'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 14),
                          TextButton.icon(
                            onPressed: _openFallback,
                            icon: const Icon(Icons.map_outlined, size: 18),
                            label: const Text('Search all locations instead'),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final s = _suggestions[idx];
                        final name = (s['name'] ?? '').toString();
                        final addr = (s['address'] ?? name).toString();
                        final dist = (s['distanceToSelectedRouteKm'] as num?)?.toDouble();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0EDFC),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.add_location_alt_rounded, color: AppColors.primary, size: 20),
                          ),
                          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text(
                            dist != null ? '$addr • ${dist.toStringAsFixed(2)} km from route' : addr,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          onTap: () => _selectStop(s),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}