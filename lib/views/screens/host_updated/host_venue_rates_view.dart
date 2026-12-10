import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/host_api_service.dart';
import 'widgets/host_components.dart';
import 'widgets/host_form_widgets.dart';

const Color _kPurple = Color(0xFF5E42C2);
const Color _kInk = Color(0xFF1E1E24);
const Color _kBorder = Color(0xFFE5E4ED);
const Color _kMuted = Color(0xFFA0A0B2);

// Starting hall for the first request; replaced by the first of res['halls']
// when the backend does not know it.
const String _kDefaultHall = 'Main Hall 1';

const List<String> _kMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const List<String> _kMonthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const List<String> _kWeekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

String _iso(DateTime d) =>
    "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

String _shortIso(DateTime d) =>
    "${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

String _short(DateTime d) => '${_kMonthsShort[d.month - 1]} ${d.day}';

/// 80000 -> '80k', 82500 -> '82.5k', 950 -> '950'.
String _k(num v) {
  if (v < 1000) return v.toInt().toString();
  final s = (v / 1000).toStringAsFixed(1);
  return '${s.endsWith('.0') ? s.substring(0, s.length - 2) : s}k';
}

/// Indian digit grouping: 1234567 -> '12,34,567'.
String _inr(int v) {
  final s = v.toString();
  if (s.length <= 3) return s;
  final head = s.substring(0, s.length - 3);
  final buf = StringBuffer();
  for (var i = 0; i < head.length; i++) {
    if (i > 0 && (head.length - i) % 2 == 0) buf.write(',');
    buf.write(head[i]);
  }
  return '$buf,${s.substring(s.length - 3)}';
}

/// Figma: frame 1228744541 (node 1:5053)
/// Figma: frame 1228744545 (node 1:5411)
class HostVenueRatesView extends StatefulWidget {
  const HostVenueRatesView({
    super.key,
    this.isEvent = true,
    this.propertyId,
    this.unitId,
  });

  final bool isEvent;
  final String? propertyId;
  final String? unitId;

  @override
  State<HostVenueRatesView> createState() => _HostVenueRatesViewState();
}

class _HostVenueRatesViewState extends State<HostVenueRatesView> {
  List<String> _halls = [];
  List<Map<String, dynamic>> _units = [];
  String _hall = _kDefaultHall;
  String? _propertyId;
  String? _unitId;
  late bool _isEvent;
  late DateTime _month;
  Map<String, dynamic> _days = {};
  bool _loading = true;
  String? _error;
  bool _saving = false;

  DateTime? _from, _to;
  final _slot1Ctrl = TextEditingController();
  final _slot2Ctrl = TextEditingController();
  final _stayCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isEvent = widget.isEvent;
    _propertyId = widget.propertyId;
    _unitId = widget.unitId;
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _load();
  }

  @override
  void dispose() {
    _slot1Ctrl.dispose();
    _slot2Ctrl.dispose();
    _stayCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool prefillStay = true}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    var res = await HostApiService.getRates(
      hall: _hall,
      year: _month.year,
      month: _month.month,
      propertyId: _propertyId,
      unitId: _unitId,
    );
    if (!mounted) return;
    // Fall back to the backend's own first hall if our starting hall is unknown.
    final halls = res['halls'];
    if (res['success'] != true && halls is List && halls.isNotEmpty && !halls.contains(_hall)) {
      _hall = '${halls.first}';
      res = await HostApiService.getRates(
        hall: _hall,
        year: _month.year,
        month: _month.month,
        propertyId: _propertyId,
        unitId: _unitId,
      );
      if (!mounted) return;
    }
    setState(() {
      _loading = false;
      if (res['success'] == true && res['days'] is Map) {
        if (res['isEvent'] is bool) {
          _isEvent = res['isEvent'] as bool;
        } else if (res['propertyType'] != null) {
          _isEvent = res['propertyType'].toString().toLowerCase() == 'event';
        }
        _days = Map<String, dynamic>.from(res['days'] as Map);
        if (res['units'] is List) {
          _units = (res['units'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (_units.isNotEmpty) {
            _halls = _units.map((u) => '${u['roomName'] ?? u['name'] ?? ''}').where((s) => s.isNotEmpty).toList();
            _unitId ??= (_units.first['_id'] ?? _units.first['id'] ?? _units.first['unitId'])?.toString();
          }
        } else if (res['halls'] is List) {
          _halls = (res['halls'] as List).map((e) => '$e').toList();
        }
        _propertyId ??= res['propertyId']?.toString();
        if (prefillStay && res['stayRate'] != null) {
          _stayCtrl.text = '${res['stayRate']}';
        }
      } else {
        _days = {};
        _error = (res['message'] ?? 'Could not load rates').toString();
      }
    });
  }

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
    _load(prefillStay: false);
  }

  Future<void> _pickDate(bool isFrom) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final candidate = (isFrom ? _from : _to) ?? _from ?? _month;
    final initial = candidate.isBefore(today) ? today : candidate;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(now.year + 3, 12, 31),
    );
    if (d == null) return;
    setState(() => isFrom ? _from = d : _to = d);
  }

  Future<void> _apply() async {
    final from = _from, to = _to;
    if (from == null || to == null) return showHostError(context, 'Select the rate change dates');
    if (from.isAfter(to)) return showHostError(context, '"From" date cannot be after "To" date');
    late final int s1;
    late final int s2;
    int? stay;
    if (_isEvent) {
      final p1 = int.tryParse(_slot1Ctrl.text.trim());
      final p2 = int.tryParse(_slot2Ctrl.text.trim());
      if (p1 == null || p1 <= 0) return showHostError(context, 'Enter a valid 1st slot price');
      if (p2 == null || p2 <= 0) return showHostError(context, 'Enter a valid 2nd slot price');
      s1 = p1;
      s2 = p2;
    } else {
      final p = int.tryParse(_stayCtrl.text.trim());
      if (p == null || p <= 0) return showHostError(context, 'Enter a valid price');
      s1 = p;
      s2 = p;
      stay = p;
    }
    setState(() => _saving = true);
    final res = await HostApiService.updateRates(
      hall: _hall,
      from: _iso(from),
      to: _iso(to),
      slot1: s1,
      slot2: s2,
      stayRate: stay,
      propertyId: _propertyId,
      unitId: _unitId,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res['success'] != true) {
      showHostError(context, (res['message'] ?? 'Could not change rates').toString());
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _RatesResultPage()),
    );
    if (!mounted) return;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isEvent && _halls.length > 1) _hallChips(),
          const SizedBox(height: 12),
          _calendar(),
          if (_error == null) ..._form(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _hallChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final h in _halls)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  h,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: h == _hall ? Colors.white : _kInk,
                  ),
                ),
                selected: h == _hall,
                showCheckmark: false,
                selectedColor: _kPurple,
                backgroundColor: Colors.white,
                side: const BorderSide(color: _kBorder),
                onSelected: (_) {
                  if (h == _hall) return;
                  String? nextUnitId;
                  for (final u in _units) {
                    if ('${u['roomName'] ?? u['name'] ?? ''}' == h) {
                      nextUnitId = (u['_id'] ?? u['id'] ?? u['unitId'])?.toString();
                      break;
                    }
                  }
                  setState(() {
                    _hall = h;
                    if (nextUnitId != null) _unitId = nextUnitId;
                  });
                  _load();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _calendar() {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday % 7;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${_kMonths[_month.month - 1]} ${_month.year}',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _kInk,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Row(
            children: [
              for (final w in _kWeekdays)
                Expanded(
                  child: Center(
                    child: Text(w, style: GoogleFonts.poppins(fontSize: 11, color: _kMuted)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 50),
              child: CircularProgressIndicator(color: _kPurple),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 13)),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          else
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 4,
              crossAxisSpacing: 2,
              childAspectRatio: 0.62,
              children: [
                for (var i = 0; i < lead; i++) const SizedBox.shrink(),
                for (var d = 1; d <= daysInMonth; d++)
                  _dayCell(DateTime(_month.year, _month.month, d)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _dayCell(DateTime d) {
    final now = DateTime.now();
    final past = d.isBefore(DateTime(now.year, now.month, now.day));
    if (past) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F7),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            '${d.day}',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _kMuted.withValues(alpha: 0.45),
            ),
          ),
        ),
      );
    }
    final day = _days[_iso(d)] ?? _days[_shortIso(d)];
    final small = GoogleFonts.poppins(fontSize: 9, color: _kPurple, height: 1.2);
    final List<Widget> priceWidgets;
    if (_isEvent) {
      final s1 = day is Map && day['slot1'] is num ? _k(day['slot1'] as num) : '-';
      final s2 = day is Map && day['slot2'] is num ? _k(day['slot2'] as num) : '-';
      priceWidgets = [Text(s1, style: small), Text(s2, style: small)];
    } else {
      final raw = day is Map ? (day['stayRate'] ?? day['price'] ?? day['slot1']) : null;
      final p = raw is num ? _k(raw) : '-';
      priceWidgets = [Text(p, style: small)];
    }
    return Container(
      decoration: BoxDecoration(
        color: _kPurple.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${d.day}',
            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: _kInk),
          ),
          ...priceWidgets,
        ],
      ),
    );
  }

  List<Widget> _form() {
    final label = (_from != null && _to != null)
        ? 'Apply from ${_short(_from!)} - ${_short(_to!)}'
        : 'Apply rate change';
    return [
      const HostQuestion('Rate change from'),
      _dateField(_from, () => _pickDate(true)),
      const HostQuestion('Rate change to', topSpace: 14),
      _dateField(_to, () => _pickDate(false)),
      if (_isEvent) ...[
        const HostQuestion('1st Slot', topSpace: 14),
        HostTextField(controller: _slot1Ctrl, hint: '₹ 85,000', numeric: true),
        const HostQuestion('2nd Slot', topSpace: 14),
        HostTextField(controller: _slot2Ctrl, hint: '₹ 90,000', numeric: true),
      ] else ...[
        const HostQuestion('Price', topSpace: 14),
        HostTextField(
          controller: _stayCtrl,
          hint: '₹ 4,500',
          numeric: true,
          onChanged: (_) => setState(() {}),
        ),
        if (int.tryParse(_stayCtrl.text) != null && _stayCtrl.text.length > 3)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '₹ ${_inr(int.parse(_stayCtrl.text))}',
              style: GoogleFonts.poppins(fontSize: 12, color: _kMuted),
            ),
          ),
      ],
      const SizedBox(height: 24),
      HostBottomButton(
        text: _saving ? 'Applying...' : label,
        onPressed: _saving ? null : _apply,
      ),
    ];
  }

  Widget _dateField(DateTime? d, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E2EC)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                d == null ? 'Select date' : '${_short(d)}, ${d.year}',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: d == null ? _kMuted : _kInk,
                ),
              ),
            ),
            const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF6E6E82)),
          ],
        ),
      ),
    );
  }
}

class _RatesResultPage extends StatelessWidget {
  const _RatesResultPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22A06B).withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded, size: 48, color: Color(0xFF22A06B)),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Rates changed successfully',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: _kInk,
                      ),
                    ),
                  ],
                ),
              ),
              HostBottomButton(text: 'Done', onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }
}

