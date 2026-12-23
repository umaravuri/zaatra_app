import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Material-style calendar dialog allowing drivers to select multiple dates
/// (up to [maxDates], default 30) to post the same ride across those dates.
class MultiDatePickerDialog extends StatefulWidget {
  final List<DateTime> initialDates;
  final DateTime firstDate;
  final DateTime lastDate;
  final int maxDates;

  const MultiDatePickerDialog({
    super.key,
    required this.initialDates,
    required this.firstDate,
    required this.lastDate,
    this.maxDates = 30,
  });

  static Future<List<DateTime>?> show(
    BuildContext context, {
    List<DateTime> initialDates = const [],
    DateTime? firstDate,
    DateTime? lastDate,
    int maxDates = 30,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final effectiveFirst = firstDate != null
        ? DateTime(firstDate.year, firstDate.month, firstDate.day)
        : today;
    final effectiveLast = lastDate != null
        ? DateTime(lastDate.year, lastDate.month, lastDate.day)
        : today.add(const Duration(days: 29));

    return showDialog<List<DateTime>>(
      context: context,
      builder: (_) => MultiDatePickerDialog(
        initialDates: initialDates,
        firstDate: effectiveFirst,
        lastDate: effectiveLast,
        maxDates: maxDates,
      ),
    );
  }

  @override
  State<MultiDatePickerDialog> createState() => _MultiDatePickerDialogState();
}

class _MultiDatePickerDialogState extends State<MultiDatePickerDialog> {
  static const List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const List<String> _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  late final Set<String> _selectedKeys;
  late DateTime _displayedMonth;
  String? _limitWarning;

  @override
  void initState() {
    super.initState();
    final validInitial = widget.initialDates
        .map((d) => DateTime(d.year, d.month, d.day))
        .where((d) => !_isDisabled(d))
        .toList();
    _selectedKeys = validInitial
        .map(_keyOf)
        .take(widget.maxDates)
        .toSet();
    final anchor = validInitial.isNotEmpty
        ? validInitial.first
        : widget.firstDate;
    _displayedMonth = DateTime(anchor.year, anchor.month, 1);
  }

  static String _keyOf(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseKey(String k) {
    final parts = k.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  List<DateTime> get _sortedSelected {
    final list = _selectedKeys.map(_parseKey).toList();
    list.sort((a, b) => a.compareTo(b));
    return list;
  }

  bool _isDisabled(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return d.isBefore(widget.firstDate) || d.isAfter(widget.lastDate);
  }

  void _toggleDay(DateTime day) {
    if (_isDisabled(day)) return;
    final key = _keyOf(day);
    setState(() {
      if (_selectedKeys.contains(key)) {
        _selectedKeys.remove(key);
        _limitWarning = null;
      } else if (_selectedKeys.length >= widget.maxDates) {
        _limitWarning = 'You can select up to ${widget.maxDates} dates.';
      } else {
        _selectedKeys.add(key);
        _limitWarning = null;
      }
    });
  }

  bool get _canGoPrevMonth {
    final prev = DateTime(_displayedMonth.year, _displayedMonth.month - 1, 1);
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month, 1);
    return !prev.isBefore(firstMonth);
  }

  bool get _canGoNextMonth {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 1);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month, 1);
    return !next.isAfter(lastMonth);
  }

  String get _headerSubtitle {
    final sorted = _sortedSelected;
    if (sorted.isEmpty) return 'Tap dates to select';
    if (sorted.length == 1) {
      final d = sorted.first;
      return '${d.day} ${_shortMonths[d.month - 1]} ${d.year}';
    }
    final first = sorted.first;
    return '${first.day} ${_shortMonths[first.month - 1]} + ${sorted.length - 1} more';
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth =
        DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    final firstWeekdayOffset =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1).weekday % 7;
    final totalCells = firstWeekdayOffset + daysInMonth;
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);

    return Dialog(
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              color: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: Text(
                          'Select Ride Dates',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_selectedKeys.length} / ${widget.maxDates} selected',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _headerSubtitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Month navigation
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: _canGoPrevMonth
                        ? () => setState(() {
                              _displayedMonth = DateTime(
                                _displayedMonth.year,
                                _displayedMonth.month - 1,
                                1,
                              );
                            })
                        : null,
                  ),
                  Text(
                    '${_monthNames[_displayedMonth.month - 1]} ${_displayedMonth.year}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: _canGoNextMonth
                        ? () => setState(() {
                              _displayedMonth = DateTime(
                                _displayedMonth.year,
                                _displayedMonth.month + 1,
                                1,
                              );
                            })
                        : null,
                  ),
                ],
              ),
            ),

            // Weekday row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: _weekdays
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(
                            w,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 6),

            // Calendar grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: totalCells,
                itemBuilder: (_, index) {
                  if (index < firstWeekdayOffset) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = index - firstWeekdayOffset + 1;
                  final date = DateTime(
                    _displayedMonth.year,
                    _displayedMonth.month,
                    dayNum,
                  );
                  final disabled = _isDisabled(date);
                  final selected = _selectedKeys.contains(_keyOf(date));
                  final isToday = date == todayOnly;

                  return InkWell(
                    onTap: disabled ? null : () => _toggleDay(date),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.transparent,
                        shape: BoxShape.circle,
                        border: !selected && isToday
                            ? Border.all(color: AppColors.primary, width: 1.2)
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: selected || isToday
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: disabled
                                ? Colors.grey.shade300
                                : (selected
                                    ? Colors.white
                                    : (isToday
                                        ? AppColors.primary
                                        : AppColors.textPrimary)),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            if (_limitWarning != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(
                  _limitWarning!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.redAccent,
                  ),
                ),
              ),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  TextButton(
                    onPressed: _selectedKeys.isEmpty
                        ? null
                        : () => setState(() {
                              _selectedKeys.clear();
                              _limitWarning = null;
                            }),
                    child: const Text('Clear'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(64, 40),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _selectedKeys.isEmpty
                        ? null
                        : () => Navigator.pop(context, _sortedSelected),
                    child: const Text('OK'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
