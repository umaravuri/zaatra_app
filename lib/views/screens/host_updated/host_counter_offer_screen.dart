import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'widgets/host_components.dart';
import 'widgets/host_form_widgets.dart';

class HostCounterOfferScreen extends StatefulWidget {
  const HostCounterOfferScreen({
    super.key,
    required this.moduleType,
    required this.initialTerms,
  });

  /// 'event' or 'stay'
  final String moduleType;
  final Map<String, dynamic> initialTerms;

  @override
  State<HostCounterOfferScreen> createState() => _HostCounterOfferScreenState();
}

class _HostCounterOfferScreenState extends State<HostCounterOfferScreen> {
  // Event fields
  late final TextEditingController _eventCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _timeCtrl;
  late final TextEditingController _hallCtrl;
  late final TextEditingController _guestsCtrl;
  late final TextEditingController _vegCtrl;
  late final TextEditingController _nonVegCtrl;
  late final TextEditingController _acRoomsCtrl;
  late final TextEditingController _deluxeRoomsCtrl;

  // Stay fields
  late final TextEditingController _checkInCtrl;
  late final TextEditingController _checkOutCtrl;
  late final TextEditingController _roomTypeCtrl;
  late final TextEditingController _roomsCtrl;
  late final TextEditingController _adultsCtrl;
  late final TextEditingController _childrenCtrl;

  // Shared pricing fields
  late final TextEditingController _priceCtrl;
  late final TextEditingController _taxesCtrl;

  bool get _isEvent => widget.moduleType.toLowerCase() == 'event';

  @override
  void initState() {
    super.initState();
    final t = widget.initialTerms;
    _eventCtrl = TextEditingController(text: '${t['eventType'] ?? t['event'] ?? ''}');
    _dateCtrl = TextEditingController(text: '${t['date'] ?? ''}');
    _timeCtrl = TextEditingController(text: '${t['time'] ?? ''}');
    _hallCtrl = TextEditingController(text: '${t['hall'] ?? ''}');
    _guestsCtrl = TextEditingController(text: '${t['guests'] ?? ''}');
    _vegCtrl = TextEditingController(text: '${t['vegPlates'] ?? ''}');
    _nonVegCtrl = TextEditingController(text: '${t['nonVegPlates'] ?? ''}');
    _acRoomsCtrl = TextEditingController(text: '${t['acRooms'] ?? ''}');
    _deluxeRoomsCtrl = TextEditingController(text: '${t['deluxeRooms'] ?? ''}');

    _checkInCtrl = TextEditingController(text: '${t['checkIn'] ?? ''}');
    _checkOutCtrl = TextEditingController(text: '${t['checkOut'] ?? ''}');
    _roomTypeCtrl = TextEditingController(text: '${t['roomType'] ?? ''}');
    _roomsCtrl = TextEditingController(text: '${t['rooms'] ?? ''}');
    _adultsCtrl = TextEditingController(text: '${t['adults'] ?? ''}');
    _childrenCtrl = TextEditingController(text: '${t['children'] ?? ''}');

    _priceCtrl = TextEditingController(text: '${t['price'] ?? t['amount'] ?? ''}');
    _taxesCtrl = TextEditingController(text: '${t['taxes'] ?? ''}');
  }

  @override
  void dispose() {
    for (final c in [
      _eventCtrl,
      _dateCtrl,
      _timeCtrl,
      _hallCtrl,
      _guestsCtrl,
      _vegCtrl,
      _nonVegCtrl,
      _acRoomsCtrl,
      _deluxeRoomsCtrl,
      _checkInCtrl,
      _checkOutCtrl,
      _roomTypeCtrl,
      _roomsCtrl,
      _adultsCtrl,
      _childrenCtrl,
      _priceCtrl,
      _taxesCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _send() {
    final price = num.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0) {
      showHostError(context, 'Enter a valid price');
      return;
    }
    final taxes = num.tryParse(_taxesCtrl.text.trim()) ?? 0;

    final payload = <String, dynamic>{
      'moduleType': _isEvent ? 'event' : 'stay',
      'price': price,
      'taxes': taxes,
      if (_isEvent) ...{
        'eventType': _eventCtrl.text.trim(),
        'date': _dateCtrl.text.trim(),
        'time': _timeCtrl.text.trim(),
        'hall': _hallCtrl.text.trim(),
        'guests': int.tryParse(_guestsCtrl.text.trim()) ?? 0,
        'vegPlates': int.tryParse(_vegCtrl.text.trim()) ?? 0,
        'nonVegPlates': int.tryParse(_nonVegCtrl.text.trim()) ?? 0,
        'acRooms': int.tryParse(_acRoomsCtrl.text.trim()) ?? 0,
        'deluxeRooms': int.tryParse(_deluxeRoomsCtrl.text.trim()) ?? 0,
      } else ...{
        'checkIn': _checkInCtrl.text.trim(),
        'checkOut': _checkOutCtrl.text.trim(),
        'roomType': _roomTypeCtrl.text.trim(),
        'rooms': int.tryParse(_roomsCtrl.text.trim()) ?? 1,
        'adults': int.tryParse(_adultsCtrl.text.trim()) ?? 1,
        'children': int.tryParse(_childrenCtrl.text.trim()) ?? 0,
      },
    };
    Navigator.pop(context, payload);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            HostTopBar(
              title: 'Counter offer',
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(
                    _isEvent
                        ? 'Edit event terms & price'
                        : 'Edit stay terms & price',
                    style: TextStyle(
                      fontSize: 13,
                      color: const Color(0xFF757585),
                    ),
                  ),
                  if (_isEvent) ...[
                    const HostQuestion('Event', topSpace: 12),
                    HostTextField(controller: _eventCtrl, hint: 'Wedding / Birthday'),
                    const HostQuestion('Date', topSpace: 12),
                    HostTextField(controller: _dateCtrl, hint: 'e.g. 15 Sep 2026'),
                    const HostQuestion('Time', topSpace: 12),
                    HostTextField(controller: _timeCtrl, hint: 'e.g. 06:00 AM - 01:00 PM'),
                    const HostQuestion('Hall', topSpace: 12),
                    HostTextField(controller: _hallCtrl, hint: 'Main Hall 1'),
                    const HostQuestion('Guest', topSpace: 12),
                    HostTextField(controller: _guestsCtrl, hint: '200', numeric: true),
                    const HostQuestion('Veg plate', topSpace: 12),
                    HostTextField(controller: _vegCtrl, hint: '100', numeric: true),
                    const HostQuestion('Non veg plate', topSpace: 12),
                    HostTextField(controller: _nonVegCtrl, hint: '100', numeric: true),
                    const HostQuestion('AC rooms', topSpace: 12),
                    HostTextField(controller: _acRoomsCtrl, hint: '2', numeric: true),
                    const HostQuestion('Deluxe rooms', topSpace: 12),
                    HostTextField(controller: _deluxeRoomsCtrl, hint: '4', numeric: true),
                  ] else ...[
                    const HostQuestion('Check-in', topSpace: 12),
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
                  ],
                  const HostQuestion('Price (₹)', topSpace: 12),
                  HostTextField(controller: _priceCtrl, hint: '₹ 8,000', numeric: true),
                  const HostQuestion('Taxes and charges (₹)', topSpace: 12),
                  HostTextField(controller: _taxesCtrl, hint: '₹ 800', numeric: true),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: HostBottomButton(text: 'Send', onPressed: _send),
            ),
          ],
        ),
      ),
    );
  }
}
