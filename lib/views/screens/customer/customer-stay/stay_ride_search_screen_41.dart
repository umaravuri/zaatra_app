import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/place_location_model.dart';
import '../../../../models/stay/stay_search_query.dart';
import '../../../../services/google_maps_service.dart';
import 'stay_search_results_screen_45.dart';

class StayRideSearchScreen extends StatefulWidget {
  final String? initialDestination;
  final DateTime? initialCheckIn;
  final DateTime? initialCheckOut;

  const StayRideSearchScreen({
    Key? key,
    this.initialDestination,
    this.initialCheckIn,
    this.initialCheckOut,
  }) : super(key: key);

  @override
  State<StayRideSearchScreen> createState() => _StayRideSearchScreenState();
}

class _StayRideSearchScreenState extends State<StayRideSearchScreen> {
  late final TextEditingController _destinationController;
  DateTime? _checkInDate;
  DateTime? _checkOutDate;

  int _rooms = 1;
  int _adults = 2;
  int _children = 0;
  bool _travellingWithPets = false;

  Timer? _debounce;
  List<PlaceAutocompletePrediction> _suggestions = [];
  double? _selectedLat;
  double? _selectedLng;
  bool _detectingLocation = false;

  @override
  void initState() {
    super.initState();
    _destinationController = TextEditingController(
      text: widget.initialDestination ?? '',
    );
    _checkInDate = widget.initialCheckIn;
    _checkOutDate = widget.initialCheckOut;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _destinationController.dispose();
    super.dispose();
  }

  void _onDestinationChanged(String value) {
    _selectedLat = null;
    _selectedLng = null;
    _debounce?.cancel();
    final query = value.trim();
    if (query.length < 2) {
      setState(() => _suggestions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final results = await GoogleMapsService.getAutocompleteSuggestions(query);
      if (!mounted) return;
      setState(() => _suggestions = results);
    });
  }

  Future<void> _selectSuggestion(PlaceAutocompletePrediction p) async {
    setState(() {
      _destinationController.text = p.mainText.isNotEmpty ? p.mainText : p.description;
      _suggestions = [];
    });
    final details = await GoogleMapsService.getPlaceDetails(p.placeId);
    if (!mounted || details == null) return;
    setState(() {
      _selectedLat = details.latitude;
      _selectedLng = details.longitude;
      if (details.formattedAddress.isNotEmpty) {
        _destinationController.text = details.formattedAddress;
      }
    });
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _detectingLocation = true);
    try {
      var loc = await GoogleMapsService.getCurrentLocation();
      if (loc != null && loc.formattedAddress.isEmpty) {
        loc = await GoogleMapsService.reverseGeocode(
              loc.latitude,
              loc.longitude,
            ) ??
            loc;
      }
      if (!mounted) return;
      if (loc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not detect current location')),
        );
        return;
      }
      setState(() {
        _selectedLat = loc!.latitude;
        _selectedLng = loc.longitude;
        _destinationController.text = loc.formattedAddress.isNotEmpty
            ? loc.formattedAddress
            : '${loc.latitude}, ${loc.longitude}';
        _suggestions = [];
      });
    } finally {
      if (mounted) setState(() => _detectingLocation = false);
    }
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String _fmt(DateTime d) => '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

  String _formatDateRange() {
    if (_checkInDate == null || _checkOutDate == null) return 'Select check-in and check-out';
    return '${_fmt(_checkInDate!)} - ${_fmt(_checkOutDate!)}';
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      initialDateRange: (_checkInDate != null && _checkOutDate != null)
          ? DateTimeRange(start: _checkInDate!, end: _checkOutDate!)
          : null,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _checkInDate = picked.start;
        _checkOutDate = picked.end;
      });
    }
  }

  void _showPetsPolicyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.pets_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text(
              'Travelling with Pets',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: const Text(
          'Most Zaatra partner stays welcome domestic pets. Please ensure up-to-date vaccinations, carry pet essentials, and confirm specific pet deposits or size limitations directly with your host before arrival.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Understood', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _executeSearch() {
    final dest = _destinationController.text.trim();
    if (dest.isEmpty || _checkInDate == null || _checkOutDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(dest.isEmpty
              ? 'Please enter a destination'
              : 'Please select your check-in and check-out dates'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StaySearchResultsScreen(
          query: StaySearchQuery(
            destination: dest,
            checkIn: _checkInDate,
            checkOut: _checkOutDate,
            rooms: _rooms,
            adults: _adults,
            children: _children,
            travellingWithPets: _travellingWithPets,
            lat: _selectedLat,
            lng: _selectedLng,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Stay',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        backgroundColor: AppColors.primary,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFEAE7F2)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Destination Field
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildCircularBadge(Icons.location_on_outlined),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Destination',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                TextField(
                                  controller: _destinationController,
                                  onChanged: _onDestinationChanged,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    filled: false,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    disabledBorder: InputBorder.none,
                                    hintText: 'Enter city or property',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Use current location',
                            onPressed: _detectingLocation ? null : _useCurrentLocation,
                            icon: _detectingLocation
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.my_location, size: 20, color: AppColors.primary),
                          ),
                        ],
                      ),
                      if (_suggestions.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFEAE7F2)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              for (final p in _suggestions)
                                ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.place_outlined,
                                      size: 18, color: AppColors.primary),
                                  title: Text(
                                    p.mainText.isNotEmpty ? p.mainText : p.description,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                  ),
                                  subtitle: p.secondaryText.isNotEmpty
                                      ? Text(p.secondaryText, style: const TextStyle(fontSize: 11))
                                      : null,
                                  onTap: () => _selectSuggestion(p),
                                ),
                            ],
                          ),
                        ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(height: 1, thickness: 1, color: Color(0xFFF0EFF5)),
                      ),

                      // 2. Dates Field (Tappable Range Picker)
                      GestureDetector(
                        onTap: _pickDateRange,
                        behavior: HitTestBehavior.opaque,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildCircularBadge(Icons.calendar_month_outlined),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Dates',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatDateRange(),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(height: 1, thickness: 1, color: Color(0xFFF0EFF5)),
                      ),

                      // 3. Guests Summary Field
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildCircularBadge(Icons.person_outline_rounded),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Guests',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$_rooms ${_rooms == 1 ? 'Room' : 'Rooms'}, $_adults ${_adults == 1 ? 'Adult' : 'Adults'}, $_children ${_children == 1 ? 'Child' : 'Children'}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(height: 1, thickness: 1, color: Color(0xFFF0EFF5)),
                      ),

                      // 4. Steppers for Rooms, Adults, Children's
                      _buildStepperRow(
                        label: 'Rooms',
                        count: _rooms,
                        onDecrement: _rooms > 1
                            ? () => setState(() => _rooms--)
                            : null,
                        onIncrement: () => setState(() => _rooms++),
                      ),
                      const SizedBox(height: 16),
                      _buildStepperRow(
                        label: 'Adults',
                        count: _adults,
                        onDecrement: _adults > 1
                            ? () => setState(() => _adults--)
                            : null,
                        onIncrement: () => setState(() => _adults++),
                      ),
                      const SizedBox(height: 16),
                      _buildStepperRow(
                        label: "Children's",
                        count: _children,
                        onDecrement: _children > 0
                            ? () => setState(() => _children--)
                            : null,
                        onIncrement: () => setState(() => _children++),
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(height: 1, thickness: 1, color: Color(0xFFF0EFF5)),
                      ),

                      // 5. Travelling with Pets Toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Travelling with pets',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Switch(
                            value: _travellingWithPets,
                            activeColor: AppColors.primary,
                            activeTrackColor: AppColors.primary.withValues(alpha: 0.35),
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: Colors.grey.shade300,
                            onChanged: (val) {
                              setState(() => _travellingWithPets = val);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: _showPetsPolicyDialog,
                        child: const Text(
                          'Read more abouts travelling with animals',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Primary Search CTA
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _executeSearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: const Text(
                    'Search',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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

  Widget _buildCircularBadge(IconData icon) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
      ),
      child: Center(
        child: Icon(icon, color: AppColors.primary, size: 21),
      ),
    );
  }

  Widget _buildStepperRow({
    required String label,
    required int count,
    required VoidCallback? onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        Row(
          children: [
            GestureDetector(
              onTap: onDecrement,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: onDecrement != null ? AppColors.primary : Colors.grey.shade300,
                    width: 1.2,
                  ),
                  color: onDecrement != null ? Colors.white : Colors.grey.shade100,
                ),
                child: Center(
                  child: Icon(
                    Icons.remove,
                    size: 16,
                    color: onDecrement != null ? AppColors.primary : Colors.grey.shade400,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 36,
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            GestureDetector(
              onTap: onIncrement,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 1.2),
                  color: Colors.white,
                ),
                child: const Center(
                  child: Icon(Icons.add, size: 16, color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
