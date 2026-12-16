import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/host_api_service.dart';
import 'host_date_detail_screen.dart';
import 'host_venue_rates_view.dart';

const _purple = Color(0xFF5E42C2);
const _ink = Color(0xFF1E1E24);
const _grey = Color(0xFF757585);
const _border = Color(0xFFE5E4ED);

const _booked = Color(0xFF5E42C2);
const _offline = Color(0xFFE08A00);
const _blocked = Color(0xFFD64545);
const _available = Color(0xFF2E9E5B);

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December',
];
const _dow = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

String _dateKey(int y, int m, int d) =>
    "$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}";

String _shortDateKey(int m, int d) =>
    "${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}";

/// Figma: frame 1228744550 (node 1:5741)
class HostAvailabilityRatesScreen extends StatefulWidget {
  const HostAvailabilityRatesScreen({super.key, this.isEvent, this.onBack});

  final bool? isEvent;
  final VoidCallback? onBack;

  @override
  State<HostAvailabilityRatesScreen> createState() => _HostAvailabilityRatesScreenState();
}

class _HostAvailabilityRatesScreenState extends State<HostAvailabilityRatesScreen> {
  bool _showRates = false;
  bool _loading = true;
  String? _error;
  List<String> _halls = [];
  List<Map<String, dynamic>> _units = [];
  String? _hall;
  String? _propertyId;
  String? _unitId;
  late bool _isEvent;
  late DateTime _month;
  Map<String, dynamic> _days = {};
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _isEvent = widget.isEvent ?? true;
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await HostApiService.getAvailability(
      hall: _hall ?? '',
      year: _month.year,
      month: _month.month,
      propertyId: _propertyId,
      unitId: _unitId,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final units = (res['units'] is List)
          ? (res['units'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];
      final halls = units.isNotEmpty
          ? units.map((u) => '${u['roomName'] ?? u['name'] ?? ''}').where((s) => s.isNotEmpty).toList()
          : List<String>.from((res['halls'] as List?) ?? const []);
      setState(() {
        _units = units;
        _halls = halls;
        _hall ??= halls.isNotEmpty ? halls.first : (res['hall'] ?? '').toString();
        if (_propertyId == null && res['properties'] is List && (res['properties'] as List).isNotEmpty) {
          final p = (res['properties'] as List).first;
          if (p is Map) _propertyId = (p['_id'] ?? p['id'] ?? p['propertyId'])?.toString();
        }
        _propertyId ??= res['propertyId']?.toString();
        if (_unitId == null && units.isNotEmpty) {
          final match = units.firstWhere(
            (u) => '${u['roomName'] ?? u['name'] ?? ''}' == _hall,
            orElse: () => units.first,
          );
          _unitId = (match['_id'] ?? match['id'] ?? match['unitId'])?.toString();
        }
        if (widget.isEvent == null) {
          if (res['isEvent'] is bool) {
            _isEvent = res['isEvent'] as bool;
          } else if (res['propertyType'] != null) {
            _isEvent = res['propertyType'].toString().toLowerCase() == 'event';
          }
        }
        _days = Map<String, dynamic>.from(res['days'] ?? {});
        _summary = Map<String, dynamic>.from(res['summary'] ?? {});
        _loading = false;
      });
    } else {
      setState(() {
        _error = (res['message'] ?? 'Could not load availability').toString();
        _loading = false;
      });
    }
  }

  void _shiftMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
    _load();
  }

  void _selectHall(String h) {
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
  }

  Future<void> _openDay(int day) async {
    final hall = _hall;
    if (hall == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostDateDetailScreen(
          hall: hall,
          date: DateTime(_month.year, _month.month, day),
          isEvent: _isEvent,
          propertyId: _propertyId,
          unitId: _unitId,
        ),
      ),
    );
    if (mounted) _load();
  }

  String _slotState(int day, String slot) {
    final d = _days[_dateKey(_month.year, _month.month, day)] ??
        _days[_shortDateKey(_month.month, day)];
    if (d is Map && d[slot] is Map) return (d[slot]['state'] ?? 'available').toString();
    return 'available';
  }

  Color _slotColor(int day, String slot) {
    switch (_slotState(day, slot)) {
      case 'zaatra':
        return _booked;
      case 'offline':
        return _offline;
      case 'blocked':
        return _blocked;
      default:
        return _available;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 16, 12),
            child: Row(
              children: [
                IconButton(
                  onPressed: widget.onBack ?? () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _ink),
                  tooltip: 'Back to dashboard',
                ),
                Text('Availability & Rates',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: _ink)),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _switch()),
          const SizedBox(height: 12),
          Expanded(
              child: _showRates
                  ? HostVenueRatesView(
                      isEvent: _isEvent,
                      propertyId: _propertyId,
                      unitId: _unitId,
                    )
                  : _calendarTab()),
        ],
      ),
    );
  }

  Widget _switch() {
    Widget option(String text, bool rates) {
      final selected = _showRates == rates;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _showRates = rates),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? _purple : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(text,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: selected ? Colors.white : _grey)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [option('Availability Calendar', false), option('Venue Rates', true)]),
    );
  }

  Widget _calendarTab() {
    if (_loading && _hall == null) {
      return const Center(child: CircularProgressIndicator(color: _purple));
    }
    if (_error != null && _hall == null) return _errorView();
    return RefreshIndicator(
      color: _purple,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _halls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final h = _halls[i];
                final sel = h == _hall;
                return ChoiceChip(
                  label: Text(h),
                  selected: sel,
                  showCheckmark: false,
                  selectedColor: _purple,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: _border),
                  labelStyle: TextStyle(
                      fontSize: 13, color: sel ? Colors.white : _ink, fontWeight: FontWeight.w500),
                  onSelected: (_) => _selectHall(h),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _monthHeader(),
          const SizedBox(height: 8),
          if (_error != null) _errorView() else _grid(),
          const SizedBox(height: 16),
          _legend(),
        ],
      ),
    );
  }

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: _grey)),
              const SizedBox(height: 12),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );

  Widget _monthHeader() => Row(
        children: [
          IconButton(
            onPressed: _loading ? null : () => _shiftMonth(-1),
            icon: const Icon(Icons.chevron_left_rounded, color: _ink),
          ),
          Expanded(
            child: Center(
              child: Text('${_months[_month.month - 1]} ${_month.year}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _ink)),
            ),
          ),
          IconButton(
            onPressed: _loading ? null : () => _shiftMonth(1),
            icon: const Icon(Icons.chevron_right_rounded, color: _ink),
          ),
        ],
      );

  Widget _grid() {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = DateTime(_month.year, _month.month, 1).weekday % 7; // Sunday = 0
    final cells = <Widget>[
      for (final w in _dow)
        Center(child: Text(w, style: TextStyle(fontSize: 12, color: _grey))),
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= daysInMonth; d++) _dayCell(d),
    ];
    return Stack(
      children: [
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 0.85,
          children: cells,
        ),
        if (_loading)
          Positioned.fill(
            child: Container(
              color: Colors.white.withValues(alpha: 0.6),
              child: const Center(child: CircularProgressIndicator(color: _purple)),
            ),
          ),
      ],
    );
  }

  bool _isPastDate(int day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(_month.year, _month.month, day).isBefore(today);
  }

  Widget _dayCell(int day) {
    final past = _isPastDate(day);
    if (past) {
      return Center(
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _grey.withValues(alpha: 0.45),
          ),
        ),
      );
    }

    final s1 = _slotState(day, 'slot1');
    final s2 = _slotState(day, 'slot2');
    final hasActivity = s1 != 'available' || s2 != 'available';

    if (!hasActivity) {
      return InkWell(
        onTap: () => _openDay(day),
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: Text(
            '$day',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => _openDay(day),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
            ),
            Expanded(child: _slotBox(_slotColor(day, 'slot1'))),
            Expanded(child: _slotBox(_slotColor(day, 'slot2'))),
          ],
        ),
      ),
    );
  }

  Widget _slotBox(Color c) => Container(
        width: double.infinity,
        color: c,
      );

  Widget _legend() {
    String line(String key) {
      final s = _summary[key];
      final days = (s is Map ? s['days'] : null) ?? 0;
      final slots = (s is Map ? s['slots'] : null) ?? 0;
      return '$days Days / $slots slots';
    }

    Widget item(String label, String key, Color c) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.2),
                  border: Border.all(color: c),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 13, color: _ink)),
              ),
              Text(line(key),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _ink)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          item('ZAATRA Booked', 'zaatra', _booked),
          item('Offline', 'offline', _offline),
          item('Blocked', 'blocked', _blocked),
          item('Available', 'available', _available),
        ],
      ),
    );
  }
}

