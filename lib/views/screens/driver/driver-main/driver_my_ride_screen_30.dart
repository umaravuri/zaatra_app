import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/place_location_model.dart';
import '../../../../services/api_service.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/ride_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/location_autocomplete_picker_modal.dart';
import '../../../widgets/multi_date_picker_dialog.dart';
import '../../../widgets/route_map_webview.dart';
import 'driver_intermediate_pickups_screen.dart';

class DriverMyRideScreen extends StatefulWidget {
  const DriverMyRideScreen({super.key});

  @override
  State<DriverMyRideScreen> createState() => _DriverMyRideScreenState();
}

class _DriverMyRideScreenState extends State<DriverMyRideScreen> {
  LocationPoint? _pickupLocation;
  LocationPoint? _destLocation;

  RouteResult? _routeResult;
  bool _isLoadingRoute = false;
  int _selectedRouteIndex = 0;
  String? _draftId;
  bool _isSavingDraft = false;
  List<Map<String, dynamic>> _routeOptions = [];
  List<String> _luggageOptions = [
    'No Luggage',
    '1 Small Bag',
    '1 Medium Bag',
    '2 Bags (Medium)',
    'Heavy / Large Luggage',
  ];

  final GlobalKey _dateFieldKey = GlobalKey();
  DateTime? _selectedDateTime;
  List<DateTime> _selectedDates = [];
  String? _date;
  String? _time;
  String? _seats;
  
  // Pricing State
  static const double _defaultRatePerKm = 2.0;
  final TextEditingController _pricePerSeatController = TextEditingController();
  double _calculatedPricePerSeat = 0;
  double _tripDistanceKm = 0;
  bool _isCalculatingPrice = false;
  bool _hasManuallyEditedPrice = false;
  Timer? _debounceTimer;

  String _luggage = '';
  List<Map<String, dynamic>> _existingDriverRides = [];

  @override
  void initState() {
    super.initState();
    _loadExistingDriverRides();
  }

  Future<void> _loadExistingDriverRides() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = await AuthService.getCurrentUser();
      final phone = prefs.getString('currentPhone') ?? user?['phone']?.toString() ?? '';
      final cleanDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');

      final res = await ApiService.get('/rides');
      if (res['success'] == true && res['rides'] is List) {
        final allRides = List<Map<String, dynamic>>.from(res['rides']);
        final filtered = allRides.where((r) {
          final driverPhone = (r['driverPhone'] ?? r['phone'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
          if (cleanDigits.isNotEmpty && driverPhone.isNotEmpty) {
            return driverPhone.contains(cleanDigits) || cleanDigits.contains(driverPhone);
          }
          return true;
        }).toList();

        if (mounted) {
          setState(() {
            _existingDriverRides = filtered;
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _pricePerSeatController.dispose();
    super.dispose();
  }

  String _formatDepartsDate() {
    final dt = _selectedDateTime ?? DateTime.now();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  int _parseSeatsCount() {
    if (_seats == null) return 3;
    return int.tryParse(_seats!.replaceAll(RegExp(r'[^0-9]'), '')) ?? 3;
  }

  void _applySelectedRoutePricing(int index) {
    if (index >= 0 && index < _routeOptions.length) {
      final opt = _routeOptions[index];
      final calcBase = (opt['calculatedBasePrice'] as num?)?.toDouble() ??
          (_tripDistanceKm * _defaultRatePerKm).roundToDouble();
      _calculatedPricePerSeat = calcBase;
    } else if (_tripDistanceKm > 0) {
      _calculatedPricePerSeat = (_tripDistanceKm * _defaultRatePerKm).roundToDouble();
    } else {
      _calculatedPricePerSeat = 0;
    }
    if (!_hasManuallyEditedPrice && _calculatedPricePerSeat > 0) {
      _pricePerSeatController.text = _calculatedPricePerSeat.toStringAsFixed(0);
    }
  }

  void _onRouteSelected(int index) {
    if (_routeResult == null || index >= _routeResult!.candidateRoutes.length) return;
    final r = _routeResult!.candidateRoutes[index];
    setState(() {
      _selectedRouteIndex = index;
      if (r.distanceMeters > 0) {
        _tripDistanceKm = r.distanceMeters / 1000.0;
      } else {
        _tripDistanceKm = double.tryParse(r.distanceText.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
      }
      _applySelectedRoutePricing(index);
    });
  }

  Future<void> _fetchRouteOptions() async {
    if (_pickupLocation == null || _destLocation == null) return;

    setState(() {
      _isLoadingRoute = true;
      _isCalculatingPrice = true;
    });

    final fromStr = _pickupLocation!.formattedAddress.isNotEmpty
        ? _pickupLocation!.formattedAddress
        : _pickupLocation!.name;
    final toStr = _destLocation!.formattedAddress.isNotEmpty
        ? _destLocation!.formattedAddress
        : _destLocation!.name;
    final enteredPrice = double.tryParse(_pricePerSeatController.text.trim());

    final res = await RideService.getRouteOptions(
      pickupLocation: fromStr,
      destinationLocation: toStr,
      pickupPlaceId: _pickupLocation!.placeId ?? '',
      destinationPlaceId: _destLocation!.placeId ?? '',
      departs: _selectedDateTime != null ? _formatDepartsDate() : null,
      departureTime: _time,
      seats: _seats != null ? _parseSeatsCount() : null,
      pricePerSeat: (_hasManuallyEditedPrice && enteredPrice != null && enteredPrice > 0)
          ? enteredPrice
          : null,
      luggagePolicy: _luggage,
    );

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() {
        _isLoadingRoute = false;
        _isCalculatingPrice = false;
      });
      final msg = res['message']?.toString() ?? 'Could not fetch route options.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
      );
      return;
    }

    // Update resolved pickup/destination coordinates if returned
    if (res['pickup'] is Map) {
      final p = res['pickup'] as Map;
      _pickupLocation = LocationPoint(
        name: (p['name'] ?? _pickupLocation!.name).toString(),
        formattedAddress: (p['address'] ?? _pickupLocation!.formattedAddress).toString(),
        latitude: (p['lat'] as num?)?.toDouble() ?? _pickupLocation!.latitude,
        longitude: (p['lng'] as num?)?.toDouble() ?? _pickupLocation!.longitude,
        placeId: (p['placeId'] ?? _pickupLocation!.placeId)?.toString(),
      );
    }
    if (res['destination'] is Map) {
      final d = res['destination'] as Map;
      _destLocation = LocationPoint(
        name: (d['name'] ?? _destLocation!.name).toString(),
        formattedAddress: (d['address'] ?? _destLocation!.formattedAddress).toString(),
        latitude: (d['lat'] as num?)?.toDouble() ?? _destLocation!.latitude,
        longitude: (d['lng'] as num?)?.toDouble() ?? _destLocation!.longitude,
        placeId: (d['placeId'] ?? _destLocation!.placeId)?.toString(),
      );
    }

    if (res['luggagePolicy'] is Map && res['luggagePolicy']['labels'] is List) {
      final labels = List<String>.from(res['luggagePolicy']['labels'].map((e) => e.toString()));
      if (labels.isNotEmpty) {
        _luggageOptions = labels;
      }
    }

    final rawOptions = res['routeOptions'] is List
        ? List<Map<String, dynamic>>.from(
            (res['routeOptions'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
          )
        : <Map<String, dynamic>>[];

    final candidates = <CandidateRoute>[];
    for (int i = 0; i < rawOptions.length; i++) {
      final o = rawOptions[i];
      final distKm = (o['distanceKm'] as num?)?.toDouble() ?? 0.0;
      final summary = (o['summary'] ?? o['routeName'] ?? 'Route ${i + 1}').toString();
      candidates.add(
        CandidateRoute(
          routeIndex: (o['routeIndex'] as num?)?.toInt() ?? i,
          summary: summary,
          name: (o['routeName'] ?? 'Route ${i + 1}: $summary').toString(),
          distanceText: (o['distanceText'] ?? '${distKm.toStringAsFixed(1)} km').toString(),
          distanceMeters: (distKm * 1000).round(),
          durationText: (o['durationText'] ?? '0 mins').toString(),
          durationSeconds: (o['durationSeconds'] as num?)?.toInt() ?? 0,
          overviewPolyline: (o['overviewPolyline'] ?? '').toString(),
          isRecommended: o['isRecommended'] == true || i == 0,
        ),
      );
    }

    RouteResult? parsedRoute;
    if (candidates.isNotEmpty) {
      final first = candidates[0];
      parsedRoute = RouteResult(
        distanceText: first.distanceText,
        distanceMeters: first.distanceMeters,
        durationText: first.durationText,
        durationSeconds: first.durationSeconds,
        overviewPolyline: first.overviewPolyline,
        startAddress: _pickupLocation!.formattedAddress,
        endAddress: _destLocation!.formattedAddress,
        candidateRoutes: candidates,
      );
    }

    setState(() {
      _isLoadingRoute = false;
      _isCalculatingPrice = false;
      _routeOptions = rawOptions;
      _routeResult = parsedRoute;
      if (_selectedRouteIndex >= candidates.length) {
        _selectedRouteIndex = 0;
      }
      if (candidates.isNotEmpty) {
        final active = candidates[_selectedRouteIndex];
        _tripDistanceKm = active.distanceMeters / 1000.0;
        _applySelectedRoutePricing(_selectedRouteIndex);
      }
    });
  }

  Future<void> _selectPickup() async {
    final picked = await LocationAutocompletePickerModal.show(
      context,
      title: 'Select Pickup Location',
      initialQuery: _pickupLocation?.name ?? '',
    );

    if (picked != null && mounted) {
      setState(() {
        _pickupLocation = picked;
        _hasManuallyEditedPrice = false;
      });
      _fetchRouteOptions();
    }
  }

  Future<void> _selectDestination() async {
    final picked = await LocationAutocompletePickerModal.show(
      context,
      title: 'Select Destination',
      initialQuery: _destLocation?.name ?? '',
    );

    if (picked != null && mounted) {
      setState(() {
        _destLocation = picked;
        _hasManuallyEditedPrice = false;
      });
      _fetchRouteOptions();
    }
  }

  String _formatApiDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final maxDate = today.add(const Duration(days: 29));

    final initialList = _selectedDates.isNotEmpty
        ? _selectedDates
        : (_selectedDateTime != null ? <DateTime>[_selectedDateTime!] : <DateTime>[]);

    final picked = await MultiDatePickerDialog.show(
      context,
      initialDates: initialList,
      firstDate: today,
      lastDate: maxDate,
      maxDates: 30,
    );

    if (picked != null && picked.isNotEmpty) {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final sorted = List<DateTime>.from(picked)..sort((a, b) => a.compareTo(b));
      final first = sorted.first;
      setState(() {
        _selectedDates = sorted;
        _selectedDateTime = first;
        if (sorted.length == 1) {
          _date = '${first.day} ${months[first.month - 1]} ${first.year}';
        } else {
          _date = '${first.day} ${months[first.month - 1]} (+${sorted.length - 1} more)';
        }
      });

      // A time chosen earlier (e.g. 9 AM for tomorrow) must not survive if
      // today is among the selected dates and that time is already past.
      final existing = _parseTimeString(_time);
      if (existing != null && _isPastTimeToday(existing)) {
        setState(() => _time = null);
        _showPastTimeMessage();
      }
    }
  }

  // ── Start-time validation (no past times on today's date) ──────────────────

  /// Parses the stored "hh:mm AM/PM" string back into a [TimeOfDay].
  TimeOfDay? _parseTimeString(String? value) {
    if (value == null) return null;
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*(AM|PM)\s*$', caseSensitive: false)
        .firstMatch(value);
    if (m == null) return null;
    var hour = int.parse(m.group(1)!) % 12;
    if (m.group(3)!.toUpperCase() == 'PM') hour += 12;
    return TimeOfDay(hour: hour, minute: int.parse(m.group(2)!));
  }

  bool _isSelectedDateToday() {
    final now = DateTime.now();
    final dates = _selectedDates.isNotEmpty
        ? _selectedDates
        : (_selectedDateTime != null ? <DateTime>[_selectedDateTime!] : <DateTime>[]);
    return dates.any((d) =>
        d.year == now.year && d.month == now.month && d.day == now.day);
  }

  /// True when the selected date is today and [t] is earlier than the current
  /// minute. The current minute itself is still allowed.
  bool _isPastTimeToday(TimeOfDay t) {
    if (!_isSelectedDateToday()) return false;
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    return t.hour * 60 + t.minute < nowMinutes;
  }

  void _showPastTimeMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Please select a time later than the current time.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _selectTime(BuildContext context) async {
    // On today's date start the picker at the current time, otherwise at 3 PM.
    final now = TimeOfDay.now();
    final initial =
        _isSelectedDateToday() ? now : const TimeOfDay(hour: 15, minute: 0);

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
            child: child!,
          ),
        );
      },
    );

    if (picked != null) {
      if (_isPastTimeToday(picked)) {
        // Reject the past time and let the driver choose again.
        _showPastTimeMessage();
        if (mounted) await _selectTime(this.context);
        return;
      }
      final hour = (picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod).toString().padLeft(2, '0');
      final minute = picked.minute.toString().padLeft(2, '0');
      final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
      setState(() {
        _time = '$hour:$minute $period';
      });
    }
  }

  void _selectSeats(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                  const SizedBox(height: 18),
                  const Text(
                    'Select Available Seats',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  ...[1, 2, 3, 4, 5, 6].map((count) {
                    final label = '$count ${count == 1 ? 'Seat' : 'Seats'}';
                    final isSelected = _seats == label;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : AppColors.inputBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.airline_seat_recline_normal_rounded, size: 20, color: isSelected ? Colors.white : AppColors.textSecondary),
                      ),
                      title: Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                      onTap: () {
                        setState(() {
                          _seats = label;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _selectLuggage(BuildContext context) {
    final options = _luggageOptions;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                  const SizedBox(height: 18),
                  const Text(
                    'Select Luggage Policy',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  ...options.map((item) {
                    final isSelected = _luggage == item;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : AppColors.inputBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.luggage_rounded, size: 20, color: isSelected ? Colors.white : AppColors.textSecondary),
                      ),
                      title: Text(
                        item,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                      onTap: () {
                        setState(() {
                          _luggage = item;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Post Ride',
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
                  // Pickup Location Card
                  InkWell(
                    onTap: _selectPickup,
                    borderRadius: BorderRadius.circular(14),
                    child: _buildLocationCard(
                      label: 'Pickup location',
                      address: _pickupLocation != null
                          ? (_pickupLocation!.formattedAddress.isNotEmpty ? _pickupLocation!.formattedAddress : _pickupLocation!.name)
                          : null,
                      placeholder: 'Select pickup location',
                      iconColor: const Color(0xFF4CAF50),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Destination Card
                  InkWell(
                    onTap: _selectDestination,
                    borderRadius: BorderRadius.circular(14),
                    child: _buildLocationCard(
                      label: 'Destination',
                      address: _destLocation != null
                          ? (_destLocation!.formattedAddress.isNotEmpty ? _destLocation!.formattedAddress : _destLocation!.name)
                          : null,
                      placeholder: 'Select destination',
                      iconColor: const Color(0xFFE53935),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Route Map Container with Live Interactive Google Map & Alternatives
                  if (_pickupLocation != null && _destLocation != null) ...[
                    RouteMapWebView(
                      pickup: _pickupLocation!.name,
                      destination: _destLocation!.name,
                      pickupPoint: _pickupLocation,
                      destPoint: _destLocation,
                      candidateRoutes: _routeResult?.candidateRoutes ?? const [],
                      height: 200,
                      borderRadius: 18,
                      interactive: true,
                      selectedRouteIndex: _selectedRouteIndex,
                      onRouteSelected: _onRouteSelected,
                    ),
                    if (_isLoadingRoute)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: LinearProgressIndicator(color: AppColors.primary, minHeight: 2),
                      ),
                    if (_routeResult != null && _routeResult!.candidateRoutes.length > 1) ...[
                      const SizedBox(height: 10),
                      // Alternative Routes Selector Cards
                      Row(
                        children: List.generate(_routeResult!.candidateRoutes.length, (idx) {
                          final r = _routeResult!.candidateRoutes[idx];
                          final isSelected = _selectedRouteIndex == idx;
                          final label = r.summary.isNotEmpty ? r.summary : 'Route ${idx + 1}';
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => _onRouteSelected(idx),
                              child: Container(
                                margin: EdgeInsets.only(left: idx == 0 ? 0 : 8),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFFAFAFA),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected ? AppColors.primary : AppColors.border,
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isSelected ? AppColors.primary : AppColors.border,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: isSelected
                                              ? Center(
                                                  child: Container(
                                                    width: 6,
                                                    height: 6,
                                                    decoration: const BoxDecoration(
                                                      color: AppColors.primary,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.normal,
                                              color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (r.isRecommended)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFDCFCE7),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'Best',
                                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.normal, color: Color(0xFF15803D)),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${r.durationText} • ${r.distanceText}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.normal,
                                        color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ] else ...[
                    // Placeholder when locations are not yet picked
                    Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8DEF8),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Center(
                        child: Text(
                          'Select pickup & destination to view map',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Date & Time Row (Select Date & Start Time)
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          key: _dateFieldKey,
                          onTap: () => _selectDate(context),
                          child: _buildInfoCard('Select Date', _date, placeholder: 'Date', icon: Icons.calendar_month_rounded),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectTime(context),
                          child: _buildInfoCard('Start Time', _time, placeholder: 'Time', icon: Icons.access_time_rounded),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Available Seats & Luggage Row
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectSeats(context),
                          child: _buildInfoCard('Available Seats', _seats, placeholder: 'Seats', icon: Icons.airline_seat_recline_normal_rounded),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectLuggage(context),
                          child: _buildInfoCard('Luggage', _luggage, placeholder: 'Luggage', icon: Icons.luggage_rounded),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // 💰 Pricing Row: Editable Price per Seat Card (same dimensions as Date/Time cards)
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Price per Seat',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (_isCalculatingPrice)
                                    const SizedBox(
                                      height: 12,
                                      width: 12,
                                      child: CircularProgressIndicator(strokeWidth: 1.5, color: AppColors.primary),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Text('₹ ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textPrimary)),
                                  Expanded(
                                    child: TextField(
                                      controller: _pricePerSeatController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                                      onChanged: (_) => _hasManuallyEditedPrice = true,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textPrimary),
                                      decoration: const InputDecoration(
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        disabledBorder: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(vertical: 2),
                                        hintText: '0',
                                        hintStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textSecondary),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(child: SizedBox()),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Next Button
                  CustomButton(
                    text: 'Next',
                    isLoading: _isSavingDraft,
                    onPressed: _isSavingDraft ? null : _handleNext,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleNext() {
    if (_pickupLocation == null || _destLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both pickup location and destination.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Pickup and destination must be different places.
    final pickupPoint = _pickupLocation!;
    final destPoint = _destLocation!;
    final samePlaceId = (pickupPoint.placeId ?? '').isNotEmpty &&
        pickupPoint.placeId == destPoint.placeId;
    final sameAddress = pickupPoint.formattedAddress.trim().isNotEmpty &&
        pickupPoint.formattedAddress.trim().toLowerCase() ==
            destPoint.formattedAddress.trim().toLowerCase();
    if (samePlaceId || sameAddress) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pickup and destination cannot be the same place.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_date == null || _selectedDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final maxAllowedDate = today.add(const Duration(days: 29));
    final datesToValidate = _selectedDates.isNotEmpty
        ? _selectedDates
        : <DateTime>[_selectedDateTime!];
    final hasOutOfRange = datesToValidate.any((d) {
      final only = DateTime(d.year, d.month, d.day);
      return only.isBefore(today) || only.isAfter(maxAllowedDate);
    });
    if (hasOutOfRange) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rides can only be scheduled within the next 30 days.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (_time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select start time.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final chosenTime = _parseTimeString(_time);
    if (chosenTime != null && _isPastTimeToday(chosenTime)) {
      _showPastTimeMessage();
      return;
    }

    if (_seats == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select available seats.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final pricePerSeat = double.tryParse(_pricePerSeatController.text.trim()) ?? 0;
    if (_pricePerSeatController.text.trim().isEmpty || pricePerSeat <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid price per seat.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }


    // Check duplicate ride date
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final targetDates = _selectedDates.isNotEmpty
        ? _selectedDates
        : (_selectedDateTime != null ? <DateTime>[_selectedDateTime!] : <DateTime>[]);
    final conflictingDates = <String>[];
    Map<String, dynamic>? firstDuplicateRide;

    for (final selectedDate in targetDates) {
      for (final ride in _existingDriverRides) {
        final status = (ride['status']?.toString().toLowerCase()) ?? '';
        if (status == 'cancelled' || status == 'completed' || status == 'finished' || status == 'rejected') {
          continue;
        }

        DateTime? rideDate;
        if (ride['departs'] != null) {
          rideDate = DateTime.tryParse(ride['departs'].toString())?.toLocal();
        }
        if (rideDate == null && ride['departureDate'] != null) {
          final parts = ride['departureDate'].toString().split(RegExp(r'[\s\-/]+'));
          if (parts.length >= 3) {
            final d = int.tryParse(parts[0]);
            final m = int.tryParse(parts[1]);
            final y = int.tryParse(parts[2]);
            if (d != null && m != null && y != null) {
              rideDate = DateTime(y, m, d);
            }
          }
        }

        if (rideDate != null &&
            rideDate.year == selectedDate.year &&
            rideDate.month == selectedDate.month &&
            rideDate.day == selectedDate.day) {
          firstDuplicateRide ??= ride;
          final label = '${selectedDate.day} ${months[selectedDate.month - 1]} ${selectedDate.year}';
          if (!conflictingDates.contains(label)) {
            conflictingDates.add(label);
          }
          break;
        }
      }
    }

    if (conflictingDates.isNotEmpty && firstDuplicateRide != null) {
      final pickup = (firstDuplicateRide['pickupLocation'] ?? firstDuplicateRide['from'] ?? 'Origin').toString().split(',').first;
      final time = firstDuplicateRide['departureTime'] ?? '';

      _showDuplicateRideDialog(
        dateStr: conflictingDates.join(', '),
        routeSummary: '$pickup${time.toString().isNotEmpty ? " ($time)" : ""}',
      );
    } else {
      _navigateToIntermediatePickups();
    }
  }

  void _showDuplicateRideDialog({
    required String dateStr,
    required String routeSummary,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.warning_amber_rounded, color: Colors.amber.shade800, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Ride Already Scheduled',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You already have a ride scheduled on $dateStr:',
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.4),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EDF7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.directions_car_rounded, color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      routeSummary,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Are you sure you want to publish another ride on the same date?',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.3),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      final targetCtx = _dateFieldKey.currentContext;
                      if (targetCtx != null) {
                        Scrollable.ensureVisible(
                          targetCtx,
                          duration: const Duration(milliseconds: 250),
                          alignment: 0.3,
                        );
                      }
                      _selectDate(context);
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Change Date', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _navigateToIntermediatePickups();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Proceed Anyway', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToIntermediatePickups() async {
    if (_isSavingDraft) return;
    final enteredPrice = double.tryParse(_pricePerSeatController.text.trim()) ?? 0;
    final finalPricePerSeat = enteredPrice > 0
        ? enteredPrice
        : (_calculatedPricePerSeat > 0
            ? _calculatedPricePerSeat
            : ((_tripDistanceKm > 0 ? _tripDistanceKm : 10.0) * _defaultRatePerKm).roundToDouble());
    final derivedBasePrice = _tripDistanceKm > 0
        ? (finalPricePerSeat / _tripDistanceKm)
        : _defaultRatePerKm;

    final selectedRouteId = (_selectedRouteIndex >= 0 && _selectedRouteIndex < _routeOptions.length)
        ? (_routeOptions[_selectedRouteIndex]['routeId']?.toString() ?? 'route-${_selectedRouteIndex + 1}')
        : 'route-${_selectedRouteIndex + 1}';

    setState(() => _isSavingDraft = true);

    String? driverId;
    String? driverName;
    String? driverPhone;
    try {
      final user = await AuthService.getCurrentUser();
      final prefs = await SharedPreferences.getInstance();
      driverId = (user?['driverId'] ?? user?['userId'] ?? user?['_id'] ?? user?['id'])?.toString();
      driverName = (user?['name'] ?? user?['fullName'] ?? prefs.getString('driver_name'))?.toString();
      driverPhone = (user?['phone'] ?? prefs.getString('currentPhone'))?.toString();
    } catch (_) {}

    final pickupAddr = _pickupLocation!.formattedAddress.isNotEmpty
        ? _pickupLocation!.formattedAddress
        : _pickupLocation!.name;
    final destAddr = _destLocation!.formattedAddress.isNotEmpty
        ? _destLocation!.formattedAddress
        : _destLocation!.name;

    final apiDates = _selectedDates.isNotEmpty
        ? _selectedDates.map(_formatApiDate).toList()
        : (_selectedDateTime != null ? <String>[_formatApiDate(_selectedDateTime!)] : <String>[]);

    final draftRes = await RideService.saveRouteDraft(
      draftId: _draftId ?? '',
      pickupLocation: pickupAddr,
      destinationLocation: destAddr,
      selectedRouteIndex: _selectedRouteIndex,
      selectedRouteId: selectedRouteId,
      departs: _formatDepartsDate(),
      dates: apiDates,
      departureTime: _time ?? '06:00 PM',
      seats: _parseSeatsCount(),
      pricePerSeat: finalPricePerSeat,
      luggagePolicy: _luggage,
      driverId: driverId,
      driverName: driverName,
      driverPhone: driverPhone,
    );

    if (!mounted) return;
    setState(() => _isSavingDraft = false);

    if (draftRes['success'] != true || draftRes['data'] is! Map) {
      final msg = draftRes['message']?.toString() ?? 'Failed to save route draft. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final draftData = Map<String, dynamic>.from(draftRes['data'] as Map);
    final savedDraftId = draftData['draftId']?.toString() ?? '';
    setState(() {
      _draftId = savedDraftId;
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DriverIntermediatePickupsScreen(
          draftId: savedDraftId,
          draftData: draftData,
          pickup: _pickupLocation,
          destination: _destLocation,
          route: _routeResult,
          date: _date,
          selectedDateTime: _selectedDateTime,
          selectedDates: _selectedDates.isNotEmpty
              ? List<DateTime>.from(_selectedDates)
              : (_selectedDateTime != null ? <DateTime>[_selectedDateTime!] : null),
          time: _time,
          seats: _seats,
          fare: '₹ ${finalPricePerSeat.toStringAsFixed(0)}',
          luggage: _luggage,
          basePricePerKm: derivedBasePrice,
          pricePerSeat: finalPricePerSeat,
        ),
      ),
    );
  }


  Widget _buildLocationCard({
    required String label,
    required String? address,
    required String placeholder,
    required Color iconColor,
  }) {
    final bool isSelected = address != null && address.isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on_rounded, color: iconColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFFA1A1A1))),
                const SizedBox(height: 4),
                Text(
                  isSelected ? address : placeholder,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                    color: isSelected ? Colors.black : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(Icons.search_rounded, size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String label, String? value, {String placeholder = '', bool isFullWidth = false, IconData? icon}) {
    final hasValue = value != null && value.isNotEmpty;
    return Container(
      width: isFullWidth ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFFA1A1A1))),
                const SizedBox(height: 4),
                Text(
                  hasValue ? value : placeholder,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                    color: hasValue ? Colors.black : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (icon != null)
            Icon(icon, size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}