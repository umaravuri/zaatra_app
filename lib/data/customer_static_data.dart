// Static data still used by the stay "Request change" screen (left untouched
// by decision) plus the rupee formatter. Stay search / booking now use the API.

/// Values carried through the stay booking funnel.
class StayBookingDraft {
  final String checkIn;
  final String checkOut;
  final int nights;
  final int rooms;
  final int adults;
  final int children;
  final double amount;
  final double taxes;
  const StayBookingDraft({
    this.checkIn = '4 Aug, Sat 2026 , 10:00 AM',
    this.checkOut = '6 Aug, Mon 2026 , 10:00 AM',
    this.nights = 1,
    this.rooms = 3,
    this.adults = 3,
    this.children = 0,
    this.amount = 5000,
    this.taxes = 212,
  });

  double get total => amount + taxes;
}

String formatRupees(num v) {
  final s = v.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && (fromEnd == 4 || (fromEnd > 4 && (fromEnd - 3) % 2 == 0))) {
      buf.write(',');
    }
  }
  return '₹ ${buf.toString()}';
}
