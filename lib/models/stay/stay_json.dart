/// Small parsing helpers shared by the stay models. They never invent values:
/// a missing or malformed field becomes null (or an empty list).
class StayJson {
  static String? str(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }

  static num? number(dynamic v) =>
      v is num ? v : (v == null ? null : num.tryParse(v.toString()));

  static int? integer(dynamic v) => number(v)?.toInt();

  static double? decimal(dynamic v) => number(v)?.toDouble();

  static bool? boolean(dynamic v) {
    if (v is bool) return v;
    if (v is String) {
      if (v.toLowerCase() == 'true') return true;
      if (v.toLowerCase() == 'false') return false;
    }
    return null;
  }

  static DateTime? date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

  static Map<String, dynamic> map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  static List<Map<String, dynamic>> maps(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];

  static List<String> strings(dynamic v) => v is List
      ? v.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList()
      : <String>[];

  /// `YYYY-MM-DD`, the date format the backend expects for checkIn/checkOut.
  static String isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
