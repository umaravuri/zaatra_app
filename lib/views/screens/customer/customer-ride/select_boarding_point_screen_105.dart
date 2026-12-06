import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/place_location_model.dart';
import '../../../../models/ride_booking_model.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/route_map_webview.dart';
import 'passenger_details_screen_107.dart';

/// Screen 105: Select Boarding Point (intermediate pickup selection)
class SelectBoardingPointScreen105 extends StatefulWidget {
  final RideBookingSession session;
  final RideDriver driver;
  final double initialFare;

  const SelectBoardingPointScreen105({
    super.key,
    required this.session,
    required this.driver,
    required this.initialFare,
  });

  @override
  State<SelectBoardingPointScreen105> createState() =>
      _SelectBoardingPointScreen105State();
}

class _SelectBoardingPointScreen105State
    extends State<SelectBoardingPointScreen105> {
  bool _isLoading = true;
  bool _isContinuing = false;
  int _selectedIndex = 0;
  List<Map<String, String>> _boardingPoints = [];

  bool get _isDoorToDoor =>
      widget.driver.rideType == 'door_to_door' || widget.driver.isWholeCarOnly;

  int get _effectiveSeats => _isDoorToDoor
      ? (widget.driver.totalSeats > 0 ? widget.driver.totalSeats : 4)
      : (widget.session.seatsCount > 0 ? widget.session.seatsCount : 1);

  double? _selectedPricePerSeat;
  String? _selectedCostPerSeatText;
  LocationPoint? _mapOrigin;
  LocationPoint? _mapDestination;
  List<CandidateRoute> _mapCandidateRoutes = [];

  double get _effectiveInitialFare {
    if (_selectedPricePerSeat != null && _selectedPricePerSeat! > 0) {
      return _selectedPricePerSeat! * _effectiveSeats;
    }
    if (_isDoorToDoor) {
      if (widget.driver.wholeCarPrice > 0) return widget.driver.wholeCarPrice;
      if (widget.initialFare > 0) return widget.initialFare;
      return widget.driver.pricePerSeat;
    }
    if (widget.driver.pricePerSeat > 0) {
      return widget.driver.pricePerSeat * _effectiveSeats;
    }
    return widget.initialFare;
  }

  String get _ctaLabel {
    if (_isDoorToDoor) {
      final ridePrice = (_selectedPricePerSeat != null && _selectedPricePerSeat! > 0)
          ? (_selectedPricePerSeat! * _effectiveSeats)
          : (widget.driver.wholeCarPrice > 0
              ? widget.driver.wholeCarPrice
              : (widget.driver.pricePerSeat > 0
                  ? widget.driver.pricePerSeat
                  : widget.initialFare));
      return ridePrice > 0
          ? 'Cost Per Ride ₹ ${ridePrice.toStringAsFixed(0)}'
          : 'Cost Per Ride';
    }
    if (_selectedCostPerSeatText != null && _selectedCostPerSeatText!.isNotEmpty) {
      return _selectedCostPerSeatText!;
    }
    final seatPrice = (_selectedPricePerSeat != null && _selectedPricePerSeat! > 0)
        ? _selectedPricePerSeat!
        : (widget.driver.pricePerSeat > 0
            ? widget.driver.pricePerSeat
            : widget.initialFare);
    return seatPrice > 0
        ? 'Cost Per Seat ₹ ${seatPrice.toStringAsFixed(0)}'
        : 'Cost Per Seat';
  }

  bool _isRideDestination(String pointName) {
    final normalizedPoint = pointName.split(',').first.trim().toLowerCase();
    if (normalizedPoint.isEmpty) return false;
    final candidates = [
      widget.driver.destinationPoint,
      widget.session.destination,
    ];
    for (final c in candidates) {
      final full = c.trim().toLowerCase();
      final first = c.split(',').first.trim().toLowerCase();
      if (full.isNotEmpty && normalizedPoint == full) return true;
      if (first.isNotEmpty && normalizedPoint == first) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _loadBoardingPoints();
  }

  void _applySelectionFromResponse(Map<String, dynamic> res) {
    final pricing = res['pricing'] is Map ? res['pricing'] as Map : null;
    final selectedBp = res['selectedBoardingPoint'] is Map
        ? res['selectedBoardingPoint'] as Map
        : null;

    final rawPrice = pricing?['pricePerSeat'] ?? selectedBp?['price'];
    if (rawPrice is num && rawPrice > 0) {
      _selectedPricePerSeat = rawPrice.toDouble();
    }
    final rawCostText =
        (pricing?['costPerSeatText'] ?? selectedBp?['costPerSeatText'])?.toString().trim();
    if (rawCostText != null && rawCostText.isNotEmpty) {
      _selectedCostPerSeatText = rawCostText;
    }

    final mapObj = res['map'] is Map ? res['map'] as Map : null;
    if (mapObj != null) {
      final orig = mapObj['origin'] is Map ? mapObj['origin'] as Map : null;
      final dest = mapObj['destination'] is Map ? mapObj['destination'] as Map : null;
      if (orig != null) {
        _mapOrigin = LocationPoint(
          name: (orig['name'] ?? '').toString(),
          formattedAddress: (orig['name'] ?? '').toString(),
          latitude: (orig['lat'] as num?)?.toDouble() ?? 0.0,
          longitude: (orig['lng'] as num?)?.toDouble() ?? 0.0,
        );
      }
      if (dest != null) {
        _mapDestination = LocationPoint(
          name: (dest['name'] ?? '').toString(),
          formattedAddress: (dest['name'] ?? '').toString(),
          latitude: (dest['lat'] as num?)?.toDouble() ?? 0.0,
          longitude: (dest['lng'] as num?)?.toDouble() ?? 0.0,
        );
      }
      final polyline = (mapObj['overviewPolyline'] ?? '').toString();
      final distKm = (mapObj['distanceKm'] as num?)?.toDouble() ?? 0.0;
      if (polyline.isNotEmpty) {
        _mapCandidateRoutes = [
          CandidateRoute(
            routeIndex: 0,
            summary: (mapObj['summaryText'] ?? '').toString(),
            name: (mapObj['summaryText'] ?? 'Selected Route').toString(),
            distanceText: (mapObj['distanceText'] ?? '${distKm.toStringAsFixed(0)} km').toString(),
            distanceMeters: (distKm * 1000).round(),
            durationText: (mapObj['durationText'] ?? '').toString(),
            durationSeconds: 0,
            overviewPolyline: polyline,
            isRecommended: true,
          ),
        ];
      }
    }
  }

  Future<void> _loadBoardingPoints() async {
    final driver = widget.driver;
    final rideId = widget.session.rideId.trim().isNotEmpty
        ? widget.session.rideId.trim()
        : driver.id.trim();
    List<Map<String, String>> loaded = [];

    if (rideId.isNotEmpty) {
      final res = await RideService.getBoardingPoints(rideId);
      if (res['success'] == true) {
        _applySelectionFromResponse(res);
        final rawList = res['boardingPoints'] ??
            res['points'] ??
            res['stops'] ??
            res['data']?['boardingPoints'] ??
            res['data'];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map) {
              final id = (item['id'] ?? '').toString().trim();
              final name = (item['name'] ??
                      item['location'] ??
                      item['stopName'] ??
                      item['address'] ??
                      item['title'] ??
                      '')
                  .toString()
                  .trim();
              final time = (item['time'] ??
                      item['departureTime'] ??
                      item['eta'] ??
                      item['pickupTime'] ??
                      '')
                  .toString()
                  .trim();
              final price = (item['price'] ?? '').toString().trim();
              final costText = (item['costPerSeatText'] ?? '').toString().trim();
              if (name.isNotEmpty && !_isRideDestination(name)) {
                loaded.add({
                  'id': id,
                  'name': name,
                  'time': time,
                  'price': price,
                  'costPerSeatText': costText,
                });
              }
            } else if (item != null && item.toString().trim().isNotEmpty) {
              final name = item.toString().trim();
              if (!_isRideDestination(name)) {
                loaded.add({'id': '', 'name': name, 'time': '', 'price': '', 'costPerSeatText': ''});
              }
            }
          }
        }
      }
    }

    if (loaded.isEmpty) {
      final originName = (driver.pickupPoint.isNotEmpty
              ? driver.pickupPoint
              : widget.session.pickup)
          .split(',')
          .first
          .trim();
      final depTime = driver.departureTime.trim();
      if (originName.isNotEmpty && !_isRideDestination(originName)) {
        loaded.add({'name': originName, 'time': depTime});
      }
      for (final via in driver.viaLocations) {
        final cleanVia = via.split(',').first.trim();
        if (cleanVia.isNotEmpty &&
            !_isRideDestination(cleanVia) &&
            !loaded.any((e) => e['name']?.toLowerCase() == cleanVia.toLowerCase())) {
          loaded.add({'name': cleanVia, 'time': depTime});
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _boardingPoints = loaded;
      _isLoading = false;
    });
  }

  Future<void> _onSelectBoardingPoint(int index) async {
    final pt = _boardingPoints[index];
    final localPrice = double.tryParse(pt['price'] ?? '');
    final localCostText = pt['costPerSeatText'];

    setState(() {
      _selectedIndex = index;
      if (localPrice != null && localPrice > 0) {
        _selectedPricePerSeat = localPrice;
      }
      if (localCostText != null && localCostText.isNotEmpty) {
        _selectedCostPerSeatText = localCostText;
      }
    });

    final rideId = widget.driver.id.trim();
    final bpId = pt['id'] ?? '';
    if (rideId.isNotEmpty && bpId.isNotEmpty) {
      final res = await RideService.getBoardingPoints(rideId, boardingPointId: bpId);
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _applySelectionFromResponse(res);
        });
      }
    }
  }

  Future<void> _onContinue() async {
    if (_isContinuing) return;
    setState(() => _isContinuing = true);

    final selectedPoint = _boardingPoints.isNotEmpty
        ? _boardingPoints[_selectedIndex]['name'] ?? widget.session.pickup
        : widget.session.pickup;
    final effectiveDrop = widget.driver.destinationPoint.isNotEmpty
        ? widget.driver.destinationPoint
        : widget.session.destination;

    double finalAmount = _effectiveInitialFare > 0
        ? _effectiveInitialFare
        : widget.session.totalAmount;
    FareQuoteResult? activeQuote;
    String? activeQuoteId;

    if (widget.driver.id.isNotEmpty) {
      try {
        final quoteRes = await RideService.quoteFare(
          rideId: widget.driver.id,
          pickupName: selectedPoint,
          dropoffName: effectiveDrop,
          seatsCount: _effectiveSeats,
          isDoorstepPickup: _isDoorToDoor,
          isDoorstepDrop: _isDoorToDoor,
        );
        if (quoteRes['success'] == true) {
          final q = FareQuoteResult.fromJson(quoteRes);
          activeQuote = q;
          activeQuoteId = q.quoteId;
          if (q.totalPayableAmount > 0) {
            finalAmount = q.totalPayableAmount;
          }
        }
      } catch (_) {}
    }

    final updatedSession = widget.session.copyWith(
      driver: widget.driver,
      boardingPoint: selectedPoint,
      pickup: selectedPoint,
      destination: effectiveDrop,
      seatsCount: _effectiveSeats,
      isDoorstepPickup: _isDoorToDoor,
      totalAmount: finalAmount,
      quoteId: activeQuoteId,
      fareQuote: activeQuote,
    );

    if (!mounted) return;
    setState(() => _isContinuing = false);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PassengerDetailsScreen(session: updatedSession),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final origin = widget.driver.pickupPoint.isNotEmpty
        ? widget.driver.pickupPoint
        : widget.session.pickup;
    final dest = widget.driver.destinationPoint.isNotEmpty
        ? widget.driver.destinationPoint
        : widget.session.destination;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Select boarding point',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Route Map Card matching Screen 105
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: RouteMapWebView(
                pickup: _mapOrigin?.name.isNotEmpty == true ? _mapOrigin!.name : origin,
                destination: _mapDestination?.name.isNotEmpty == true ? _mapDestination!.name : dest,
                pickupPoint: _mapOrigin,
                destPoint: _mapDestination,
                candidateRoutes: _mapCandidateRoutes,
                rideId: _mapCandidateRoutes.isEmpty ? widget.driver.id : null,
                height: 250,
                borderRadius: 16,
                interactive: true,
              ),
            ),

            // Boarding Points Radio List
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _boardingPoints.isEmpty
                      ? const Center(
                          child: Text(
                            'No boarding points available for this ride.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: _boardingPoints.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            color: Color(0xFFEEEEEE),
                          ),
                          itemBuilder: (context, index) {
                            final pt = _boardingPoints[index];
                            final isSelected = index == _selectedIndex;
                            final name = pt['name'] ?? '';
                            final time = pt['time'] ?? '';

                            return InkWell(
                              onTap: () => _onSelectBoardingPoint(index),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : const Color(0xFFBDBDBD),
                                          width: isSelected ? 6 : 2.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (time.isNotEmpty) ...[
                                      const SizedBox(width: 12),
                                      Text(
                                        time,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),

            // Bottom Cost Per Ride / Cost Per Seat Button matching Screen 102
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isContinuing ? null : _onContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBackground,
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isContinuing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _ctaLabel,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
