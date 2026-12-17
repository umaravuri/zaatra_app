// Figma: 1:2436 (Fill your detail - event hall)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../widgets/custom_button.dart';
import 'event_booking_details_screen.dart';

/// "Fill your detail" (Screen 5) — collects customer details and navigates
/// to Booking Details (`EventBookingDetailsScreen`) on Continue.
class EventGuestDetailsScreen extends StatefulWidget {
  final String propertyId;
  final String propertyName;
  final String propertyImage;
  final String propertyAddress;
  final double rating;
  final int reviewCount;
  final String unitId;
  final String hallName;
  final String eventType;
  final String eventDate;
  final String slotType;
  final String startTime;
  final String endTime;
  final int guests;
  final bool decorationIncluded;
  final bool djSoundIncluded;
  final int acRoomsCount;
  final int deluxeRoomsCount;
  final double baseHallRent;
  final double taxesAndCharges;

  const EventGuestDetailsScreen({
    super.key,
    required this.propertyId,
    this.propertyName = 'Event Venue',
    this.propertyImage = '',
    this.propertyAddress = '',
    this.rating = 0,
    this.reviewCount = 0,
    required this.unitId,
    required this.hallName,
    required this.eventType,
    required this.eventDate,
    required this.slotType,
    required this.startTime,
    required this.endTime,
    required this.guests,
    this.decorationIncluded = false,
    this.djSoundIncluded = false,
    this.acRoomsCount = 0,
    this.deluxeRoomsCount = 0,
    this.baseHallRent = 0,
    this.taxesAndCharges = 0,
  });

  @override
  State<EventGuestDetailsScreen> createState() =>
      _EventGuestDetailsScreenState();
}

class _EventGuestDetailsScreenState extends State<EventGuestDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _altPhone = TextEditingController();
  final _pincode = TextEditingController();
  final _city = TextEditingController();
  final _country = TextEditingController(text: 'India');
  bool _saveForFuture = true;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final savedRes = await CustomerStayService.getSavedDetails();
    final phone = await AuthService.getCurrentUserPhone();
    final name = await AuthService.getUserName(
      phone: phone.isNotEmpty ? phone : null,
      defaultFallback: '',
    );
    final user = await AuthService.getCurrentUser();
    if (!mounted) return;

    void fill(TextEditingController c, String? v) {
      if (c.text.trim().isEmpty && v != null && v.trim().isNotEmpty) {
        c.text = v.trim();
      }
    }

    setState(() {
      if (savedRes.ok && savedRes.data != null) {
        final s = savedRes.data!;
        fill(_firstName, s.fullName);
        fill(_lastName, s.lastName);
        fill(_email, s.email);
        fill(_phone, s.phone);
        fill(_pincode, s.pincode);
        fill(_city, s.city);
        fill(_country, s.country);
      }
      fill(_firstName, name.isNotEmpty ? name : user?['name']?.toString());
      fill(_phone, phone.isNotEmpty ? phone : user?['phone']?.toString());
      fill(_email, user?['email']?.toString());
    });
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _altPhone.dispose();
    _pincode.dispose();
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  void _continueToDetails() {
    if (!_formKey.currentState!.validate()) return;
    final payload = <String, dynamic>{
      'propertyId': widget.propertyId,
      'unitId': widget.unitId,
      'eventType': widget.eventType,
      'eventDate': widget.eventDate,
      'slotType': widget.slotType,
      'startTime': widget.startTime,
      'endTime': widget.endTime,
      'guests': widget.guests,
      'vegPlates': widget.guests,
      'nonVegPlates': 0,
      'decorationIncluded': widget.decorationIncluded,
      'djSoundIncluded': widget.djSoundIncluded,
      'acRoomsCount': widget.acRoomsCount,
      'deluxeRoomsCount': widget.deluxeRoomsCount,
      'customerDetails': {
        'firstName': _firstName.text.trim(),
        'lastName': _lastName.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'alternatePhone': _altPhone.text.trim(),
        'pincode': _pincode.text.trim(),
        'city': _city.text.trim(),
        'country': _country.text.trim(),
        'purpose': 'events',
        'saveForFuture': _saveForFuture,
      },
    };
    final draft = <String, dynamic>{
      'payload': payload,
      'propertyId': widget.propertyId,
      'propertyName': widget.propertyName,
      'propertyImage': widget.propertyImage,
      'propertyAddress': widget.propertyAddress,
      'rating': widget.rating,
      'reviewCount': widget.reviewCount,
      'hallName': widget.hallName,
      'eventType': widget.eventType,
      'eventDate': widget.eventDate,
      'timeWindow': '${widget.startTime} - ${widget.endTime}',
      'guests': widget.guests,
      'decorationIncluded': widget.decorationIncluded,
      'djSoundIncluded': widget.djSoundIncluded,
      'acRoomsCount': widget.acRoomsCount,
      'deluxeRoomsCount': widget.deluxeRoomsCount,
      'baseHallRent': widget.baseHallRent,
      'taxesAndCharges': widget.taxesAndCharges,
    };
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventBookingDetailsScreen(bookingDraft: draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Fill Your Details',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(_firstName, 'First Name *', required: true),
            _field(_lastName, 'Last Name'),
            _field(_email, 'Email',
                keyboard: TextInputType.emailAddress, email: true),
            _field(_phone, 'Phone *',
                required: true, phone: true, keyboard: TextInputType.phone),
            _field(_altPhone, 'Alternate Phone',
                phone: true, keyboard: TextInputType.phone),
            _field(_pincode, 'Pincode', keyboard: TextInputType.number),
            _field(_city, 'City'),
            _field(_country, 'Country'),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Save details for future bookings',
                  style: TextStyle(fontSize: 13)),
              value: _saveForFuture,
              onChanged: (v) => setState(() => _saveForFuture = v ?? true),
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Continue',
              onPressed: _continueToDetails,
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool required = false,
    bool email = false,
    bool phone = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    final formatters = <TextInputFormatter>[
      if (email) FilteringTextInputFormatter.deny(RegExp(r'\s')),
      if (phone) ...[
        FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
        LengthLimitingTextInputFormatter(15),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboard,
        inputFormatters: formatters,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        validator: (v) {
          final text = (v ?? '').trim();
          if (required && text.isEmpty) return 'Required';
          if (email &&
              text.isNotEmpty &&
              !RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                  .hasMatch(text)) {
            return 'Enter a valid email';
          }
          if (phone && text.isNotEmpty) {
            final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
            final isValid = RegExp(r'^[6-9]\d{9}$').hasMatch(digits) ||
                RegExp(r'^91[6-9]\d{9}$').hasMatch(digits);
            if (!isValid) {
              return 'Enter a valid 10-digit phone number';
            }
          }
          return null;
        },
      ),
    );
  }
}
