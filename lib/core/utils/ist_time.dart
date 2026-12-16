/// Formats an ISO-8601 timestamp (or passes through already-formatted strings)
/// in Indian Standard Time (IST, UTC+05:30), e.g. `4:07 PM`.
String formatIstTime(dynamic raw) {
  final s = (raw ?? '').toString().trim();
  if (s.isEmpty) return '';
  final dt = DateTime.tryParse(s);
  if (dt == null) return s;
  final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
  final hour24 = ist.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = ist.minute.toString().padLeft(2, '0');
  return '$hour12:$minute $period';
}
