import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../services/auth_service.dart';
import '../../../../../services/driver_service.dart';
import '../../../authorization/otp_verification_screen_26.dart';
import '../widgets/driver_profile_sheet_shell.dart';

class PersonalInfoSnapshot {
  const PersonalInfoSnapshot({
    required this.name,
    required this.phone,
    required this.email,
    required this.city,
    required this.statusText,
  });

  final String name;
  final String phone;
  final String email;
  final String city;
  final String statusText;
}

Future<void> showPersonalInfoSheet({
  required BuildContext context,
  required PersonalInfoSnapshot initial,
  required ValueChanged<PersonalInfoSnapshot> onSaved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PersonalInfoSheet(
      initial: initial,
      onSaved: onSaved,
    ),
  );
}

class _PersonalInfoSheet extends StatefulWidget {
  const _PersonalInfoSheet({
    required this.initial,
    required this.onSaved,
  });

  final PersonalInfoSnapshot initial;
  final ValueChanged<PersonalInfoSnapshot> onSaved;

  @override
  State<_PersonalInfoSheet> createState() => _PersonalInfoSheetState();
}

class _PersonalInfoSheetState extends State<_PersonalInfoSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _statusCtrl;

  late String _displayName;
  late String _displayPhone;
  late String _displayEmail;
  late String _displayCity;
  late String _verifiedPhone;
  bool _isPhoneVerified = false;
  bool _isEditing = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _displayName = widget.initial.name;
    _displayPhone = widget.initial.phone;
    _displayEmail = widget.initial.email;
    _displayCity = widget.initial.city;

    final cleanDigits = _displayPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final tenDigits = cleanDigits.length >= 10
        ? cleanDigits.substring(cleanDigits.length - 10)
        : cleanDigits;

    _nameCtrl = TextEditingController(text: _displayName == '-' ? '' : _displayName);
    _phoneCtrl = TextEditingController(text: tenDigits);
    _emailCtrl = TextEditingController(text: _displayEmail == '-' ? '' : _displayEmail);
    _cityCtrl = TextEditingController(text: _displayCity == '-' ? '' : _displayCity);
    _statusCtrl = TextEditingController(text: widget.initial.statusText);

    _verifiedPhone = tenDigits;
    _isPhoneVerified = tenDigits.isNotEmpty;
    _phoneCtrl.addListener(_handlePhoneChanged);
  }

  void _handlePhoneChanged() {
    final current = _phoneCtrl.text.trim();
    if (current != _verifiedPhone) {
      _isPhoneVerified = false;
    } else if (_verifiedPhone.isNotEmpty) {
      _isPhoneVerified = true;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.removeListener(_handlePhoneChanged);
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _cityCtrl.dispose();
    _statusCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final city = _cityCtrl.text.trim();

    if (name.isEmpty || RegExp(r'[0-9]').hasMatch(name)) {
      showDriverSnackBar(context, 'Please enter a valid full name (letters only).');
      return;
    }
    if (phone.isNotEmpty && !RegExp(r'^[0-9]{10}$').hasMatch(phone)) {
      showDriverSnackBar(context, 'Please enter a valid 10-digit phone number.');
      return;
    }
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showDriverSnackBar(
        context,
        'Please enter a valid email address (e.g. name@domain.com).',
      );
      return;
    }
    if (city.isNotEmpty && RegExp(r'[0-9]').hasMatch(city)) {
      showDriverSnackBar(context, 'Operating City / State can only contain letters.');
      return;
    }

    // Require OTP re-verification whenever the driver changes their phone number
    // to one not yet verified during this sheet session.
    final cleanCurrentPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final phoneHasChanged =
        cleanCurrentPhone.isNotEmpty && cleanCurrentPhone != _verifiedPhone;

    if (phoneHasChanged && !_isPhoneVerified) {
      final verified = await _verifyChangedPhone(phone, name);
      if (!verified || !mounted) return;
      _isPhoneVerified = true;
      _verifiedPhone = cleanCurrentPhone;
    }

    setState(() => _isSubmitting = true);
    final res = await DriverService.updatePersonalInfo(
      fullName: name,
      phoneNumber: '+91$phone',
      email: email,
      city: city,
      location: city,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      final updated = PersonalInfoSnapshot(
        name: name,
        phone: '+91$phone',
        email: email,
        city: city,
        statusText: widget.initial.statusText,
      );
      setState(() {
        _displayName = updated.name;
        _displayPhone = updated.phone;
        _displayEmail = updated.email;
        _displayCity = updated.city;
        _isEditing = false;
      });
      widget.onSaved(updated);

      final prefs = await SharedPreferences.getInstance();
      final cd = phone.replaceAll(RegExp(r'[^0-9]'), '');
      await prefs.setString('user_name_$cd', name);
      await prefs.setString('currentUserName', name);
      await prefs.setString('driver_name_$cd', name);
      await prefs.setString('driver_email_$cd', email);
      await prefs.setString('driver_city_$cd', city);
      await prefs.setString('currentPhone', '+91$phone');

      if (!mounted) return;
      showDriverSnackBar(
        context,
        'Personal Information updated successfully! 🎉',
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      );
    } else {
      showDriverSnackBar(
        context,
        res['message']?.toString() ?? 'Failed to update personal information.',
      );
    }
  }

  Future<bool> _verifyChangedPhone(String phone, String name) async {
    setState(() => _isSubmitting = true);
    final formattedPhone = '+91 $phone';
    String otp = '';
    String matchedPhone = formattedPhone;
    bool otpRequested = false;
    try {
      final otpRes = await AuthService.loginInitMobile(phone: formattedPhone);
      if (otpRes['success'] == true) {
        otpRequested = true;
        matchedPhone = otpRes['matchedPhone']?.toString() ?? formattedPhone;
        otp = (otpRes['otp'] ??
                    (otpRes['data'] is Map ? otpRes['data']['otp'] : null))
                ?.toString() ??
            '';
      }
    } catch (_) {}
    if (!mounted) return false;
    setState(() => _isSubmitting = false);

    if (!otpRequested) {
      showDriverSnackBar(
        context,
        'Could not send the verification code. Please try again.',
      );
      return false;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.mark_email_read_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                otp.isNotEmpty
                    ? 'OTP Sent to $matchedPhone: $otp'
                    : 'OTP sent to $matchedPhone',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final verified = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          phoneNumber: matchedPhone,
          expectedOtp: otp,
          isPhoneUpdateFlow: true,
          userName: name,
        ),
      ),
    );
    return verified == true;
  }

  @override
  Widget build(BuildContext context) {
    return ProfileSheetShell(
      icon: Icons.person_rounded,
      title: _isEditing ? 'Edit Personal Information' : 'Personal Information',
      isEditing: _isEditing,
      children: _isEditing
          ? [
              ProfileModalTextField(
                label: 'Full Name',
                controller: _nameCtrl,
                icon: Icons.person_outline_rounded,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s.]')),
                ],
              ),
              ProfileModalTextField(
                label: 'Phone Number',
                controller: _phoneCtrl,
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                prefixText: '+91 ',
                maxLength: 10,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
              ),
              ProfileModalTextField(
                label: 'Email Address',
                controller: _emailCtrl,
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              ProfileModalTextField(
                label: 'Operating City / State',
                controller: _cityCtrl,
                icon: Icons.location_city_rounded,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s,]')),
                ],
              ),
              ProfileModalTextField(
                label: 'Status (Backend-Managed)',
                controller: _statusCtrl,
                icon: Icons.lock_outline_rounded,
                readOnly: true,
              ),
              const SizedBox(height: 18),
              ProfileSheetActionButtons(
                secondaryLabel: 'Cancel',
                primaryLabel: 'Done',
                primaryIcon: Icons.check_rounded,
                isLoading: _isSubmitting,
                onSecondaryPressed:
                    _isSubmitting ? null : () => setState(() => _isEditing = false),
                onPrimaryPressed: _save,
              ),
            ]
          : [
              ProfileModalField(label: 'Full Name', value: _displayName),
              ProfileModalField(label: 'Phone Number', value: _displayPhone),
              ProfileModalField(label: 'Email', value: _displayEmail),
              ProfileModalField(label: 'Status', value: widget.initial.statusText),
              ProfileModalField(label: 'City', value: _displayCity),
              const SizedBox(height: 24),
              ProfileSheetActionButtons(
                secondaryLabel: 'Close',
                primaryLabel: 'Edit',
                primaryIcon: Icons.edit_outlined,
                onSecondaryPressed: () => Navigator.pop(context),
                onPrimaryPressed: () => setState(() => _isEditing = true),
              ),
            ],
    );
  }
}
