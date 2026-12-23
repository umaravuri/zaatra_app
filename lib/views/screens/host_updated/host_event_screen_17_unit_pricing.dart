import 'dart:async';
import 'package:flutter/material.dart';
import '../../../services/host_api_service.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/utils/host_validators.dart';
import '../../../models/host_updated_property_draft_model.dart';
import 'widgets/host_form_widgets.dart';
import 'host_event_screen_18_rate_plans.dart';

/// event unit name, photography areas, cuisine, facilities,
/// time slots and pricing.
/// Figma: frame 1228744516 (node 1:2567)
class HostEventScreen17UnitPricing extends StatefulWidget {
  final HostUpdatedPropertyDraft draft;
  final Map<String, dynamic> eventData;

  const HostEventScreen17UnitPricing({
    super.key,
    required this.draft,
    required this.eventData,
  });

  @override
  State<HostEventScreen17UnitPricing> createState() => _HostEventScreen17UnitPricingState();
}

class _HostEventScreen17UnitPricingState extends State<HostEventScreen17UnitPricing> {
  Map<String,dynamic>? _quote;
  Timer? _timer;
  int _generation = 0;
  bool _quoteFailed = false;
  final _vegCount = TextEditingController(text:'0');
  final _nonVegCount = TextEditingController(text:'0');

  List<String> get _photographyAreas => (widget.eventData['eventOptions']?['photographyAreas'] as List?)?.cast<String>() ?? const [];
  List<String> get _cuisines => (widget.eventData['eventOptions']?['cuisines'] as List?)?.cast<String>() ?? const [];
  List<String> get _facilities => (widget.eventData['eventOptions']?['equipmentAmenities'] as List?)?.cast<String>() ?? const [];

  final _nameController = TextEditingController();
  final _slot1Controller = TextEditingController(text: '06:00 AM to 01:00 PM');
  final _slot2Controller = TextEditingController(text: '04:00 PM to 11:00 PM');
  TimeOfDay _slot1Start = const TimeOfDay(hour: 6, minute: 0);
  TimeOfDay _slot1End = const TimeOfDay(hour: 13, minute: 0);
  TimeOfDay _slot2Start = const TimeOfDay(hour: 16, minute: 0);
  TimeOfDay _slot2End = const TimeOfDay(hour: 23, minute: 0);

  String _format12h(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final min = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '${hour.toString().padLeft(2, '0')}:$min $period';
  }

  Future<void> _pickSlotTime(TimeOfDay initial, ValueChanged<TimeOfDay> onPicked) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() => onPicked(picked));
    }
  }
  final _priceController = TextEditingController();
  final _vegPlateController = TextEditingController();
  final _nonVegPlateController = TextEditingController();
  final _couponController = TextEditingController();

  final Set<String> _photographyOutdoor = {};
  final Set<String> _unitFacilities = {};
  String _cuisine = '';
  bool _twentyFourHours = false;
  String _coupon = '';
  String? _couponError;
  bool _applyingCoupon = false;

  String? get _appliedCoupon {
    if (_quote == null) return null;
    final applied = _quote!['couponApplied'] == true ||
        (_quote!['couponDiscount'] is num && _quote!['couponDiscount'] > 0);
    if (!applied) return null;
    final code = _quote!['couponCode']?.toString().trim() ?? '';
    return code.isNotEmpty ? code : (_coupon.isNotEmpty ? _coupon : null);
  }

  List<TextEditingController> get _inputs =>
      [_priceController, _vegPlateController, _nonVegPlateController, _vegCount, _nonVegCount];

  @override
  void initState() {
    super.initState();
    for (final input in _inputs) { input.addListener(_requestQuote); }
    // Pre-fill the unit name when editing or when only one hall type was entered.
    final venueType = widget.eventData['venueType']?.toString() ?? '';
    _nameController.text = widget.eventData['unitName']?.toString() ?? venueType;
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final input in _inputs) { input.removeListener(_requestQuote); }
    _vegCount.dispose();
    _nonVegCount.dispose();
    _nameController.dispose();
    _slot1Controller.dispose();
    _slot2Controller.dispose();
    _priceController.dispose();
    _vegPlateController.dispose();
    _nonVegPlateController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  void _requestQuote({bool immediate = false}) {
    final generation = ++_generation;
    _timer?.cancel();
    setState(() {
      if (_coupon.isEmpty) _quote = null;
      _quoteFailed = false;
    });
    num? price(TextEditingController c) => c.text.trim().isEmpty ? 0 : num.tryParse(c.text.trim().replaceAll(',', ''));
    final rent = price(_priceController);
    final veg = price(_vegPlateController);
    final nonVeg = price(_nonVegPlateController);
    final vegCount = int.tryParse(_vegCount.text);
    final nonVegCount = int.tryParse(_nonVegCount.text);
    if (rent == null || !rent.isFinite || rent <= 0 || veg == null || !veg.isFinite || veg < 0 ||
        nonVeg == null || !nonVeg.isFinite || nonVeg < 0 || vegCount == null || vegCount < 0 || nonVegCount == null || nonVegCount < 0) {
      setState(() => _applyingCoupon = false);
      return;
    }
    final activeCoupon = _coupon;
    final inputs = {
      if (widget.draft.propertyId.isNotEmpty) 'propertyId': widget.draft.propertyId,
      if (widget.draft.propertyType.isNotEmpty) 'propertyType': widget.draft.propertyType,
      'eventHallRent': rent,
      'perPlateVeg': veg,
      'perPlateNonVeg': nonVeg,
      'vegPlates': vegCount,
      'nonVegPlates': nonVegCount,
      'currency': 'INR',
      'couponCode': activeCoupon,
    };

    Future<void> run() async {
      try {
        final quote = await HostApiService.calculateEventPricing(inputs);
        if (!mounted || generation != _generation) return;
        setState(() {
          _quote = quote;
          _applyingCoupon = false;
          if (activeCoupon.isNotEmpty && quote['couponApplied'] == true) {
            _couponError = null;
          }
        });
      } catch (e) {
        if (!mounted || generation != _generation) return;
        final msg = e is StateError
            ? e.message
            : e.toString().replaceFirst('Exception: ', '');
        if (activeCoupon.isNotEmpty) {
          setState(() {
            _coupon = '';
            _couponError = msg;
            _applyingCoupon = false;
          });
          try {
            final fallback = await HostApiService.calculateEventPricing({
              ...inputs,
              'couponCode': '',
            });
            if (mounted && generation == _generation) {
              setState(() => _quote = fallback);
            }
          } catch (_) {
            if (mounted && generation == _generation) {
              setState(() => _quoteFailed = true);
            }
          }
        } else {
          setState(() {
            _applyingCoupon = false;
            _quoteFailed = true;
          });
        }
      }
    }

    if (immediate) {
      run();
    } else {
      _timer = Timer(const Duration(milliseconds: 350), run);
    }
  }

  void _applyCoupon() {
    final code = _couponController.text.trim();
    if (code.isEmpty) {
      _clearCoupon();
      return;
    }
    setState(() {
      _coupon = code;
      _couponError = null;
      _applyingCoupon = true;
    });
    _requestQuote(immediate: true);
  }

  void _clearCoupon() {
    _couponController.clear();
    setState(() {
      _coupon = '';
      _couponError = null;
      _applyingCoupon = false;
    });
    _requestQuote(immediate: true);
  }

  void _onContinue() async {
    final error = HostValidators.required(_nameController.text, 'Unit name') ??
        (_cuisine.isEmpty ? 'Select the type of cuisine' : null) ??
        ((!_twentyFourHours &&
                _slot1Controller.text.trim().isEmpty &&
                _slot2Controller.text.trim().isEmpty)
            ? 'Enter at least one time slot, or choose 24 Hours'
            : null) ??
        HostValidators.amount(_priceController.text, 'Price per event');
    if (error != null) {
      showHostError(context, error);
      return;
    }

    if (_quote == null) return showHostError(context,'Enter valid prices and plate counts and wait for the event quote.');
    final eventData = {
      ...widget.eventData,
      'eventPricing': _quote,
      'standardRatePlans': _quote!['standardRatePlans'],
      'unitName': _nameController.text.trim(),
      'photographyAreas': _photographyOutdoor.toList(),
      'cuisine': _cuisine,
      'unitFacilities': _unitFacilities.toList(),
      'timeSlots': {
        'slot1': _slot1Controller.text.trim(),
        'slot2': _slot2Controller.text.trim(),
        'twentyFourHours': _twentyFourHours,
      },
      'basePrice': _priceController.text.replaceAll(',', '').trim(),
      'vegPlatePrice': _vegPlateController.text.trim(),
      'nonVegPlatePrice': _nonVegPlateController.text.trim(),
      'commissionPercent': _quote!['commissionPercent'],
      'couponCode': _appliedCoupon ?? '',
    };

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostEventScreen18RatePlans(draft: widget.draft, eventData: eventData),
      ),
    );
    if (result is HostUpdatedPropertyDraft && mounted) Navigator.pop(context, result);
  }

  Widget _timePickerBox({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F6F9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE5E5EC)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF757585))),
                    const SizedBox(height: 2),
                    Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              const Icon(Icons.access_time_rounded, size: 18, color: Color(0xFF5E42C2)),
            ],
          ),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 4),
        child: Text(
          text,
          style: TextStyle(fontSize: 13, color: const Color(0xFF6E6E82)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return HostFormPage(
      title: 'Unit details',
      onContinue: _onContinue,
      children: [
        const HostQuestion('What is the name of this unit', topSpace: 6),
        HostTextField(controller: _nameController, hint: 'Main Hall 1', onChanged: (_) => setState(() {})),
        const SizedBox(height: 6),
        Text(
          'This is the name guests will see on your property page. Choose a name that most accurately describes this unit.',
          style: TextStyle(fontSize: 12, color: const Color(0xFF6E6E82)),
        ),

        HostMultiChoice(
          question: 'Does the venue provide an outdoor area for photography?',
          options: _photographyAreas,
          selected: _photographyOutdoor,
          onChanged: () => setState(() {}),
        ),
        HostSingleChoice(
          question: 'What type of cuisines are served?',
          options: _cuisines,
          selected: _cuisine,
          onChanged: (v) => setState(() => _cuisine = v),
        ),
        HostMultiChoice(
          question: 'What can guests use at this unit?',
          options: _facilities,
          selected: _unitFacilities,
          onChanged: () => setState(() {}),
        ),

        const HostQuestion('What are your check in and check out time'),
        _label('Slot 1'),
        Row(
          children: [
            Expanded(
              child: _timePickerBox(
                label: 'Check-in',
                value: _format12h(_slot1Start),
                onTap: () => _pickSlotTime(_slot1Start, (t) {
                  _slot1Start = t;
                  _slot1Controller.text = '${_format12h(_slot1Start)} to ${_format12h(_slot1End)}';
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _timePickerBox(
                label: 'Check-out',
                value: _format12h(_slot1End),
                onTap: () => _pickSlotTime(_slot1End, (t) {
                  _slot1End = t;
                  _slot1Controller.text = '${_format12h(_slot1Start)} to ${_format12h(_slot1End)}';
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _label('Slot 2'),
        Row(
          children: [
            Expanded(
              child: _timePickerBox(
                label: 'Check-in',
                value: _format12h(_slot2Start),
                onTap: () => _pickSlotTime(_slot2Start, (t) {
                  _slot2Start = t;
                  _slot2Controller.text = '${_format12h(_slot2Start)} to ${_format12h(_slot2End)}';
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _timePickerBox(
                label: 'Check-out',
                value: _format12h(_slot2End),
                onTap: () => _pickSlotTime(_slot2End, (t) {
                  _slot2End = t;
                  _slot2Controller.text = '${_format12h(_slot2Start)} to ${_format12h(_slot2End)}';
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        HostCheckRow(
          title: '24 Hours',
          checked: _twentyFourHours,
          onTap: () => setState(() => _twentyFourHours = !_twentyFourHours),
        ),

        const HostQuestion('How much do you want to charge per event / per function & per plate'),
        _label('Price per event (including taxes, commission and charges)'),
        HostTextField(
          controller: _priceController,
          hint: '₹ 2,00,000',
          numeric: true,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Veg plate'),
                  HostTextField(controller: _vegPlateController, hint: '₹800', numeric: true),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Non-veg plate'),
                  HostTextField(controller: _nonVegPlateController, hint: '₹1500', numeric: true),
                ],
              ),
            ),
          ],
        ),

        _label('Veg plates for this quote'),
        HostTextField(controller:_vegCount, hint:'0',numeric:true),
        _label('Non-veg plates for this quote'),
        HostTextField(controller:_nonVegCount,hint:'0',numeric:true),
        if (_quoteFailed) TextButton(onPressed:_requestQuote,child:const Text('Retry event quote')),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F3FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _quote == null ? 'Zaatra commission' : 'Zaatra commission ${_quote!['commissionPercent']}%',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              for (final t in const [
                '24/7 helps in your language',
                'Save time with automatically confirmed booking',
                'We promote your place on google and social media platform',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle, size: 16, color: Color(0xFF2ECC71)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(t, style: TextStyle(fontSize: 12.5))),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                _quote == null ? 'Enter pricing to calculate earnings' : 'Your earnings: ${_quote!['formattedNetEarnings'] ?? _quote!['netEarnings']}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),

        const HostQuestion('Apply Admin Coupon Code'),
        Row(
          children: [
            Expanded(
              child: HostTextField(
                controller: _couponController,
                hint: 'Enter Coupon Code (optional)',
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _applyingCoupon ? null : _applyCoupon,
                child: Text(_applyingCoupon ? '...' : 'Apply'),
              ),
            ),
            if (_coupon.isNotEmpty || _appliedCoupon != null) ...[
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Clear coupon',
                icon: const Icon(Icons.close, size: 20),
                onPressed: _clearCoupon,
              ),
            ],
          ],
        ),
        if (_couponError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _couponError!,
              style: const TextStyle(fontSize: 12.5, color: Colors.redAccent),
            ),
          ),
        if (_appliedCoupon != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Coupon "$_appliedCoupon" applied'
              '${_quote?['defaultCommissionPercent'] != null ? ' (reduced from ${_quote!['defaultCommissionPercent']}% to ${_quote!['commissionPercent']}%)' : ''}',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF2E7D32)),
            ),
          ),
      ],
    );
  }
}

