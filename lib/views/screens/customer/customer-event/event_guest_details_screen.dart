// Figma: 1:2436 (Fill your detail - event hall)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
import 'event_booking_details_screen.dart';

/// "Fill your detail" (Screen 5) — submits `POST /api/bookings/event`
/// and navigates to Screen 6 (`EventBookingDetailsScreen`).
class EventGuestDetailsScreen extends StatefulWidget {
  final String propertyId;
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

  const EventGuestDetailsScreen({
    super.key,
    required this.propertyId,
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
  bool _submitting = false;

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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final res = await EventApiService.createEventBooking({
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
      });
      if (!mounted) return;
      final bookingId = (res['bookingId'] ?? '').toString();
      if (bookingId.isEmpty) {
        throw Exception('Invalid booking response from server');
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => EventBookingDetailsScreen(bookingId: bookingId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(_firstName, 'First Name *', required: true),
            _field(_lastName, 'Last Name *', required: true),
            _field(_email, 'Email *',
                required: true, keyboard: TextInputType.emailAddress),
            _field(_phone, 'Phone *',
                required: true, keyboard: TextInputType.phone),
            _field(_altPhone, 'Alternate Phone', keyboard: TextInputType.phone),
            _field(_pincode, 'Pincode *',
                required: true, keyboard: TextInputType.number),
            _field(_city, 'City *', required: true),
            _field(_country, 'Country *', required: true),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Save details for future bookings',
                  style: TextStyle(fontSize: 13)),
              value: _saveForFuture,
              onChanged: (v) => setState(() => _saveForFuture = v ?? true),
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: _submitting ? 'Submitting...' : 'Submit Booking Request',
              onPressed: _submitting ? () {} : _submit,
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
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
            : null,
      ),
    );
  }
}
