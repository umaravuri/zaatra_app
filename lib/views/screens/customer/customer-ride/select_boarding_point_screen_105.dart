import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/place_location_model.dart';
import '../../../../models/ride_booking_model.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/route_map_webview.dart';
import 'select_dropping_point_screen.dart';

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
  List<Map<String, dynamic>> _boardingPoints = [];

  bool get _isDoorToDoor =>
      widget.driver.rideType == 'door_to_door' || widget.driver.isWholeCarOnly;

  int get _effectiveSeats => _isDoorToDoor
      ? (widget.driver.totalSeats > 0 ? widget.driver.totalSeats : 4)
      : (widget.session.seatsCount > 0 ? widget.session.seatsCount : 1);

  LocationPoint? _mapOrigin;
  LocationPoint? _mapDestination;
  List<CandidateRoute> _mapCandidateRoutes = [];

  String get _rideId => widget.session.rideId.trim().isNotEmpty
      ? widget.session.rideId.trim()
      : widget.driver.id.trim();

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
    final rideId = _rideId;
    List<Map<String, dynamic>> loaded = [];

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
              final stopNumber = getNum(item['stopNumber'])?.toInt() ?? 0;
              final lat = getNum(item['lat'] ?? item['latitude'])?.toDouble() ?? 0.0;
              final lng = getNum(item['lng'] ?? item['longitude'])?.toDouble() ?? 0.0;
              if (name.isNotEmpty && !_isRideDestination(name)) {
                loaded.add({
                  'id': id,
                  'name': name,
                  'time': time,
                  'stopNumber': stopNumber,
                  'lat': lat,
                  'lng': lng,
                });
              }
            } else if (item != null && item.toString().trim().isNotEmpty) {
              final name = item.toString().trim();
              if (!_isRideDestination(name)) {
                loaded.add({
                  'id': '',
                  'name': name,
                  'time': '',
                  'stopNumber': 0,
                  'lat': 0.0,
                  'lng': 0.0,
                });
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
        loaded.add({
          'id': 'bp-start',
          'name': originName,
          'time': depTime,
          'stopNumber': 1,
          'lat': 0.0,
          'lng': 0.0,
        });
      }
      int stopCounter = 2;
      for (final via in driver.viaLocations) {
        final cleanVia = via.split(',').first.trim();
        if (cleanVia.isNotEmpty &&
            !_isRideDestination(cleanVia) &&
            !loaded.any((e) => (e['name']?.toString().toLowerCase() ?? '') == cleanVia.toLowerCase())) {
          loaded.add({
            'id': 'bp-${stopCounter - 1}',
            'name': cleanVia,
            'time': depTime,
            'stopNumber': stopCounter,
            'lat': 0.0,
            'lng': 0.0,
          });
          stopCounter++;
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

    setState(() {
      _selectedIndex = index;
    });

    final rideId = _rideId;
    final bpId = (pt['id'] ?? '').toString().trim();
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
    if (_isContinuing || _boardingPoints.isEmpty) return;
    setState(() => _isContinuing = true);

    final pt = _boardingPoints[_selectedIndex];
    final selectedPoint = (pt['name'] ?? widget.session.pickup).toString().trim();
    final selectedPointId = (pt['id'] ?? '').toString().trim();
    final stopNumber = getNum(pt['stopNumber'])?.toInt();

    final res = await RideService.getDroppingPoints(
      rideId: _rideId,
      boardingPointId: selectedPointId.isNotEmpty ? selectedPointId : null,
      boardingPointName: selectedPoint.isNotEmpty ? selectedPoint : null,
      stopNumber: (stopNumber != null && stopNumber > 0) ? stopNumber : null,
      seatsCount: _effectiveSeats,
    );

    if (!mounted) return;
    setState(() => _isContinuing = false);

    if (res['success'] != true) {
      final msg = res['message']?.toString().trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (msg != null && msg.isNotEmpty)
                ? msg
                : 'Unable to load dropping points for the selected boarding point.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final dpResponse = DroppingPointsResponse.fromJson(res);
    if (dpResponse.droppingPoints.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No dropping points available after this boarding point.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final updatedSession = widget.session.copyWith(
      rideId: _rideId,
      driver: widget.driver,
      boardingPoint: selectedPoint,
      boardingPointId: selectedPointId,
      pickup: selectedPoint,
      seatsCount: _effectiveSeats,
      isDoorstepPickup: _isDoorToDoor,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectDroppingPointScreen(
          session: updatedSession,
          driver: widget.driver,
          droppingPointsResponse: dpResponse,
        ),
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
                            final name = (pt['name'] ?? '').toString();
                            final time = (pt['time'] ?? '').toString();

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

            // Bottom Continue Button (price shown on Dropping Point screen)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_isContinuing || _isLoading || _boardingPoints.isEmpty)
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
                      : const Text(
                          'Continue',
                          style: TextStyle(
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
