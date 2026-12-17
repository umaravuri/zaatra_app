// Figma: 1:2506 (Fill your detail - stay), 1:2436 (Fill your detail - event hall)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay/stay_booking_session.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'booking_details_screen_49.dart';
import 'stay_booking_summary_screen.dart';

/// "Fill your detail" - guest information before the booking summary.
/// Prefilled from `GET /auth/customer/saved-details` when available.
class StayGuestDetailsScreen extends StatefulWidget {
  /// Stay booking session. Null in the event-hall flow, which supplies its
  /// own [nextBuilder] and carries no stay data.
  final StayBookingSession? session;

  /// Screen to open on Continue. Defaults to the stay booking summary.
  final WidgetBuilder? nextBuilder;
  const StayGuestDetailsScreen({super.key, this.session, this.nextBuilder});

  @override
  State<StayGuestDetailsScreen> createState() => _StayGuestDetailsScreenState();
}

class _StayGuestDetailsScreenState extends State<StayGuestDetailsScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  final _city = TextEditingController();
  final _country = TextEditingController();

  bool _saveForFuture = false;
  String _purpose = 'Leisure';
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final g = widget.session?.guest;
    if (g != null) {
      _first.text = g.firstName;
      _last.text = g.lastName;
      _email.text = g.email;
      _phone.text = g.phone;
      _pin.text = g.pincode;
      _city.text = g.city;
      _country.text = g.country;
      _saveForFuture = g.saveForFutureBooking;
      _purpose = g.purpose.isEmpty ? 'Leisure' : '${g.purpose[0].toUpperCase()}${g.purpose.substring(1)}';
    }
    _prefill();
  }

  Future<void> _prefill() async {
    final res = await CustomerStayService.getSavedDetails();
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
      if (res.ok && res.data != null) {
        final s = res.data!;
        fill(_first, s.fullName);
        fill(_last, s.lastName);
        fill(_email, s.email);
        fill(_phone, s.phone);
        fill(_pin, s.pincode);
        fill(_city, s.city);
        fill(_country, s.country);
      }
      fill(_first, name.isNotEmpty ? name : user?['name']?.toString());
      fill(_phone, phone.isNotEmpty ? phone : user?['phone']?.toString());
      fill(_email, user?['email']?.toString());
    });
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _phone, _pin, _city, _country]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _err(TextEditingController c, {bool required = false, bool email = false}) {
    if (!_submitted) return null;
    final v = c.text.trim();
    if (required && v.isEmpty) return 'Required';
    if (email && v.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email';
    }
    return null;
  }

  void _next() {
    setState(() => _submitted = true);
    final ok = _first.text.trim().isNotEmpty &&
        _phone.text.trim().isNotEmpty &&
        _err(_email, email: true) == null;
    if (!ok) return;

    final session = widget.session;
    final guest = StayGuestInput(
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      pincode: _pin.text.trim(),
      city: _city.text.trim(),
      country: _country.text.trim(),
      purpose: _purpose.toLowerCase(),
      saveForFutureBooking: _saveForFuture,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: widget.nextBuilder ??
            (_) => CustomerBookingDetailsScreen(session: session!.copyWith(guest: guest)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: bookingAppBar(context, 'Fill your detail'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          BookingField(
              label: 'First name',
              hint: 'Enter first name',
              controller: _first,
              errorText: _err(_first, required: true)),
          BookingField(label: 'Last name', hint: 'Enter last name', controller: _last),
          BookingField(
              label: 'Email ID',
              hint: 'name@example.com',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              errorText: _err(_email, email: true)),
          BookingField(
              label: 'Phone Number',
              hint: '+91 000 - 000 - 0000',
              controller: _phone,
              keyboardType: TextInputType.phone,
              errorText: _err(_phone, required: true)),
          BookingField(
              label: 'Pin / postal code',
              hint: 'Enter pin code',
              controller: _pin,
              keyboardType: TextInputType.number),
          BookingField(label: 'City', hint: 'Enter city', controller: _city),
          BookingField(label: 'Country / region', hint: 'Enter country or region', controller: _country),
          Row(
            children: [
              Checkbox(
                value: _saveForFuture,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _saveForFuture = v ?? false),
              ),
              const Text('Save for future bookings',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final p in const ['Leisure', 'Business', 'Events'])
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _purpose = p),
                    child: Row(
                      children: [
                        Icon(
                          _purpose == p ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                          size: 20,
                          color: _purpose == p ? AppColors.primary : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(p, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 28),
          CustomButton(text: 'Continue', onPressed: _next),
        ],
      ),
    );
  }
}
