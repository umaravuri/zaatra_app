import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/ride_booking_model.dart';
import '../../../../services/api_service.dart';
import '../../../../services/driver_service.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/driver_cancel_ride_dialog.dart';
import 'driver_edit_ride_screen_84.dart';
import 'driver_profile_settings_screen_87.dart';
import 'driver_ride_start_details_screen_88.dart';

/// Live Trip Preparation screen shown when a driver taps "View" on an Upcoming ride.
/// Displays live route details, stops timeline, booked passengers, verification
/// reminders, and Edit / Cancel / Start Ride actions.
/// Tapping "Start Ride" officially starts the ride on the backend before
/// proceeding to [DriverRideStartDetailsScreen].
class DriverTripPreparationScreen extends StatefulWidget {
  final String? rideId;
  final Map<String, dynamic>? rideData;
  final String? origin;
  final String? destination;
  final String? departureTime;
  final String? totalDistance;

  const DriverTripPreparationScreen({
    super.key,
    this.rideId,
    this.rideData,
    this.origin,
    this.destination,
    this.departureTime,
    this.totalDistance,
  });

  @override
  State<DriverTripPreparationScreen> createState() =>
      _DriverTripPreparationScreenState();
}

class _DriverTripPreparationScreenState
    extends State<DriverTripPreparationScreen> {
  String _rideId = '';
  Map<String, dynamic> _rideData = {};
  String _origin = '';
  String _destination = '';
  String _departureTime = '';
  String _dateDisplay = '';
  String _totalDistance = '';
  List<Map<String, dynamic>> _stops = [];
  List<Map<String, dynamic>> _passengers = [];
  int? _viewsCount;
  bool _isVerified = false;
  bool _hasProfilePhoto = false;
  bool _isLoading = true;
  bool _isStarting = false;
  bool _isDriverOnline = true;
  StartRideLockStatus _startRideStatus = const StartRideLockStatus();

  @override
  void initState() {
    super.initState();
    _rideData = Map<String, dynamic>.from(widget.rideData ?? const {});
    _rideId = (widget.rideId ??
            _rideData['rideId'] ??
            _rideData['id'] ??
            _rideData['_id'] ??
            '')
        .toString();
    _origin = (widget.origin ??
            _rideData['from'] ??
            _rideData['pickupLocation'] ??
            '')
        .toString();
    _destination = (widget.destination ??
            _rideData['to'] ??
            _rideData['destinationLocation'] ??
            '')
        .toString();
    _departureTime =
        (widget.departureTime ?? _rideData['departureTime'] ?? _rideData['time'] ?? '')
            .toString();
    _totalDistance =
        (widget.totalDistance ?? _rideData['distance'] ?? '').toString();
    _hydrateFromMap(_rideData);
    _loadDriverOnlineState();
    _fetchDetails();
  }

  Future<void> _loadDriverOnlineState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('currentPhone') ?? '';
      final cleanDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
      bool online = true;
      if (cleanDigits.isNotEmpty &&
          prefs.containsKey('driver_online_state_$cleanDigits')) {
        online = prefs.getBool('driver_online_state_$cleanDigits') ?? true;
      } else if (prefs.containsKey('driver_online_state')) {
        online = prefs.getBool('driver_online_state') ?? true;
      }
      if (mounted) setState(() => _isDriverOnline = online);
    } catch (_) {}
  }

  void _hydrateFromMap(Map<String, dynamic> data) {
    if (data.isEmpty) return;

    final navMap = data['navigation'] is Map ? data['navigation'] as Map : null;
    final mapObj = data['map'] is Map ? data['map'] as Map : null;
    final from = (data['from'] ??
            data['pickupLocation'] ??
            navMap?['origin'] ??
            (mapObj?['origin'] is Map ? mapObj!['origin']['address'] : null) ??
            '')
        .toString();
    final to = (data['to'] ??
            data['destinationLocation'] ??
            navMap?['destination'] ??
            (mapObj?['destination'] is Map ? mapObj!['destination']['address'] : null) ??
            '')
        .toString();
    if (from.isNotEmpty) _origin = from;
    if (to.isNotEmpty) _destination = to;

    final startStatusMap =
        data['startRideStatus'] is Map ? data['startRideStatus'] as Map : null;
    final depTime = (data['departureTime'] ?? data['time'] ?? '').toString();
    if (depTime.isNotEmpty) _departureTime = depTime;

    final rawDate = (data['dateDisplay'] ??
            startStatusMap?['departureFormatted'] ??
            data['departureDate'] ??
            data['departs'] ??
            startStatusMap?['departureDateTime'] ??
            data['date'] ??
            data['tripHeader'] ??
            '')
        .toString();
    if (rawDate.isNotEmpty) {
      final parsed = DateTime.tryParse(rawDate);
      if (parsed != null) {
        final local = parsed.toLocal();
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ];
        _dateDisplay =
            '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
      } else {
        _dateDisplay = rawDate;
      }
    }

    final dist = (data['distance'] ?? data['totalDistance'] ?? '').toString();
    if (dist.isNotEmpty) _totalDistance = dist;

    final views = data['viewsCount'] ?? data['rideViews'] ?? data['views'];
    if (views != null) {
      _viewsCount = int.tryParse(views.toString());
    }

    _isVerified = data['isVerified'] == true ||
        data['isDriverVerified'] == true ||
        data['driverVerified'] == true ||
        data['isKycVerified'] == true ||
        (data['driver'] is Map &&
            (data['driver']['isVerified'] == true ||
                data['driver']['isKycVerified'] == true));

    final avatar = (data['driverAvatar'] ??
            data['driverPhoto'] ??
            (data['driver'] is Map ? data['driver']['avatar'] : '') ??
            '')
        .toString()
        .trim();
    _hasProfilePhoto = avatar.isNotEmpty;

    final rawStops = data['timeline'] ??
        data['routeTimeline'] ??
        data['routePlan'] ??
        data['stops'] ??
        data['intermediatePickups'];
    if (rawStops is List && rawStops.isNotEmpty) {
      _stops = rawStops
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else if (_origin.isNotEmpty || _destination.isNotEmpty) {
      _stops = [
        if (_origin.isNotEmpty)
          {'time': _departureTime, 'location': _origin, 'type': 'start'},
        if (_destination.isNotEmpty)
          {
            'time': (data['arrivalTime'] ?? '').toString(),
            'location': _destination,
            'type': 'destination',
          },
      ];
    }

    final passengerInfo =
        data['passengerInfo'] is Map ? data['passengerInfo'] as Map : null;
    final rawPassengers = passengerInfo?['passengers'] ??
        data['passengers'] ??
        data['bookings'];
    if (rawPassengers is List) {
      _passengers = rawPassengers
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    final rawLock = data['startRideStatus'];
    if (rawLock is Map) {
      _startRideStatus =
          StartRideLockStatus.fromJson(Map<String, dynamic>.from(rawLock));
    }
    _evaluateOneHourLock(data);
  }

  void _evaluateOneHourLock(Map<String, dynamic> data) {
    final isoDeparts = (_startRideStatus.departureDateTime.isNotEmpty
            ? _startRideStatus.departureDateTime
            : (data['departs'] ?? ''))
        .toString()
        .trim();
    DateTime? scheduled;
    if (isoDeparts.isNotEmpty) {
      scheduled = DateTime.tryParse(isoDeparts)?.toLocal();
    }
    if (scheduled != null) {
      final diffMinutes = scheduled.difference(DateTime.now()).inMinutes;
      if (diffMinutes > 60) {
        final unlockTime = scheduled.subtract(const Duration(hours: 1));
        final hour12 = unlockTime.hour % 12 == 0 ? 12 : unlockTime.hour % 12;
        final period = unlockTime.hour >= 12 ? 'PM' : 'AM';
        final unlockFormatted =
            '$hour12:${unlockTime.minute.toString().padLeft(2, '0')} $period';
        _startRideStatus = StartRideLockStatus(
          canStartRide: false,
          isLocked: true,
          departureDateTime: scheduled.toIso8601String(),
          startRideAllowedFromFormatted: unlockFormatted,
          minutesRemainingUntilStart: diffMinutes - 60,
          hoursRemainingUntilStart: (diffMinutes - 60) / 60.0,
          lockReason:
              'Ride cannot be started in advance. Starting will be enabled 1 hour before scheduled departure at $unlockFormatted.',
          buttonText: 'Starts at $unlockFormatted',
          hasActiveRideConflict: _startRideStatus.hasActiveRideConflict,
          conflictingRide: _startRideStatus.conflictingRide,
        );
      } else if (!_startRideStatus.hasActiveRideConflict) {
        _startRideStatus = StartRideLockStatus(
          canStartRide: true,
          isLocked: false,
          departureDateTime: scheduled.toIso8601String(),
          buttonText: 'Start Ride',
        );
      }
    }
  }

  Future<void> _fetchDetails() async {
    if (_rideId.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final res = await RideService.getRideStartDetails(rideId: _rideId);
      if (!mounted) return;
      if (res['success'] == true) {
        final payload = res['ride'] is Map
            ? Map<String, dynamic>.from(res['ride'] as Map)
            : (res['data'] is Map
                ? Map<String, dynamic>.from(res['data'] as Map)
                : res);
        final merged = <String, dynamic>{..._rideData, ...payload};
        if (res['startRideStatus'] is Map) {
          merged['startRideStatus'] = res['startRideStatus'];
        }
        if (res['passengerInfo'] is Map) {
          merged['passengerInfo'] = res['passengerInfo'];
        }
        if (res['passengers'] is List) merged['passengers'] = res['passengers'];
        if (res['timeline'] is List) {
          merged['timeline'] = res['timeline'];
        }
        if (res['routeTimeline'] is List) {
          merged['routeTimeline'] = res['routeTimeline'];
        }
        if (res['navigation'] is Map) merged['navigation'] = res['navigation'];
        if (res['map'] is Map) merged['map'] = res['map'];
        setState(() {
          _rideData = merged;
          _hydrateFromMap(merged);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _callPassenger(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number is not available.')),
      );
      return;
    }
    try {
      await launchUrl(Uri(scheme: 'tel', path: cleaned),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _onEditRide() async {
    final res = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DriverEditRideScreen(
          rideData: _rideData,
          rideId: _rideId,
        ),
      ),
    );
    if (res != null && mounted) {
      await _fetchDetails();
    }
  }

  Future<void> _onCancelRide() async {
    final reason = await DriverCancelRideDialog.show(
      context,
      origin: _origin.isNotEmpty ? _origin : 'Pickup',
      destination: _destination.isNotEmpty ? _destination : 'Destination',
      date: _dateDisplay,
      time: _departureTime,
      rideId: _rideId,
    );
    if (reason == null || !mounted) return;

    final res = await DriverService.cancelRide(rideId: _rideId, reason: reason);
    if (!mounted) return;
    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upcoming ride cancelled successfully. Reason: $reason'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
      Navigator.pop(context, {'cancelled': true});
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'Failed to cancel ride.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _onStartRide() async {
    if (_isStarting) return;

    if (!_isDriverOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please go Online on the Dashboard before starting a ride.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_startRideStatus.isLocked) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Ride Start Locked',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text(
            _startRideStatus.lockReason.isNotEmpty
                ? _startRideStatus.lockReason
                : 'This ride can only be started within 1 hour before departure.',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isStarting = true);
    try {
      final res = await RideService.startRide(rideId: _rideId);
      if (!mounted) return;
      if (res['success'] == true) {
        final updatedRideData = <String, dynamic>{
          ..._rideData,
          'status': 'in_progress',
          if (res['ride'] is Map) ...Map<String, dynamic>.from(res['ride'] as Map),
        };
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DriverRideStartDetailsScreen(
              rideId: _rideId,
              rideData: updatedRideData,
              origin: _origin,
              destination: _destination,
              departureTime: _departureTime,
              totalDistance: _totalDistance,
            ),
          ),
        );
      } else {
        if (res['isLocked'] == true) {
          setState(() {
            _startRideStatus = StartRideLockStatus.fromJson(res);
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message']?.toString() ?? 'Could not start ride. Please try again.',
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  String _shortCity(String text) => text.split(',').first.trim();

  @override
  Widget build(BuildContext context) {
    final originShort = _shortCity(_origin.isNotEmpty ? _origin : 'Pickup');
    final destShort = _shortCity(_destination.isNotEmpty ? _destination : 'Destination');
    final scheduleLine = [
      _dateDisplay,
      if (_departureTime.trim().isNotEmpty &&
          !_dateDisplay.toLowerCase().contains(_departureTime.trim().toLowerCase()))
        _departureTime,
    ].where((e) => e.trim().isNotEmpty).join(' - ');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Trip Preparation',
          style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Route Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                originShort,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Icon(Icons.arrow_forward_rounded,
                                  size: 16, color: Colors.grey),
                            ),
                            Flexible(
                              child: Text(
                                destShort,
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
                        if (scheduleLine.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            scheduleLine,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (!_isVerified || !_hasProfilePhoto) ...[
                    const SizedBox(height: 16),
                    if (!_isVerified)
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const DriverProfileSettingsScreen()),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Text('• ',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                'Verify your govt ID',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (!_hasProfilePhoto)
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const DriverProfileSettingsScreen()),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('• ',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                              Expanded(
                                child: Text(
                                  'Add your profile photo to recognize you at the meeting point',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],

                  if (_stops.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Column(
                      children: List.generate(_stops.length, (i) {
                        final stop = _stops[i];
                        final isFirst = i == 0;
                        final isLast = i == _stops.length - 1;
                        final time = (stop['time'] ?? stop['pickupTime'] ?? '').toString();
                        final loc = _shortCity(
                            (stop['location'] ?? stop['name'] ?? stop['address'] ?? '').toString());
                        return _buildTimelineItem(
                          time: time,
                          location: loc,
                          isFirst: isFirst,
                          isLast: isLast,
                        );
                      }),
                    ),
                  ],

                  const SizedBox(height: 24),

                  Text(
                    'Passengers (${_passengers.length})',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F6FD),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEAE5F7)),
                    ),
                    child: _passengers.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: Text(
                                'No passengers booked yet.',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary),
                              ),
                            ),
                          )
                        : Column(
                            children: List.generate(_passengers.length, (i) {
                              final p = _passengers[i];
                              final name = (p['name'] ??
                                      p['passengerName'] ??
                                      'Passenger')
                                  .toString();
                              final phone = (p['phone'] ??
                                      p['passengerPhone'] ??
                                      p['customerPhone'] ??
                                      p['mobile'] ??
                                      p['contactNumber'] ??
                                      '')
                                  .toString();
                              final price = (p['formattedPrice'] ??
                                      p['formattedAmount'] ??
                                      p['fare'] ??
                                      p['price'] ??
                                      p['amount'] ??
                                      '')
                                  .toString()
                                  .trim();
                              final from = _shortCity(
                                  (p['boardingPoint'] ??
                                          p['pickupLocation'] ??
                                          p['from'] ??
                                          _origin)
                                      .toString());
                              final to = _shortCity(
                                  (p['dropLocation'] ?? p['to'] ?? _destination)
                                      .toString());
                              final rawAvatar = (p['avatar'] ??
                                      p['photo'] ??
                                      p['profilePicture'] ??
                                      p['customerAvatar'] ??
                                      p['image'] ??
                                      '')
                                  .toString()
                                  .trim();
                              final avatarUrl = rawAvatar.isEmpty
                                  ? ''
                                  : (rawAvatar.startsWith('http://') ||
                                          rawAvatar.startsWith('https://')
                                      ? rawAvatar
                                      : '${ApiService.serverBaseUrl}${rawAvatar.startsWith('/') ? '' : '/'}$rawAvatar');
                              final subtitle = [
                                if (price.isNotEmpty)
                                  price.startsWith('₹') ? price : '₹ $price',
                                if (from.isNotEmpty || to.isNotEmpty)
                                  '$from → $to',
                              ].join(' ');

                              return Column(
                                children: [
                                  if (i > 0)
                                    const Divider(height: 18, thickness: 0.6),
                                  Row(
                                    children: [
                                      Stack(
                                        children: [
                                          ClipOval(
                                            child: Container(
                                              width: 42,
                                              height: 42,
                                              color: const Color(0xFFE9E2FE),
                                              child: avatarUrl.isNotEmpty
                                                  ? Image.network(
                                                      avatarUrl,
                                                      width: 42,
                                                      height: 42,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, __, ___) =>
                                                          Image.asset(
                                                        'assets/images/user.png',
                                                        width: 42,
                                                        height: 42,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    )
                                                  : Image.asset(
                                                      'assets/images/user.png',
                                                      width: 42,
                                                      height: 42,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, __, ___) =>
                                                          Center(
                                                        child: Text(
                                                          name.isNotEmpty
                                                              ? name[0]
                                                                  .toUpperCase()
                                                              : 'P',
                                                          style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color:
                                                                AppColors.primary,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                            ),
                                          ),
                                          Positioned(
                                            right: 0,
                                            bottom: 0,
                                            child: Container(
                                              width: 11,
                                              height: 11,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF22C55E),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 1.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.textPrimary),
                                            ),
                                            if (subtitle.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                subtitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.textSecondary),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.call_rounded,
                                            color: AppColors.primary, size: 20),
                                        style: IconButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFFEDE7F6),
                                        ),
                                        onPressed: () => _callPassenger(phone),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            }),
                          ),
                  ),

                  if (_viewsCount != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('No: of views of ride',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textSecondary)),
                        Text('$_viewsCount',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary)),
                      ],
                    ),
                  ],

                  if (_startRideStatus.isLocked &&
                      _startRideStatus.lockReason.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFE082)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_clock_rounded,
                              color: Color(0xFFF59E0B), size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _startRideStatus.lockReason,
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF6D4C00)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Edit Ride & Cancel Ride row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isStarting ? null : _onEditRide,
                          icon: const Icon(Icons.edit_outlined,
                              size: 16, color: AppColors.primary),
                          label: const Text('Edit Ride',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: AppColors.primary),
                            backgroundColor: const Color(0xFFF7F5FE),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isStarting ? null : _onCancelRide,
                          icon: const Icon(Icons.cancel_outlined,
                              size: 16, color: Colors.red),
                          label: const Text('Cancel Ride',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: Color(0xFFFFCDD2)),
                            backgroundColor: const Color(0xFFFFFBFA),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Primary Start Ride button (officially starts the ride)
                  CustomButton(
                    text: _isStarting ? 'Starting Ride...' : 'Start Ride',
                    isLoading: _isStarting,
                    backgroundColor: _startRideStatus.isLocked
                        ? Colors.grey.shade400
                        : AppColors.primary,
                    textColor: Colors.white,
                    onPressed: _isStarting ? null : _onStartRide,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildTimelineItem({
    required String time,
    required String location,
    required bool isFirst,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 68,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                time,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              ),
            ),
          ),
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Icon(
                  isFirst
                      ? Icons.directions_car_rounded
                      : (isLast ? Icons.location_on_rounded : Icons.circle),
                  size: isFirst || isLast ? 16 : 9,
                  color: isLast ? const Color(0xFF2E7D32) : AppColors.primary,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: Colors.grey.shade300,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Text(
                location,
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
