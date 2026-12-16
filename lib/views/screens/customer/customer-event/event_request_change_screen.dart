import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../host_updated/widgets/host_components.dart';
import '../../host_updated/widgets/host_form_widgets.dart';

class EventRequestChangeScreen extends StatefulWidget {
  const EventRequestChangeScreen({
    super.key,
    required this.initialTerms,
  });

  final Map<String, dynamic> initialTerms;

  @override
  State<EventRequestChangeScreen> createState() => _EventRequestChangeScreenState();
}

class _EventRequestChangeScreenState extends State<EventRequestChangeScreen> {
  late final TextEditingController _eventCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _timeCtrl;
  late final TextEditingController _hallCtrl;
  late final TextEditingController _guestsCtrl;
  late final TextEditingController _vegCtrl;
  late final TextEditingController _nonVegCtrl;
  late final TextEditingController _acRoomsCtrl;
  late final TextEditingController _deluxeRoomsCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _noteCtrl;

  num get _previousPrice => num.tryParse('${widget.initialTerms['price'] ?? widget.initialTerms['amount'] ?? 0}') ?? 0;
  num get _taxes => num.tryParse('${widget.initialTerms['taxes'] ?? 0}') ?? 0;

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
    _priceCtrl = TextEditingController(text: '${t['price'] ?? t['amount'] ?? ''}');
    _noteCtrl = TextEditingController();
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
      'moduleType': 'event',
      'eventType': _eventCtrl.text.trim(),
      'date': _dateCtrl.text.trim(),
      'time': _timeCtrl.text.trim(),
      'hall': _hallCtrl.text.trim(),
      'guests': int.tryParse(_guestsCtrl.text.trim()) ?? 0,
      'vegPlates': int.tryParse(_vegCtrl.text.trim()) ?? 0,
      'nonVegPlates': int.tryParse(_nonVegCtrl.text.trim()) ?? 0,
      'acRooms': int.tryParse(_acRoomsCtrl.text.trim()) ?? 0,
      'deluxeRooms': int.tryParse(_deluxeRoomsCtrl.text.trim()) ?? 0,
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
                  const HostQuestion('Event', topSpace: 6),
                  HostTextField(controller: _eventCtrl, hint: 'Wedding / Birthday'),
                  const HostQuestion('Date', topSpace: 12),
                  HostTextField(controller: _dateCtrl, hint: '15 Sep 2026'),
                  const HostQuestion('Time', topSpace: 12),
                  HostTextField(controller: _timeCtrl, hint: '06:00 AM - 01:00 PM'),
                  const HostQuestion('Hall', topSpace: 12),
                  HostTextField(controller: _hallCtrl, hint: 'Main Hall 1'),
                  const HostQuestion('Guests', topSpace: 12),
                  HostTextField(controller: _guestsCtrl, hint: '200', numeric: true),
                  const HostQuestion('Veg plate', topSpace: 12),
                  HostTextField(controller: _vegCtrl, hint: '100', numeric: true),
                  const HostQuestion('Non veg plate', topSpace: 12),
                  HostTextField(controller: _nonVegCtrl, hint: '100', numeric: true),
                  const HostQuestion('AC rooms', topSpace: 12),
                  HostTextField(controller: _acRoomsCtrl, hint: '2', numeric: true),
                  const HostQuestion('Deluxe rooms', topSpace: 12),
                  HostTextField(controller: _deluxeRoomsCtrl, hint: '4', numeric: true),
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
