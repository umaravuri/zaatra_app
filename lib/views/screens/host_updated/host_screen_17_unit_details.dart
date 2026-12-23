import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/host_updated_property_draft_model.dart';
import '../../../services/host_api_service.dart';

import 'widgets/host_components.dart';
import 'widgets/host_form_widgets.dart' show showHostError;
import 'widgets/host_form_widgets.dart';
import 'host_screen_18_upload_photos.dart';

Future<bool> _saveRoomDetails(String propertyId, Map<String, dynamic> fields) async {
  final response = await HostApiService.saveWizardStep(step: 15, propertyId: propertyId, payload: fields);
  return response['success'] == true && response['offlineDraft'] != true;
}

/// Figma: frame 1228744490 (node 1:277)
/// Figma: frame 1228744513 (node 1:1745)
class HostScreen17UnitDetails extends StatefulWidget {
  final HostUpdatedPropertyDraft draft;
  final int? editIndex;
  final bool managingListing;
  final Future<bool> Function(String, Map<String, dynamic>) saveRoomDetails;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) loadQuote;
  final Map<String, dynamic>? currentUnit;
  final int stepPart;

  const HostScreen17UnitDetails({
    super.key,
    required this.draft,
    this.currentUnit,
    this.editIndex,
    this.managingListing = false,
    this.saveRoomDetails = _saveRoomDetails,
    this.loadQuote = HostApiService.calculateStayPricing,
    this.stepPart = 1,
  });

  @override
  State<HostScreen17UnitDetails> createState() => _HostScreen17UnitDetailsState();
}

class _HostScreen17UnitDetailsState extends State<HostScreen17UnitDetails> {
  late HostUpdatedPropertyDraft _draft;

  // 1. Booking Mode
  String _bookingAcceptMode = 'instant'; // 'instant' or 'review'

  // 2. Room Count
  late TextEditingController _roomsCountController;

  // 3. Bed Counters
  int _singleBeds = 0;
  int _doubleBeds = 1;
  int _largeBeds = 0;
  int _extraLargeBeds = 1;

  // 4. Room Size
  late TextEditingController _roomSizeController;
  String _roomSizeUnit = 'Sqm';

  // 5. Smoking
  bool _smokingAllowed = true;

  // 6. Bathroom
  bool _bathroomPrivate = true;
  final Set<String> _selectedBathroomItems = {
    'Toilet Paper',
    'Shower',
    'Toilet',
    'Hair dryer',
    'Towels',
  };

  // 7. Parking
  String _parkingAvailability = 'free'; // 'free', 'paid', 'no'

  // 8. Amenities
  final Set<String> _selectedAmenities = {
    'Flat - screen TV',
    'Air Conditionality',
    'Linen',
    'Desk',
    'Ward rode or closet',
  };
  final Set<String> _selectedOutdoor = {'Balcony'};
  final Set<String> _selectedFoodDrink = {'Electric kettle', 'Tea / coffee maker'};

  // 9. Room Name
  String _roomName = 'Double room';

  // 10. Check-in / Check-out Times
  String _checkInFrom = '12:00';
  String _checkInUntil = '12:00';
  String _checkOutFrom = '00:00';
  String _checkOutUntil = '10:00';

  // 11. Pricing
  late TextEditingController _priceController;
  final bool _helpInLanguage = true;
  final bool _autoConfirmedBooking = true;
  final bool _promoteGoogleSocial = true;

  // 12. Rate Plans & Policies
  bool _freeCancellation24h = true;
  bool _freeCancellationBefore18 = true;
  bool _childrenStayFree = true;
  bool _nonRefundableGuestsCannotCancel = true;
  bool _nonRefundableDiscount10 = true;

  // 13. Rules & Safety
  late TextEditingController _propertyRulesController;
  late TextEditingController _safetySecurityController;
  final TextEditingController _cancellationPolicyController = TextEditingController();
  final TextEditingController _childRatesController = TextEditingController();
  final TextEditingController _couponController = TextEditingController();
  final TextEditingController _singleBedCtrl = TextEditingController(text: '0');
  final TextEditingController _doubleBedCtrl = TextEditingController(text: '0');
  final TextEditingController _largeBedCtrl = TextEditingController(text: '0');
  final TextEditingController _extraLargeBedCtrl = TextEditingController(text: '0');

  bool _editingRatePlan = false;
  bool _editingCancellationPolicy = false;
  bool _editingChildRates = false;
  final Map<int, TextEditingController> _occupancyRateControllers = {};

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    // Restore values when editing an existing unit; otherwise start empty.
    final unit = widget.currentUnit ?? const <String, dynamic>{};
    _roomsCountController = TextEditingController(text: unit['roomsCount']?.toString() ?? '');
    _roomSizeController = TextEditingController(text: '25');
    _priceController = TextEditingController(text: unit['pricePerNight']?.toString() ?? '');
    _propertyRulesController = TextEditingController(text: unit['rules']?.toString() ?? '');
    _safetySecurityController = TextEditingController(text: unit['safety']?.toString() ?? '');
    _singleBedCtrl.text = '$_singleBeds';
    _doubleBedCtrl.text = '$_doubleBeds';
    _largeBedCtrl.text = '$_largeBeds';
    _extraLargeBedCtrl.text = '$_extraLargeBeds';
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _roomsCountController.dispose();
    _roomSizeController.dispose();
    _priceController.dispose();
    _propertyRulesController.dispose();
    _safetySecurityController.dispose();
    _cancellationPolicyController.dispose();
    _childRatesController.dispose();
    _couponController.dispose();
    _singleBedCtrl.dispose();
    _doubleBedCtrl.dispose();
    _largeBedCtrl.dispose();
    _extraLargeBedCtrl.dispose();
    for (final c in _occupancyRateControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  double get _basePrice => double.tryParse(_priceController.text.replaceAll(',', '')) ?? 0.0;
  int get _maxGuests => _singleBeds + 2 * (_doubleBeds + _largeBeds + _extraLargeBeds);
  int _quoteGeneration = 0;
  String _coupon = '';
  String? _couponError;
  bool _applyingCoupon = false;
  Timer? _debounce;
  (double, int, String)? _requested;
  Map<String, dynamic>? _quote;
  bool _quoteFailed = false;

  void _updateQuote({bool immediate = false}) {
    final inputs = (_basePrice, _maxGuests, _coupon);
    if (_requested == inputs) return;
    final generation = ++_quoteGeneration;
    _requested = inputs;
    _debounce?.cancel();
    if (inputs.$3.isEmpty) {
      _quote = null;
    }
    _quoteFailed = false;
    if (!_basePrice.isFinite || _basePrice <= 0 || _maxGuests <= 0) return;

    Future<void> run() async {
      try {
        final result = await widget.loadQuote({
          if (_draft.propertyId.isNotEmpty) 'propertyId': _draft.propertyId,
          if (_draft.propertyType.isNotEmpty) 'propertyType': _draft.propertyType,
          'basePrice': inputs.$1,
          'currency': 'INR',
          'couponCode': inputs.$3,
          'maxGuests': inputs.$2,
        });
        if (!mounted || generation != _quoteGeneration) return;
        setState(() {
          _quote = result;
          _applyingCoupon = false;
          if (inputs.$3.isNotEmpty && result['couponApplied'] == true) {
            _couponError = null;
          }
        });
      } catch (e) {
        if (!mounted || generation != _quoteGeneration) return;
        final msg = e is StateError
            ? e.message
            : e.toString().replaceFirst('Exception: ', '');
        if (inputs.$3.isNotEmpty) {
          // Coupon failed (404/422): show message and keep default commission quote active.
          setState(() {
            _coupon = '';
            _couponError = msg;
            _applyingCoupon = false;
            _requested = (inputs.$1, inputs.$2, '');
          });
          try {
            final fallback = await widget.loadQuote({
              if (_draft.propertyId.isNotEmpty) 'propertyId': _draft.propertyId,
              if (_draft.propertyType.isNotEmpty) 'propertyType': _draft.propertyType,
              'basePrice': inputs.$1,
              'currency': 'INR',
              'couponCode': '',
              'maxGuests': inputs.$2,
            });
            if (mounted && generation == _quoteGeneration) {
              setState(() => _quote = fallback);
            }
          } catch (_) {
            if (mounted && generation == _quoteGeneration) {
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
      _debounce = Timer(const Duration(milliseconds: 350), run);
    }
  }

  void _applyCoupon() {
    final code = _couponController.text.trim();
    if (code.isEmpty) {
      _clearCoupon();
      return;
    }
    if (!_basePrice.isFinite || _basePrice <= 0 || _maxGuests <= 0) {
      setState(() => _couponError = 'Enter a valid price and bed count first.');
      return;
    }
    setState(() {
      _coupon = code;
      _couponError = null;
      _applyingCoupon = true;
      _requested = null;
    });
    _updateQuote(immediate: true);
  }

  void _clearCoupon() {
    _couponController.clear();
    setState(() {
      _coupon = '';
      _couponError = null;
      _applyingCoupon = false;
      _requested = null;
    });
    _updateQuote(immediate: true);
  }

  bool _savingStep = false;

  void _onNext() async {
    if (_savingStep) return;
    if (widget.stepPart == 1) {
      final rooms = int.tryParse(_roomsCountController.text.trim());
      if (rooms == null || rooms <= 0) {
        showHostError(context, 'Enter a valid number of rooms.');
        return;
      }
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => HostScreen17UnitDetails(
            draft: _draft,
            currentUnit: widget.currentUnit,
            editIndex: widget.editIndex,
            managingListing: widget.managingListing,
            saveRoomDetails: widget.saveRoomDetails,
            loadQuote: widget.loadQuote,
            stepPart: 2,
          ),
        ),
      );
      if (result != null && mounted) {
        Navigator.pop(context, result);
      }
      return;
    }
    final rooms = int.tryParse(_roomsCountController.text.trim());
    if (_requested != (_basePrice, _maxGuests, _coupon) || _quote == null || rooms == null || rooms <= 0 || _draft.propertyId.isEmpty) {
      showHostError(context, 'Save the property draft, enter a positive room count and confirm pricing.');
      return;
    }
    final unitType = widget.currentUnit?['unitType'];
    if (unitType is! String || unitType.isEmpty) {
      showHostError(context, 'Select a room type before continuing.');
      return;
    }
    final unitData = <String, dynamic>{
      'propertyId': _draft.propertyId, 'listingPurpose': 'stay', 'unitType': unitType,
      'roomName': _roomName, 'roomsCount': rooms,
      'bookingAcceptance': _bookingAcceptMode == 'instant' ? 'instant' : 'review_request',
      'beds': {'singleBedCount': _singleBeds, 'doubleBedCount': _doubleBeds,
        'kingBedCount': _largeBeds, 'extraLargeDoubleBedCount': _extraLargeBeds, 'moreBedOptions': ''},
      'roomSize': _roomSizeController.text.trim(), 'roomSizeUnit': _roomSizeUnit,
      'isSmokingAllowed': _smokingAllowed,
      'bathroomDetails': {'isPrivate': _bathroomPrivate, 'items': _selectedBathroomItems.toList()},
      'parking': _parkingAvailability,
      'roomAmenities': {'general': _selectedAmenities.toList(), 'outdoorViews': _selectedOutdoor.toList(), 'foodDrink': _selectedFoodDrink.toList()},
      'timings': {'checkInFrom': _checkInFrom, 'checkInUntil': _checkInUntil, 'checkOutFrom': _checkOutFrom, 'checkOutUntil': _checkOutUntil},
      'pricing': {
        'basePrice': _basePrice,
        'currency': 'INR',
        'couponCode': _quote?['couponApplied'] == true
            ? (_quote?['couponCode']?.toString() ?? '')
            : '',
        if (_occupancyRateControllers.isNotEmpty)
          'customOccupancyRates': [
            for (final e in _occupancyRateControllers.entries)
              if (num.tryParse(e.value.text.replaceAll(',', '').trim()) != null)
                {
                  'guests': e.key,
                  'price': num.parse(e.value.text.replaceAll(',', '').trim()),
                },
          ],
      },
      'cancellationPolicy': {
        'cancelWithin24hFeeWaived': _freeCancellation24h,
        'cancelFreeBefore18hArrival': _freeCancellationBefore18,
        if (_cancellationPolicyController.text.trim().isNotEmpty)
          'customText': _cancellationPolicyController.text.trim(),
      },
      'childRates': {
        'childrenStayFree': _childrenStayFree,
        if (_childRatesController.text.trim().isNotEmpty)
          'customText': _childRatesController.text.trim(),
      },
      'nonRefundableRatePlan': {'enabled': _nonRefundableGuestsCannotCancel, 'discountPercent': _nonRefundableDiscount10 ? 10 : 0},
      'propertyRules': _propertyRulesController.text.trim(), 'safetySecurity': _safetySecurityController.text.trim(),
    };

    if (!widget.managingListing) {
      setState(() => _savingStep = true);
      try {
        final saved = await widget.saveRoomDetails(_draft.propertyId, {
          'bookingAcceptance': unitData['bookingAcceptance'],
          'roomsCount': rooms,
          'roomSize': '${unitData['roomSize']} $_roomSizeUnit',
          'beds': unitData['beds'],
        });
        if (!mounted) return;
        if (!saved) {
          showHostError(context, 'Room details could not be saved. Check your Host session and retry.');
          return;
        }
      } catch (_) {
        if (mounted) showHostError(context, 'Could not save room details. Please retry.');
        return;
      } finally {
        if (mounted) setState(() => _savingStep = false);
      }

    }
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostScreen18UploadPhotos(
          draft: _draft,
          unitData: unitData,
          draftSummary: {
            'unitType': unitType, 'roomName': _roomName, 'roomsCount': rooms,
            'basePrice': _basePrice, 'guests': _maxGuests,
            'beds': _singleBeds + _doubleBeds + _largeBeds + _extraLargeBeds,
          },
          editIndex: widget.editIndex,
        ),
      ),
    );

    if (result != null && result is HostUpdatedPropertyDraft && mounted) {
      Navigator.pop(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    _updateQuote();
    return AbsorbPointer(absorbing: _savingStep, child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const HostBackgroundGraphic(),
            Column(
          children: [
            HostTopBar(
              title: '',
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.stepPart == 1) ...[
                    // 1. How you accept booking
                    _buildSectionTitle('How you accept booking?'),
                    const SizedBox(height: 10),
                    _buildRadioRow(
                      selected: _bookingAcceptMode == 'instant',
                      title: 'Instant Bookings (bookings are instantly confirmed)',
                      onTap: () => setState(() => _bookingAcceptMode = 'instant'),
                    ),
                    const SizedBox(height: 8),
                    _buildRadioRow(
                      selected: _bookingAcceptMode == 'review',
                      title: 'Review every request (you review the every request)',
                      onTap: () => setState(() => _bookingAcceptMode = 'review'),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 2. How many rooms
                    _buildSectionTitle('How many rooms of this type do you have?'),
                    const SizedBox(height: 8),
                    _buildSimpleTextField(controller: _roomsCountController, hint: '-', isNumeric: true),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 3. Which beds are available
                    _buildSectionTitle('Which beds are available in this room?'),
                    const SizedBox(height: 10),
                    _buildRadioRow(selected: true, title: 'Yes', onTap: () {}),
                    const SizedBox(height: 12),
                    _buildBedStepper(
                      title: 'Single bed',
                      subtitle: '90 - 130 cm wide',
                      count: _singleBeds,
                      controller: _singleBedCtrl,
                      onDec: () => setState(() {
                        _singleBeds = (_singleBeds > 0) ? _singleBeds - 1 : 0;
                        _singleBedCtrl.text = '$_singleBeds';
                      }),
                      onInc: () => setState(() {
                        _singleBeds++;
                        _singleBedCtrl.text = '$_singleBeds';
                      }),
                      onTyped: (v) => setState(() => _singleBeds = v),
                    ),
                    _buildBedStepper(
                      title: 'Double bed',
                      subtitle: '131 - 150 cm wide',
                      count: _doubleBeds,
                      controller: _doubleBedCtrl,
                      onDec: () => setState(() {
                        _doubleBeds = (_doubleBeds > 0) ? _doubleBeds - 1 : 0;
                        _doubleBedCtrl.text = '$_doubleBeds';
                      }),
                      onInc: () => setState(() {
                        _doubleBeds++;
                        _doubleBedCtrl.text = '$_doubleBeds';
                      }),
                      onTyped: (v) => setState(() => _doubleBeds = v),
                    ),
                    _buildBedStepper(
                      title: 'Large Bed (king size)',
                      subtitle: '151 - 180 cm wide',
                      count: _largeBeds,
                      controller: _largeBedCtrl,
                      onDec: () => setState(() {
                        _largeBeds = (_largeBeds > 0) ? _largeBeds - 1 : 0;
                        _largeBedCtrl.text = '$_largeBeds';
                      }),
                      onInc: () => setState(() {
                        _largeBeds++;
                        _largeBedCtrl.text = '$_largeBeds';
                      }),
                      onTyped: (v) => setState(() => _largeBeds = v),
                    ),
                    _buildBedStepper(
                      title: 'Extra - large double bed',
                      subtitle: '(super - large) size • 181 - 210 cm',
                      count: _extraLargeBeds,
                      controller: _extraLargeBedCtrl,
                      onDec: () => setState(() {
                        _extraLargeBeds = (_extraLargeBeds > 0) ? _extraLargeBeds - 1 : 0;
                        _extraLargeBedCtrl.text = '$_extraLargeBeds';
                      }),
                      onInc: () => setState(() {
                        _extraLargeBeds++;
                        _extraLargeBedCtrl.text = '$_extraLargeBeds';
                      }),
                      onTyped: (v) => setState(() => _extraLargeBeds = v),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 4. Room size
                    _buildSectionTitle('How big is this room?'),
                    const SizedBox(height: 4),
                    Text('Room size - (optional)', style: TextStyle(fontSize: 12, color: const Color(0xFF757585))),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: _buildSimpleTextField(controller: _roomSizeController, hint: '25', isNumeric: true),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE5E4ED)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _roomSizeUnit,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF757585)),
                                style: TextStyle(fontSize: 14, color: const Color(0xFF1E1E24)),
                                items: const [
                                  DropdownMenuItem(value: 'Sqm', child: Text('Sqm')),
                                  DropdownMenuItem(value: 'Sqft', child: Text('Sqft')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _roomSizeUnit = v);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 5. Smoking allowed
                    _buildSectionTitle('Is smoking allowed in this room?'),
                    const SizedBox(height: 10),
                    _buildRadioRow(selected: _smokingAllowed == true, title: 'Yes', onTap: () => setState(() => _smokingAllowed = true)),
                    const SizedBox(height: 8),
                    _buildRadioRow(selected: _smokingAllowed == false, title: 'NO', onTap: () => setState(() => _smokingAllowed = false)),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 6. Bathroom details
                    _buildSectionTitle('Bathroom Details'),
                    const SizedBox(height: 6),
                    Text('Is the bathroom private?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 10),
                    _buildRadioRow(selected: _bathroomPrivate == true, title: 'Yes', onTap: () => setState(() => _bathroomPrivate = true)),
                    const SizedBox(height: 8),
                    _buildRadioRow(selected: _bathroomPrivate == false, title: 'NO , it is shared', onTap: () => setState(() => _bathroomPrivate = false)),
                    const SizedBox(height: 16),
                    Text('Which bathroom items are available in this room?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 10),
                    ...['Toilet Paper', 'Shower', 'Toilet', 'Hair dryer', 'Bath', 'Free toilets', 'Bidet', 'Slippers', 'Spa bath'].map(
                      (item) => _buildCheckboxTile(
                        title: item,
                        checked: _selectedBathroomItems.contains(item),
                        onToggle: () {
                          setState(() {
                            if (_selectedBathroomItems.contains(item)) {
                              _selectedBathroomItems.remove(item);
                            } else {
                              _selectedBathroomItems.add(item);
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 7. Parking
                    _buildSectionTitle('Is Parking available to guests?'),
                    const SizedBox(height: 10),
                    _buildRadioRow(selected: _parkingAvailability == 'free', title: 'Yes , free', onTap: () => setState(() => _parkingAvailability = 'free')),
                    const SizedBox(height: 8),
                    _buildRadioRow(selected: _parkingAvailability == 'paid', title: 'Yes , paid', onTap: () => setState(() => _parkingAvailability = 'paid')),
                    const SizedBox(height: 8),
                    _buildRadioRow(selected: _parkingAvailability == 'no', title: 'NO', onTap: () => setState(() => _parkingAvailability = 'no')),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 8. Amenities
                    _buildSectionTitle('What can guest use in this room?'),
                    const SizedBox(height: 4),
                    Text('Generate Amenities', style: TextStyle(fontSize: 13, color: const Color(0xFF757585))),
                    const SizedBox(height: 10),
                    ...[
                      'Cloth rack',
                      'Flat - screen TV',
                      'Air Conditionality',
                      'Linen',
                      'Desk',
                      'Wake - up service',
                      'Towels',
                      'Ward rode or closet',
                      'Heating',
                      'Fan',
                      'Safety deposit box',
                      'Towels / sheets (extra fee)',
                      'Entire unit located on ground floor',
                    ].map(
                      (a) => _buildCheckboxTile(
                        title: a,
                        checked: _selectedAmenities.contains(a),
                        onToggle: () {
                          setState(() {
                            if (_selectedAmenities.contains(a)) {
                              _selectedAmenities.remove(a);
                            } else {
                              _selectedAmenities.add(a);
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Outdoor and views', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ...['Balcony', 'Terrace', 'View'].map(
                      (o) => _buildCheckboxTile(
                        title: o,
                        checked: _selectedOutdoor.contains(o),
                        onToggle: () {
                          setState(() {
                            if (_selectedOutdoor.contains(o)) {
                              _selectedOutdoor.remove(o);
                            } else {
                              _selectedOutdoor.add(o);
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Food and drink', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ...['Electric kettle', 'Tea / coffee maker', 'Dining Area', 'Dining Table', 'Microwave'].map(
                      (f) => _buildCheckboxTile(
                        title: f,
                        checked: _selectedFoodDrink.contains(f),
                        onToggle: () {
                          setState(() {
                            if (_selectedFoodDrink.contains(f)) {
                              _selectedFoodDrink.remove(f);
                            } else {
                              _selectedFoodDrink.add(f);
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 9. Room Name
                    ],
                    if (widget.stepPart == 2) ...[
                    _buildSectionTitle('What is the name of this room?'),
                    const SizedBox(height: 4),
                    Text(
                      'This is the name guest will see on your property page. Choose a name that most accurately describes a room.',
                      style: TextStyle(fontSize: 13, color: const Color(0xFF555566), height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Text('Room Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E4ED)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _roomName,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF757585)),
                          style: TextStyle(fontSize: 14, color: const Color(0xFF1E1E24)),
                          items: const [
                            DropdownMenuItem(value: 'Double room', child: Text('Double room')),
                            DropdownMenuItem(value: 'Deluxe Suite', child: Text('Deluxe Suite')),
                            DropdownMenuItem(value: 'King Studio', child: Text('King Studio')),
                            DropdownMenuItem(value: 'Family Villa Room', child: Text('Family Villa Room')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _roomName = v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 10. Check-in Check-out times
                    _buildSectionTitle('What are your check-in checkout times?'),
                    const SizedBox(height: 12),
                    Text('Check-in', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: _buildTimeDropdown('From', _checkInFrom, (v) => setState(() => _checkInFrom = v))),
                        const SizedBox(width: 14),
                        Expanded(child: _buildTimeDropdown('Until', _checkInUntil, (v) => setState(() => _checkInUntil = v))),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text('Check-Out', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: _buildTimeDropdown('From', _checkOutFrom, (v) => setState(() => _checkOutFrom = v))),
                        const SizedBox(width: 14),
                        Expanded(child: _buildTimeDropdown('Until', _checkOutUntil, (v) => setState(() => _checkOutUntil = v))),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 11. Pricing & Commission
                    _buildSectionTitle('How much do you want to charge per night?'),
                    const SizedBox(height: 10),
                    Text('Price guest pay', style: TextStyle(fontSize: 12, color: const Color(0xFF757585))),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE5E4ED)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Text('INR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_drop_down, size: 20, color: Color(0xFF757585)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFFE5E4ED)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _priceController,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setState(() {}),
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                    decoration: const InputDecoration(border: InputBorder.none),
                                  ),
                                ),
                                const Icon(Icons.edit, size: 18, color: Color(0xFF757585)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('including taxes, commission and charges', style: TextStyle(fontSize: 12, color: const Color(0xFF757585))),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _couponController,
                            decoration: InputDecoration(
                              labelText: 'Apply Admin Coupon Code (optional)',
                              suffixIcon: (_coupon.isNotEmpty || _couponController.text.isNotEmpty)
                                  ? IconButton(
                                      icon: const Icon(Icons.close, size: 18),
                                      onPressed: _clearCoupon,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _applyingCoupon ? null : _applyCoupon,
                            child: Text(_applyingCoupon ? '...' : 'Apply'),
                          ),
                        ),
                      ],
                    ),
                    if (_couponError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _couponError!,
                        style: const TextStyle(fontSize: 12, color: Colors.redAccent),
                      ),
                    ],
                    if (_quote != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Zaatra commission: ${_quote!['commissionPercent']}%',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      if (_quote!['couponApplied'] == true) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Coupon "${_quote!['couponCode']}" applied'
                          '${_quote!['defaultCommissionPercent'] != null ? ' (reduced from ${_quote!['defaultCommissionPercent']}% to ${_quote!['commissionPercent']}%)' : ''}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF2E7D32)),
                        ),
                      ],
                    ],
                    if (_quoteFailed)
                      TextButton(onPressed: () => setState(() => _requested = null), child: const Text('Retry pricing')),
                    if (_basePrice > 0 && _maxGuests > 0 && _quote == null && !_quoteFailed)
                      const LinearProgressIndicator(),
                    _buildCheckFeature('24/7 helps in your language', _helpInLanguage),
                    _buildCheckFeature('Save time with automatically confirmed booking', _autoConfirmedBooking),
                    _buildCheckFeature('We promote your place on google and social media platform', _promoteGoogleSocial),
                    const SizedBox(height: 12),
                    if (_quote != null) Text(
                      'Your earnings: ${_quote!['formattedNetEarnings'] ?? _quote!['netEarnings']}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF2E7D32)),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 12. Standard rate plan
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Standard rate plan'),
                        IconButton(
                          icon: Icon(
                            _editingRatePlan ? Icons.check : Icons.edit,
                            size: 18,
                            color: const Color(0xFF5E42C2),
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () {
                            final rows = (_quote?['ratePlanByOccupancy'] as List?)
                                    ?.where((r) => (num.tryParse('${r['guests'] ?? 0}') ?? 0) <= 4)
                                    .toList() ??
                                [
                                  for (final g in [4, 3, 2, 1])
                                    {'guests': g, 'price': _basePrice.round()},
                                ];
                            for (final r in rows) {
                              final g = (r['guests'] as num?)?.toInt() ?? 0;
                              if (g > 0 && !_occupancyRateControllers.containsKey(g)) {
                                _occupancyRateControllers[g] = TextEditingController(text: '');
                              }
                            }
                            setState(() => _editingRatePlan = !_editingRatePlan);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Price per group', style: TextStyle(fontSize: 13, color: const Color(0xFF757585))),
                    const SizedBox(height: 8),
                    ...() {
                      final rawRows = (_quote?['ratePlanByOccupancy'] as List?)
                              ?.where((r) => (num.tryParse('${r['guests'] ?? 0}') ?? 0) <= 4)
                              .toList() ??
                          [
                            for (final g in [4, 3, 2, 1])
                              {'guests': g, 'price': _basePrice.round()},
                          ];
                      return rawRows.map((row) {
                        final g = (row['guests'] as num?)?.toInt() ?? 0;
                        if (_editingRatePlan && g > 0) {
                          final ctrl = _occupancyRateControllers.putIfAbsent(
                            g,
                            () => TextEditingController(text: ''),
                          );
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Guests: $g', style: const TextStyle(fontSize: 13, color: Color(0xFF555566))),
                                SizedBox(
                                  width: 110,
                                  child: TextField(
                                    controller: ctrl,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                    decoration: InputDecoration(
                                      prefixText: 'INR ',
                                      hintText: '-',
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        final customVal = _occupancyRateControllers[g]?.text.trim();
                        final displayPrice = (customVal != null && customVal.isNotEmpty)
                            ? 'INR $customVal'
                            : '-';
                        return _buildRatePlanRow('Guests: $g', displayPrice);
                      });
                    }(),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 13. Cancellation policy
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Cancellation Policy'),
                        IconButton(
                          icon: Icon(
                            _editingCancellationPolicy ? Icons.check : Icons.edit,
                            size: 18,
                            color: const Color(0xFF5E42C2),
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _editingCancellationPolicy = !_editingCancellationPolicy),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildCheckboxTile(
                      title: 'Guest who cancel within 24 hour will have their cancellation fee waived',
                      checked: _freeCancellation24h,
                      onToggle: () => setState(() => _freeCancellation24h = !_freeCancellation24h),
                    ),
                    _buildCheckboxTile(
                      title: 'Guests can cancel their booking for free before 18:00 on the day of arrival. The guests will be charged cost of the first night if they cancel after this.',
                      checked: _freeCancellationBefore18,
                      onToggle: () => setState(() => _freeCancellationBefore18 = !_freeCancellationBefore18),
                    ),
                    if (_editingCancellationPolicy || _cancellationPolicyController.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildSimpleTextField(
                        controller: _cancellationPolicyController,
                        hint: 'Enter custom cancellation policy',
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Child rates for families'),
                        IconButton(
                          icon: Icon(
                            _editingChildRates ? Icons.check : Icons.edit,
                            size: 18,
                            color: const Color(0xFF5E42C2),
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _editingChildRates = !_editingChildRates),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildCheckboxTile(
                      title: 'Children stay for free',
                      checked: _childrenStayFree,
                      onToggle: () => setState(() => _childrenStayFree = !_childrenStayFree),
                    ),
                    if (_editingChildRates || _childRatesController.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildSimpleTextField(
                        controller: _childRatesController,
                        hint: 'Enter custom child rates for families',
                      ),
                    ],
                    const SizedBox(height: 16),
                    _buildSectionTitle('Non - refundable rate plan'),
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: Color(0xFF757585)),
                        SizedBox(width: 6),
                        Text('Price and cancellation policy', style: TextStyle(fontSize: 12, color: Color(0xFF757585))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildCheckboxTile(
                      title: 'Guests cannot cancel their bookings for free at any time.',
                      checked: _nonRefundableGuestsCannotCancel,
                      onToggle: () => setState(() => _nonRefundableGuestsCannotCancel = !_nonRefundableGuestsCannotCancel),
                    ),
                    _buildCheckboxTile(
                      title: 'Guests will pay 10% less than the standard rate for a non refundable rate.',
                      checked: _nonRefundableDiscount10,
                      onToggle: () => setState(() => _nonRefundableDiscount10 = !_nonRefundableDiscount10),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFEEEEF2)),

                    // 14. Property rules & Safety
                    _buildSectionTitle('Property rules'),
                    const SizedBox(height: 8),
                    _buildSimpleTextField(controller: _propertyRulesController, hint: 'Stay about property rules'),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Safety Security'),
                    const SizedBox(height: 8),
                    _buildSimpleTextField(controller: _safetySecurityController, hint: 'Stay about Safety & security'),
                    const SizedBox(height: 80),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: HostBottomButton(
                text: 'Next',
                onPressed: _savingStep ? null : _onNext,
              ),
            ),
          ],
        ),
          ],
        ),
      ),
    ));
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF1E1E24),
      ),
    );
  }

  Widget _buildRadioRow({
    required bool selected,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? const Color(0xFF5E42C2) : const Color(0xFFA0A0B2),
                  width: selected ? 5.5 : 1.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF424252),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBedStepper({
    required String title,
    required String subtitle,
    required int count,
    required TextEditingController controller,
    required VoidCallback onDec,
    required VoidCallback onInc,
    required ValueChanged<int> onTyped,
  }) {
    final hasCount = count > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: hasCount ? const Color(0xFF5E42C2) : const Color(0xFFA0A0B2),
                      width: hasCount ? 5.5 : 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1E1E24),
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: const Color(0xFF757585),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5E4ED)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 16),
                  onPressed: onDec,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  padding: EdgeInsets.zero,
                ),
                SizedBox(
                  width: 56,
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 4),
                    ),
                    onChanged: (v) => onTyped(int.tryParse(v) ?? 0),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 16),
                  onPressed: onInc,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckboxTile({
    required String title,
    required bool checked,
    required VoidCallback onToggle,
  }) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: checked ? const Color(0xFF5E42C2) : const Color(0xFFE8E5F3),
                borderRadius: BorderRadius.circular(4),
              ),
              child: checked ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 13, color: const Color(0xFF424252), height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckFeature(String title, bool checked) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: const Color(0xFF5E42C2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(Icons.check, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title, style: TextStyle(fontSize: 12, color: const Color(0xFF555566))),
          ),
        ],
      ),
    );
  }

  TimeOfDay _parseTime(String raw) {
    final parts = raw.split(':');
    if (parts.length >= 2) {
      final h = int.tryParse(parts[0].trim()) ?? 12;
      final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
    }
    return const TimeOfDay(hour: 12, minute: 0);
  }

  String _format12h(String raw) {
    final t = _parseTime(raw);
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final min = t.minute.toString().padLeft(2, '0');
    final period = t.hour < 12 ? 'AM' : 'PM';
    return '${h12.toString().padLeft(2, '0')}:$min $period';
  }

  Widget _buildTimeDropdown(String label, String value, ValueChanged<String> onChanged) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        FocusManager.instance.primaryFocus?.unfocus();
        final picked = await showTimePicker(
          context: context,
          initialTime: _parseTime(value),
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false),
            child: child!,
          ),
        );
        if (!mounted) return;
        FocusManager.instance.primaryFocus?.unfocus();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          FocusManager.instance.primaryFocus?.unfocus();
        });
        if (picked != null) {
          final hh = picked.hour.toString().padLeft(2, '0');
          final mm = picked.minute.toString().padLeft(2, '0');
          onChanged('$hh:$mm');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE5E4ED)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text('$label ', style: TextStyle(fontSize: 12, color: const Color(0xFF757585))),
            Expanded(
              child: Text(
                _format12h(value),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF1E1E24)),
              ),
            ),
            const Icon(Icons.access_time_rounded, size: 18, color: Color(0xFF757585)),
          ],
        ),
      ),
    );
  }

  Widget _buildRatePlanRow(String rx, String price) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(rx, style: TextStyle(fontSize: 13, color: const Color(0xFF555566))),
          Text(price, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF1E1E24))),
        ],
      ),
    );
  }

  Widget _buildSimpleTextField({
    required TextEditingController controller,
    required String hint,
    bool isNumeric = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E4ED)),
      ),
      child: TextField(
        controller: controller,
        keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
        style: TextStyle(fontSize: 14, color: const Color(0xFF1E1E24)),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          hintText: hint,
          border: InputBorder.none,
        ),
      ),
    );
  }
}

