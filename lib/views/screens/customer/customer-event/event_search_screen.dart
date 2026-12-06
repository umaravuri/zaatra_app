// Figma: 1:1156 (Event Halls search)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../widgets/custom_button.dart';
import 'event_search_results_screen.dart';

/// "Event Halls" search form: location, date, event type and guest count.
/// Static UI; selections are kept in local state only.
class EventSearchScreen extends StatefulWidget {
  const EventSearchScreen({super.key});

  @override
  State<EventSearchScreen> createState() => _EventSearchScreenState();
}

class _EventSearchScreenState extends State<EventSearchScreen> {
  int? _city = 0;
  String? _eventType;
  final _guests = TextEditingController(text: '2000 Guests');
  DateTime _date = DateTime(2026, 2, 15);

  @override
  void dispose() {
    _guests.dispose();
    super.dispose();
  }

  String get _dateLabel =>
      '${_date.day.toString().padLeft(2, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.year}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                _locationCard(),
                const SizedBox(height: 12),
                _radioGrid(),
                const SizedBox(height: 20),
                const Text('Select date',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                InkWell(
                  onTap: _pickDate,
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: _boxDecoration(),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 20, color: AppColors.textSecondary),
                        Container(
                            width: 1,
                            height: 24,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            color: AppColors.border),
                        Expanded(child: Text(_dateLabel, style: const TextStyle(fontSize: 13))),
                        const Icon(Icons.keyboard_arrow_down_rounded),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Event Type',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.search, size: 20, color: AppColors.primary),
                      SizedBox(width: 10),
                      Text('Search',
                          style: TextStyle(fontSize: 13, color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  runSpacing: 10,
                  children: [
                    for (final t in kEventTypes)
                      SizedBox(
                        width: t == 'Any other event' ? 300 : 126,
                        child: _radio(
                          label: t,
                          selected: _eventType == t,
                          onTap: () => setState(() => _eventType = t),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('No of guest',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: _boxDecoration(),
                  child: TextField(
                    controller: _guests,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    decoration: const InputDecoration(border: InputBorder.none),
                  ),
                ),
                const SizedBox(height: 20),
                CustomButton(
                  text: 'Search',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EventSearchResultsScreen(
                        location: kEventCities[_city ?? 0],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(8, MediaQuery.of(context).padding.top + 8, 8, 22),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
            onPressed: () => Navigator.maybePop(context),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: 48),
              child: Text('Event Halls',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _boxDecoration(),
      child: Row(
        children: [
          const Icon(Icons.location_on, color: Color(0xFFE8590C), size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Event Location',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(kEventCities[_city ?? 0],
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const Icon(Icons.search, size: 20),
        ],
      ),
    );
  }

  Widget _radioGrid() {
    return Wrap(
      runSpacing: 14,
      children: [
        for (var i = 0; i < kEventCities.length; i++)
          SizedBox(
            width: 120,
            child: _radio(
              label: kEventCities[i],
              selected: _city == i,
              onTap: () => setState(() => _city = i),
            ),
          ),
      ],
    );
  }

  Widget _radio({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            size: 19,
            color: selected ? AppColors.primary : AppColors.textPrimary,
          ),
          const SizedBox(width: 8),
          Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  BoxDecoration _boxDecoration() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEFEDF6)),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      );
}
