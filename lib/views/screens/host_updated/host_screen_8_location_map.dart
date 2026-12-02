import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/host_updated_property_draft_model.dart';
import '../../../services/google_maps_service.dart';
import '../../../services/host_api_service.dart';
import '../../../core/utils/host_validators.dart';
import '../../widgets/location_autocomplete_picker_modal.dart';
import 'widgets/host_components.dart';
import 'widgets/host_location_map_webview.dart';
import 'host_screen_9_channel_manager.dart';

/// Figma: frame 1228744503 (node 1:1041)
class HostScreen8LocationMap extends StatefulWidget {
  final HostUpdatedPropertyDraft draft;

  const HostScreen8LocationMap({
    super.key,
    required this.draft,
  });

  @override
  State<HostScreen8LocationMap> createState() => _HostScreen8LocationMapState();
}

class _HostScreen8LocationMapState extends State<HostScreen8LocationMap> {
  late HostUpdatedPropertyDraft _draft;
  late TextEditingController _locationController;
  late TextEditingController _hNoController;
  late TextEditingController _streetController;
  late TextEditingController _cityController;
  late TextEditingController _postalCodeController;
  String _selectedCountry = 'INDIA';
  bool _updateAddressWithPin = true;
  bool _isSaving = false;
  double _lat = 17.4486;
  double _lng = 78.3908;

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _locationController = TextEditingController(text: _draft.locationInput);
    _hNoController = TextEditingController(text: _draft.hNo);
    _streetController = TextEditingController(text: _draft.street);
    _cityController = TextEditingController(text: _draft.city);
    _postalCodeController = TextEditingController(text: _draft.postalCode);
    _selectedCountry = 'INDIA';
    _updateAddressWithPin = _draft.updateAddressWithPin;
    _lat = _draft.latitude;
    _lng = _draft.longitude;
  }

  @override
  void dispose() {
    _locationController.dispose();
    _hNoController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  Future<void> _openLocationPicker() async {
    final picked = await LocationAutocompletePickerModal.show(
      context,
      title: 'Search Property Location',
      initialQuery: _locationController.text.trim(),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _locationController.text = picked.formattedAddress.isNotEmpty
          ? picked.formattedAddress
          : picked.name;
      _lat = picked.latitude;
      _lng = picked.longitude;
    });
    _autofillAddressFromFormatted(picked.formattedAddress, picked.name);
  }

  Future<void> _onMapPinMoved(double lat, double lng) async {
    setState(() {
      _lat = lat;
      _lng = lng;
    });
    if (!_updateAddressWithPin) return;

    final point = await GoogleMapsService.reverseGeocode(lat, lng);
    if (point == null || !mounted) return;

    setState(() {
      _locationController.text = point.formattedAddress.isNotEmpty
          ? point.formattedAddress
          : point.name;
    });
    _autofillAddressFromFormatted(point.formattedAddress, point.name);
  }

  void _autofillAddressFromFormatted(String formattedAddress, String fallbackName) {
    final raw = formattedAddress.isNotEmpty ? formattedAddress : fallbackName;
    if (raw.trim().isEmpty) return;

    final pinMatch = RegExp(r'\b(\d{6})\b').firstMatch(raw);
    if (pinMatch != null) {
      _postalCodeController.text = pinMatch.group(1)!;
    }

    final parts = raw
        .split(',')
        .map((e) => e.trim())
        .where((e) =>
            e.isNotEmpty &&
            e.toLowerCase() != 'india' &&
            !RegExp(r'^\d{6}$').hasMatch(e))
        .map((e) => e.replaceAll(RegExp(r'\s*\b\d{6}\b'), '').trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (parts.isEmpty) return;
    if (parts.length == 1) {
      _streetController.text = parts[0];
      return;
    }
    if (parts.length == 2) {
      _streetController.text = parts[0];
      _cityController.text = parts[1];
      return;
    }

    // Typical Google formatted address: [H.No/Building, Street/Colony, ..., City, State]
    _hNoController.text = parts.first;
    _streetController.text = parts[1];
    // Second-to-last is usually City (before State), or last if no State suffix
    _cityController.text = parts.length >= 4 ? parts[parts.length - 2] : parts.last;
  }

  void _onContinue() async {
    if (_isSaving) return;
    final error = HostValidators.required(_streetController.text, 'Street name') ??
        HostValidators.required(_cityController.text, 'City') ??
        HostValidators.postalCode(_postalCodeController.text);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSaving = true);

    final updated = _draft.copyWith(
      locationInput: _locationController.text.trim(),
      hNo: _hNoController.text.trim(),
      street: _streetController.text.trim(),
      city: _cityController.text.trim(),
      postalCode: _postalCodeController.text.trim(),
      country: _selectedCountry,
      updateAddressWithPin: _updateAddressWithPin,
      latitude: _lat,
      longitude: _lng,
    );

    final res = await HostApiService.saveWizardStep(
      step: 5,
      propertyId: updated.propertyId,
      hostPhone: updated.hostPhone,
      payload: {
        'location': updated.locationInput,
        'latitude': updated.latitude,
        'longitude': updated.longitude,
        'flatNo': updated.hNo,
        'street': updated.street,
        'city': updated.city,
        'postalCode': updated.postalCode,
        'country': updated.country,
      },
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'Could not save location details. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostScreen9ChannelManager(draft: updated),
      ),
    );

    if (result != null && result is HostUpdatedPropertyDraft && mounted) {
      setState(() {
        _draft = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const HostBackgroundGraphic(),
            Column(
          children: [
            HostTopBar(
              title: 'Where is your property?',
              onBack: () => Navigator.pop(context, _draft),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    _buildFieldLabel('Enter your location'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _locationController,
                      hintText: 'Enter your location',
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF757585), size: 20),
                      readOnly: true,
                      onTap: _openLocationPicker,
                    ),
                    const SizedBox(height: 16),
                    _buildFieldLabel('Select on google maps'),
                    const SizedBox(height: 8),
                    _buildMapSelector(),
                    const SizedBox(height: 16),
                    _buildFieldLabel('H. No/ Flat No'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _hNoController,
                      hintText: 'Enter Here',
                    ),
                    const SizedBox(height: 16),
                    _buildFieldLabel('Street Name/ Colony'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _streetController,
                      hintText: 'Select type',
                    ),
                    const SizedBox(height: 16),
                    _buildFieldLabel('City'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _cityController,
                      hintText: 'Enter Location',
                    ),
                    const SizedBox(height: 16),
                    _buildFieldLabel('Postal / Zip Code'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _postalCodeController,
                      hintText: 'Enter 6-digit postal code',
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildFieldLabel('Country'),
                    const SizedBox(height: 8),
                    _buildReadOnlyCountry(),
                    const SizedBox(height: 16),
                    _buildPinSyncCheckbox(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: HostBottomButton(
                text: 'Continue',
                onPressed: _onContinue,
              ),
            ),
          ],
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF1E1E24),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    Widget? prefixIcon,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    VoidCallback? onTap,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E4ED)),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
        maxLength: maxLength,
        inputFormatters: inputFormatters,
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: const Color(0xFF1E1E24),
        ),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          prefixIcon: prefixIcon,
          hintText: hintText,
          hintStyle: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFFA0A0B2),
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildReadOnlyCountry() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E4ED)),
      ),
      child: Text(
        'India',
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF1E1E24),
        ),
      ),
    );
  }

  Widget _buildPinSyncCheckbox() {
    return InkWell(
      onTap: () {
        setState(() {
          _updateAddressWithPin = !_updateAddressWithPin;
        });
      },
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: _updateAddressWithPin ? const Color(0xFF2E7D32) : Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: _updateAddressWithPin ? const Color(0xFF2E7D32) : const Color(0xFFA0A0B2),
                  width: 1.5,
                ),
              ),
              child: _updateAddressWithPin
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Update the address when moving the pin on the google map',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF555566),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapSelector() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E4ED)),
        ),
        child: HostLocationMapWebView(
          latitude: _lat,
          longitude: _lng,
          onPinMoved: _onMapPinMoved,
        ),
      ),
    );
  }
}

class _StylizedMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()..color = const Color(0xFFF1F5ED);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), backgroundPaint);

    final greenParkPaint = Paint()..color = const Color(0xFFD4E7C5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.25, 10, size.width * 0.3, 70),
        const Radius.circular(8),
      ),
      greenParkPaint,
    );

    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final roadBorderPaint = Paint()
      ..color = const Color(0xFFD9D9D9)
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Road 1: diagonal
    final path1 = Path()
      ..moveTo(0, size.height * 0.7)
      ..lineTo(size.width * 0.45, size.height * 0.5)
      ..lineTo(size.width * 0.6, 0);

    canvas.drawPath(path1, roadBorderPaint);
    canvas.drawPath(path1, roadPaint);

    // Road 2: vertical cross
    final path2 = Path()
      ..moveTo(size.width * 0.55, size.height)
      ..lineTo(size.width * 0.52, 0);

    canvas.drawPath(path2, roadBorderPaint);
    canvas.drawPath(path2, roadPaint);

    // Road 3: horizontal
    final path3 = Path()
      ..moveTo(0, size.height * 0.75)
      ..lineTo(size.width, size.height * 0.65);

    canvas.drawPath(path3, roadBorderPaint);
    canvas.drawPath(path3, roadPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

