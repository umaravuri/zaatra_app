import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../host_updated/widgets/host_components.dart';
import '../../host_updated/widgets/host_form_widgets.dart';

class StayRequestChangeScreen extends StatefulWidget {
  const StayRequestChangeScreen({
    super.key,
    required this.initialTerms,
  });

  final Map<String, dynamic> initialTerms;

  @override
  State<StayRequestChangeScreen> createState() => _StayRequestChangeScreenState();
}

class _StayRequestChangeScreenState extends State<StayRequestChangeScreen> {
  late final TextEditingController _checkInCtrl;
  late final TextEditingController _checkOutCtrl;
  late final TextEditingController _roomTypeCtrl;
  late final TextEditingController _roomsCtrl;
  late final TextEditingController _adultsCtrl;
  late final TextEditingController _childrenCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _noteCtrl;

  num get _previousPrice => num.tryParse('${widget.initialTerms['price'] ?? widget.initialTerms['amount'] ?? 0}') ?? 0;
  num get _taxes => num.tryParse('${widget.initialTerms['taxes'] ?? 0}') ?? 0;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTerms;
    _checkInCtrl = TextEditingController(text: '${t['checkIn'] ?? ''}');
    _checkOutCtrl = TextEditingController(text: '${t['checkOut'] ?? ''}');
    _roomTypeCtrl = TextEditingController(text: '${t['roomType'] ?? ''}');
    _roomsCtrl = TextEditingController(text: '${t['rooms'] ?? 1}');
    _adultsCtrl = TextEditingController(text: '${t['adults'] ?? 1}');
    _childrenCtrl = TextEditingController(text: '${t['children'] ?? 0}');
    _priceCtrl = TextEditingController(text: '${t['price'] ?? t['amount'] ?? ''}');
    _noteCtrl = TextEditingController();
  }

  @override
  void dispose() {
    for (final c in [
      _checkInCtrl,
      _checkOutCtrl,
      _roomTypeCtrl,
      _roomsCtrl,
      _adultsCtrl,
      _childrenCtrl,
      _priceCtrl,
      _noteCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final price = num.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0) {
      showHostError(context, 'Enter a valid proposed price');
      return;
    }
    Navigator.pop(context, {
      'moduleType': 'stay',
      'checkIn': _checkInCtrl.text.trim(),
      'checkOut': _checkOutCtrl.text.trim(),
      'roomType': _roomTypeCtrl.text.trim(),
      'rooms': int.tryParse(_roomsCtrl.text.trim()) ?? 1,
      'adults': int.tryParse(_adultsCtrl.text.trim()) ?? 1,
      'children': int.tryParse(_childrenCtrl.text.trim()) ?? 0,
      'price': price,
      'taxes': _taxes,
      'note': _noteCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            HostTopBar(title: 'Request Change', onBack: () => Navigator.pop(context)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  const HostQuestion('Check-in', topSpace: 6),
                  HostTextField(controller: _checkInCtrl, hint: '12 Dec 2026'),
                  const HostQuestion('Check-out', topSpace: 12),
                  HostTextField(controller: _checkOutCtrl, hint: '14 Dec 2026'),
                  const HostQuestion('Room Type', topSpace: 12),
                  HostTextField(controller: _roomTypeCtrl, hint: 'Deluxe Room'),
                  const HostQuestion('Rooms', topSpace: 12),
                  HostTextField(controller: _roomsCtrl, hint: '2', numeric: true),
                  const HostQuestion('Adults', topSpace: 12),
                  HostTextField(controller: _adultsCtrl, hint: '4', numeric: true),
                  const HostQuestion('Children', topSpace: 12),
                  HostTextField(controller: _childrenCtrl, hint: '0', numeric: true),
                  const HostQuestion('Your Proposed Price (₹)', topSpace: 14),
                  if (_previousPrice > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Text(
                            'Rs. ${_previousPrice.round()}',
                            style: TextStyle(
                              fontSize: 13,
                              color: const Color(0xFF757585),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '+ ₹${_taxes.round()} taxes and charges',
                            style: TextStyle(fontSize: 12, color: const Color(0xFF757585)),
                          ),
                        ],
                      ),
                    ),
                  HostTextField(controller: _priceCtrl, hint: '₹ 75,000', numeric: true),
                  const HostQuestion('Share message here', topSpace: 12),
                  HostTextField(controller: _noteCtrl, hint: 'Optional note for host', maxLines: 3),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: HostBottomButton(text: 'Save & next', onPressed: _save),
            ),
          ],
        ),
      ),
    );
  }
}
