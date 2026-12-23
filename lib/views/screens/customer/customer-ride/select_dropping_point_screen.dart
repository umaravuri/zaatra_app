import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/place_location_model.dart';
import '../../../../models/ride_booking_model.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/route_map_webview.dart';
import 'passenger_details_screen_107.dart';

/// Select Dropping Point: chooses a drop stop strictly after the selected boarding point
/// and locks the B -> C segment fare quote via POST /api/rides/quote-fare.
class SelectDroppingPointScreen extends StatefulWidget {
  final RideBookingSession session;
  final RideDriver driver;
  final DroppingPointsResponse droppingPointsResponse;

  const SelectDroppingPointScreen({
    super.key,
    required this.session,
    required this.driver,
    required this.droppingPointsResponse,
  });

  @override
  State<SelectDroppingPointScreen> createState() =>
      _SelectDroppingPointScreenState();
}

class _SelectDroppingPointScreenState extends State<SelectDroppingPointScreen> {
  int _selectedIndex = -1;
  bool _isContinuing = false;

  bool get _isDoorToDoor =>
      widget.driver.rideType == 'door_to_door' ||
      widget.driver.isWholeCarOnly ||
      widget.droppingPointsResponse.rideType == 'door_to_door';

  int get _effectiveSeats => _isDoorToDoor
      ? (widget.driver.totalSeats > 0 ? widget.driver.totalSeats : 4)
      : (widget.session.seatsCount > 0 ? widget.session.seatsCount : 1);

  List<DroppingPointOption> get _options =>
      widget.droppingPointsResponse.droppingPoints;

  bool _isOptionAvailable(DroppingPointOption opt) {
    return _isDoorToDoor
        ? opt.isAvailableForWholeCar
        : opt.availableSeatsForSegment >= _effectiveSeats;
  }

  String get _rideId {
    if (widget.droppingPointsResponse.rideId.trim().isNotEmpty) {
      return widget.droppingPointsResponse.rideId.trim();
    }
    if (widget.session.rideId.trim().isNotEmpty) {
      return widget.session.rideId.trim();
    }
    return widget.driver.id.trim();
  }

  String get _boardingPointName {
    final fromResp =
        widget.droppingPointsResponse.selectedBoardingPoint['name']?.toString().trim() ?? '';
    if (fromResp.isNotEmpty) return fromResp;
    if (widget.session.boardingPoint.trim().isNotEmpty) {
      return widget.session.boardingPoint.trim();
    }
    return widget.session.pickup.trim();
  }

  String get _boardingPointId {
    final fromResp =
        widget.droppingPointsResponse.selectedBoardingPoint['id']?.toString().trim() ?? '';
    if (fromResp.isNotEmpty) return fromResp;
    return widget.session.boardingPointId.trim();
  }

  double get _boardingLat =>
      getNum(widget.droppingPointsResponse.selectedBoardingPoint['lat'])
          ?.toDouble() ??
      0.0;

  double get _boardingLng =>
      getNum(widget.droppingPointsResponse.selectedBoardingPoint['lng'])
          ?.toDouble() ??
      0.0;

  DroppingPointOption? get _selectedOption =>
      (_selectedIndex >= 0 && _selectedIndex < _options.length)
          ? _options[_selectedIndex]
          : null;

  LocationPoint? get _mapOrigin {
    if (_boardingPointName.isEmpty && _boardingLat == 0.0 && _boardingLng == 0.0) {
      return null;
    }
    return LocationPoint(
      name: _boardingPointName,
      formattedAddress: _boardingPointName,
      latitude: _boardingLat,
      longitude: _boardingLng,
    );
  }

  LocationPoint? get _mapDestination {
    final opt = _selectedOption;
    if (opt == null) return null;
    return LocationPoint(
      name: opt.name,
      formattedAddress: opt.name,
      latitude: opt.lat,
      longitude: opt.lng,
    );
  }

  List<CandidateRoute> get _mapCandidateRoutes {
    final opt = _selectedOption;
    if (opt == null || opt.overviewPolyline.isEmpty) return const [];
    return [
      CandidateRoute(
        routeIndex: 0,
        summary: '$_boardingPointName to ${opt.name}',
        name: '$_boardingPointName → ${opt.name}',
        distanceText: opt.distanceText.isNotEmpty
            ? opt.distanceText
            : '${opt.distanceKm.toStringAsFixed(0)} km',
        distanceMeters: (opt.distanceKm * 1000).round(),
        durationText: opt.durationText,
        durationSeconds: 0,
        overviewPolyline: opt.overviewPolyline,
        isRecommended: true,
      ),
    ];
  }

  String get _ctaLabel {
    final opt = _selectedOption;
    if (opt == null) return 'Select dropping point';
    if (opt.costLabel.trim().isNotEmpty) return opt.costLabel.trim();
    if (opt.totalFare > 0) {
      return 'Continue • ₹ ${opt.totalFare.toStringAsFixed(0)}';
    }
    return 'Continue';
  }

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < _options.length; i++) {
      if (_isOptionAvailable(_options[i])) {
        _selectedIndex = i;
        break;
      }
    }
  }

  Future<void> _onContinue() async {
    final opt = _selectedOption;
    if (_isContinuing || opt == null || !_isOptionAvailable(opt)) return;

    setState(() => _isContinuing = true);

    final quoteRes = await RideService.quoteFare(
      rideId: _rideId,
      pickupName: _boardingPointName,
      boardingPointId: _boardingPointId.isNotEmpty ? _boardingPointId : null,
      pickupLat: _boardingLat != 0.0 ? _boardingLat : null,
      pickupLng: _boardingLng != 0.0 ? _boardingLng : null,
      isDoorstepPickup: _isDoorToDoor,
      dropoffName: opt.name,
      droppingPointId: opt.id.isNotEmpty ? opt.id : null,
      dropoffLat: opt.lat != 0.0 ? opt.lat : null,
      dropoffLng: opt.lng != 0.0 ? opt.lng : null,
      isDoorstepDrop: _isDoorToDoor,
      seatsCount: _effectiveSeats,
      isWholeCar: _isDoorToDoor,
    );

    if (!mounted) return;
    setState(() => _isContinuing = false);

    if (quoteRes['success'] != true) {
      final msg = quoteRes['message']?.toString().trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (msg != null && msg.isNotEmpty)
                ? msg
                : 'Unable to lock fare for this dropping point. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final q = FareQuoteResult.fromJson(quoteRes);
    final updatedSession = widget.session.copyWith(
      rideId: _rideId,
      driver: widget.driver,
      boardingPoint: _boardingPointName,
      boardingPointId: _boardingPointId,
      pickup: _boardingPointName,
      droppingPoint: opt.name,
      droppingPointId: opt.id,
      destination: opt.name,
      customerDropAddress: opt.name,
      seatsCount: _effectiveSeats,
      isDoorstepPickup: _isDoorToDoor,
      totalAmount: q.totalPayableAmount > 0 ? q.totalPayableAmount : opt.totalFare,
      detourCharge: q.detourSurcharge,
      quoteId: q.quoteId,
      fareQuote: q,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PassengerDetailsScreen(session: updatedSession),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destName = _selectedOption?.name ?? widget.session.destination;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Select dropping point',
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
            // Route Map Card showing B -> C segment polyline
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: RouteMapWebView(
                pickup: _boardingPointName,
                destination: destName,
                pickupPoint: _mapOrigin,
                destPoint: _mapDestination,
                candidateRoutes: _mapCandidateRoutes,
                rideId: _mapCandidateRoutes.isEmpty ? _rideId : null,
                height: 230,
                borderRadius: 16,
                interactive: true,
              ),
            ),

            // Selected Boarding Point pill
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primaryBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.trip_origin_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'From: $_boardingPointName',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Dropping Points Radio List
            Expanded(
              child: _options.isEmpty
                  ? const Center(
                      child: Text(
                        'No dropping points available after this boarding point.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _options.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        color: Color(0xFFEEEEEE),
                      ),
                      itemBuilder: (context, index) {
                        final opt = _options[index];
                        final isAvailable = _isOptionAvailable(opt);
                        final isSelected = isAvailable && index == _selectedIndex;

                        final metaParts = <String>[
                          if (opt.time.isNotEmpty) opt.time,
                          if (opt.distanceText.isNotEmpty)
                            opt.distanceText
                          else if (opt.distanceKm > 0)
                            '${opt.distanceKm.toStringAsFixed(0)} km',
                          if (opt.durationText.isNotEmpty) opt.durationText,
                        ];

                        return InkWell(
                          onTap: isAvailable
                              ? () => setState(() => _selectedIndex = index)
                              : null,
                          child: Opacity(
                            opacity: isAvailable ? 1.0 : 0.5,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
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
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          opt.name,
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
                                        if (metaParts.isNotEmpty ||
                                            !isAvailable) ...[
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              if (metaParts.isNotEmpty)
                                                Flexible(
                                                  child: Text(
                                                    metaParts.join(' • '),
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              if (!isAvailable) ...[
                                                if (metaParts.isNotEmpty)
                                                  const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFFFEBEE),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: Text(
                                                    _isDoorToDoor
                                                        ? 'Booked'
                                                        : 'Unavailable',
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color(0xFFC62828),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  if (opt.totalFare > 0)
                                    Text(
                                      '₹ ${opt.totalFare.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Bottom Dynamic Segment Price CTA Button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_isContinuing || _selectedOption == null)
                      ? null
                      : _onContinue,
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
