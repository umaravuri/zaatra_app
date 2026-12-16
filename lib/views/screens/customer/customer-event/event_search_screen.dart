// Figma: 1:1156 (Event Halls search)
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../models/place_location_model.dart';
import '../../../../services/event_api_service.dart';
import '../../../../services/google_maps_service.dart';
import '../../../widgets/custom_button.dart';
import 'event_search_results_screen.dart';

/// "Event Halls" search form: location (Google Places + city chips), date,
/// event type and guest count.
class EventSearchScreen extends StatefulWidget {
  const EventSearchScreen({super.key});

  @override
  State<EventSearchScreen> createState() => _EventSearchScreenState();
}

class _EventSearchScreenState extends State<EventSearchScreen> {
  EventSearchMeta? _meta;
  bool _loading = true;
  String? _error;

  int? _cityIndex = 0;
  String? _eventType;
  final _locationCtrl = TextEditingController();
  final _guests = TextEditingController(text: '300');
  DateTime _date = DateTime.now().add(const Duration(days: 7));

  Timer? _debounce;
  List<PlaceAutocompletePrediction> _suggestions = [];
  double? _selectedLat;
  double? _selectedLng;
  bool _detectingLocation = false;

  @override
  void initState() {
    super.initState();
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final meta = await EventApiService.getSearchMeta();
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _loading = false;
        if (meta.cities.isNotEmpty && _locationCtrl.text.isEmpty) {
          _cityIndex = 0;
          _locationCtrl.text = meta.cities.first;
        }
        if (meta.eventTypes.isNotEmpty && _eventType == null) {
          _eventType = meta.eventTypes.first;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _locationCtrl.dispose();
    _guests.dispose();
    super.dispose();
  }

  void _onLocationChanged(String value) {
    _selectedLat = null;
    _selectedLng = null;
    final cities = _meta?.cities ?? const <String>[];
    final idx = cities.indexWhere(
      (c) => c.toLowerCase() == value.trim().toLowerCase(),
    );
    setState(() {
      _cityIndex = idx >= 0 ? idx : null;
    });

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
      _locationCtrl.text = p.mainText.isNotEmpty ? p.mainText : p.description;
      _suggestions = [];
      _cityIndex = null;
    });
    final details = await GoogleMapsService.getPlaceDetails(p.placeId);
    if (!mounted || details == null) return;
    setState(() {
      _selectedLat = details.latitude;
      _selectedLng = details.longitude;
      if (details.formattedAddress.isNotEmpty) {
        _locationCtrl.text = details.formattedAddress;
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
        _locationCtrl.text = loc.formattedAddress.isNotEmpty
            ? loc.formattedAddress
            : '${loc.latitude}, ${loc.longitude}';
        _suggestions = [];
        _cityIndex = null;
      });
    } finally {
      if (mounted) setState(() => _detectingLocation = false);
    }
  }

  String get _dateLabel =>
      '${_date.day.toString().padLeft(2, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.year}';

  String get _apiDate =>
      '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  int get _parsedGuests {
    final digits = _guests.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 300;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 12),
                              CustomButton(
                                text: 'Retry',
                                onPressed: _loadMeta,
                              ),
                            ],
                          ),
                        ),
                      )
                    : _buildForm(),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final cities = _meta?.cities ?? const <String>[];
    final eventTypes = _meta?.eventTypes ?? const <String>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        _locationCard(),
        if (_suggestions.isNotEmpty) _suggestionsList(),
        const SizedBox(height: 12),
        _radioGrid(cities),
        const SizedBox(height: 20),
        const Text('Select date',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        InkWell(
          onTap: _pickDate,
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: _boxDecoration(),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 20, color: AppColors.textSecondary),
                Container(
                    width: 1,
                    height: 24,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: AppColors.border),
                Expanded(
                    child: Text(_dateLabel, style: const TextStyle(fontSize: 13))),
                const Icon(Icons.keyboard_arrow_down_rounded),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text('Event Type',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        Wrap(
          runSpacing: 10,
          children: [
            for (final t in eventTypes)
              SizedBox(
                width: t.toLowerCase().contains('other') ? 300 : 126,
                child: _radio(
                  label: t,
                  selected: _eventType == t,
                  onTap: () => setState(() => _eventType = t),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        const Text('No of guest',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: _boxDecoration(),
          child: TextField(
            controller: _guests,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Enter number of guests',
            ),
          ),
        ),
        const SizedBox(height: 20),
        CustomButton(
          text: 'Search',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EventSearchResultsScreen(
                  location: _locationCtrl.text.trim(),
                  date: _apiDate,
                  eventType: _eventType,
                  guests: _parsedGuests,
                  lat: _selectedLat,
                  lng: _selectedLng,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding:
          EdgeInsets.fromLTRB(8, MediaQuery.of(context).padding.top + 8, 8, 22),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 18),
            onPressed: () => Navigator.maybePop(context),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: 48),
              child: Text('Event Halls',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: _boxDecoration(),
      child: Row(
        children: [
          const Icon(Icons.location_on, color: Color(0xFFE8590C), size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Event Location',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                TextField(
                  controller: _locationCtrl,
                  onChanged: _onLocationChanged,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600),
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintText: 'Type city or venue area...',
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
                : const Icon(Icons.my_location,
                    size: 20, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _suggestionsList() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      decoration: _boxDecoration(),
      child: Column(
        children: [
          for (final p in _suggestions)
            ListTile(
              dense: true,
              leading: const Icon(Icons.place_outlined,
                  size: 18, color: AppColors.primary),
              title: Text(p.mainText.isNotEmpty ? p.mainText : p.description,
                  style: const TextStyle(fontSize: 13)),
              subtitle: p.secondaryText.isNotEmpty
                  ? Text(p.secondaryText, style: const TextStyle(fontSize: 11))
                  : null,
              onTap: () => _selectSuggestion(p),
            ),
        ],
      ),
    );
  }

  Widget _radioGrid(List<String> cities) {
    return Wrap(
      runSpacing: 14,
      children: [
        for (var i = 0; i < cities.length; i++)
          SizedBox(
            width: 120,
            child: _radio(
              label: cities[i],
              selected: _cityIndex == i,
              onTap: () => setState(() {
                _cityIndex = i;
                _locationCtrl.text = cities[i];
                _suggestions = [];
                _selectedLat = null;
                _selectedLng = null;
              }),
            ),
          ),
      ],
    );
  }

  Widget _radio({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            size: 19,
            color: selected ? AppColors.primary : AppColors.textPrimary,
          ),
          const SizedBox(width: 8),
          Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  BoxDecoration _boxDecoration() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEFEDF6)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      );
}
