/// A single payment request or completed transaction on a host booking.
class HostPaymentRecord {
  final String requestId;
  final String bookingId;
  final String propertyName;
  final String customerName;
  final String kind; // 'advance' | 'balance' | 'full'
  final double amount;
  final String method; // 'online' | 'cash' | 'upi' | ...
  final String status; // 'pending' | 'paid' | 'cash_selected' | 'failed' | 'cancelled'
  final String transactionId;
  final String requestedAt;
  final String paidAt;

  const HostPaymentRecord({
    this.requestId = '',
    this.bookingId = '',
    this.propertyName = '',
    this.customerName = '',
    this.kind = 'advance',
    this.amount = 0,
    this.method = '',
    this.status = 'pending',
    this.transactionId = '',
    this.requestedAt = '',
    this.paidAt = '',
  });

  bool get isPaid {
    final s = status.toLowerCase();
    return s == 'paid' || s == 'success' || s == 'completed';
  }

  factory HostPaymentRecord.fromMap(Map<String, dynamic> m) {
    double n(dynamic v) => (v is num) ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
    return HostPaymentRecord(
      requestId: '${m['requestId'] ?? m['id'] ?? m['_id'] ?? ''}',
      bookingId: '${m['bookingId'] ?? ''}',
      propertyName: '${m['propertyName'] ?? ''}',
      customerName: '${m['customerName'] ?? ''}',
      kind: '${m['kind'] ?? 'advance'}',
      amount: n(m['amount']),
      method: '${m['method'] ?? ''}',
      status: '${m['status'] ?? 'pending'}',
      transactionId: '${m['transactionId'] ?? m['razorpayPaymentId'] ?? ''}',
      requestedAt: '${m['requestedAt'] ?? m['createdAt'] ?? ''}',
      paidAt: '${m['paidAt'] ?? ''}',
    );
  }

  Map<String, dynamic> toMap() => {
        'requestId': requestId,
        'bookingId': bookingId,
        'propertyName': propertyName,
        'customerName': customerName,
        'kind': kind,
        'amount': amount,
        'method': method,
        'status': status,
        'transactionId': transactionId,
        'requestedAt': requestedAt,
        'paidAt': paidAt,
      };
}

/// A booking as seen by the host (stay or event). Shaped like the API payload.
class HostBooking {
  final String id; // internal id, e.g. BK-1001
  final String confirmId; // shown to the host, e.g. 125487
  final String kind; // 'stay' | 'event'
  final String propertyName;
  final String unitName; // 'Deluxe room' / 'Main Hall 1'
  final String source; // 'Direct Booking' | 'Zaatra'
  final String status; // 'upcoming' | 'active' | 'completed' | 'cancelled'
  final String customerName;
  final String mobile;
  final String eventType; // events only
  final int guests;
  final String bookingDate;
  final String startText; // e.g. '10th Oct 2026 , 10:00 AM'
  final String endText;
  final String checkInLabel; // e.g. 'March 22 Check in 11:00 AM'
  final double total;
  final double advance;
  final String advanceMethod;
  final double paid;
  final double due;
  final String balanceDueOn;
  final bool otp1Done; // check-in OTP confirmed
  final bool otp2Done; // check-out / completion OTP confirmed
  final bool otp1Triggered;
  final bool otp2Triggered;
  final bool reviewed;
  final String cancelReason;
  final String reference; // e.g. 4565
  final String paymentStatus; // 'paid' | 'partially_paid' | 'pending' | 'cash_selected' | 'unpaid'
  final List<HostPaymentRecord> paymentHistory;

  const HostBooking({
    required this.id,
    required this.confirmId,
    required this.kind,
    required this.propertyName,
    required this.unitName,
    this.source = 'Direct Booking',
    required this.status,
    required this.customerName,
    this.mobile = '',
    this.eventType = '',
    this.guests = 0,
    this.bookingDate = '',
    this.startText = '',
    this.endText = '',
    this.checkInLabel = '',
    required this.total,
    this.advance = 0,
    this.advanceMethod = '',
    this.paid = 0,
    this.due = 0,
    this.balanceDueOn = '',
    this.otp1Done = false,
    this.otp2Done = false,
    this.otp1Triggered = false,
    this.otp2Triggered = false,
    this.reviewed = false,
    this.cancelReason = '',
    this.reference = '',
    this.paymentStatus = '',
    this.paymentHistory = const [],
  });

  bool get isEvent => kind == 'event';

  /// Label for the badge on an Active booking.
  String get otpBadge => status != 'active' ? '' : (otp1Done ? 'OTP 2 Due' : 'OTP 1 Due');

  factory HostBooking.fromMap(Map<String, dynamic> m) {
    double n(dynamic v) => (v is num) ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
    final rawHistory = (m['paymentHistory'] ?? m['paymentRequests']) as List?;
    final parsedId = '${m['id'] ?? m['bookingId'] ?? m['_id'] ?? ''}';
    final parsedProp = '${m['propertyName'] ?? ''}';
    final parsedCustomer = '${m['customerName'] ?? ''}';
    final history = rawHistory == null
        ? const <HostPaymentRecord>[]
        : rawHistory.whereType<Map>().map((raw) {
            final map = Map<String, dynamic>.from(raw);
            map['bookingId'] ??= parsedId;
            map['propertyName'] ??= parsedProp;
            map['customerName'] ??= parsedCustomer;
            return HostPaymentRecord.fromMap(map);
          }).toList();

    final resolvedKind = m['isEvent'] == true
        ? 'event'
        : '${m['kind'] ?? m['bookingType'] ?? 'stay'}'.toLowerCase();
    final total = n(m['total']);
    final advance = n(m['advance']);
    final paid = m['paid'] != null ? n(m['paid']) : advance;
    final due = n(m['due'] ?? m['balance']);

    var pStatus = '${m['paymentStatus'] ?? ''}'.trim();
    if (pStatus.isEmpty) {
      if (history.any((h) => h.status.toLowerCase() == 'pending')) {
        pStatus = 'pending';
      } else if (history.any((h) => h.status.toLowerCase() == 'cash_selected')) {
        pStatus = 'cash_selected';
      } else if (total > 0 && due <= 0) {
        pStatus = 'paid';
      } else if (paid > 0 || advance > 0) {
        pStatus = 'partially_paid';
      } else {
        pStatus = 'unpaid';
      }
    }

    return HostBooking(
      id: parsedId,
      confirmId: '${m['confirmId'] ?? m['bookingId'] ?? ''}',
      kind: resolvedKind,
      propertyName: parsedProp,
      unitName: '${m['unitName'] ?? ''}',
      source: '${m['source'] ?? 'Direct Booking'}',
      status: '${m['status'] ?? 'upcoming'}',
      customerName: parsedCustomer,
      mobile: '${m['mobile'] ?? ''}',
      eventType: '${m['eventType'] ?? ''}',
      guests: (m['guests'] is num) ? (m['guests'] as num).toInt() : int.tryParse('${m['guests'] ?? ''}') ?? 0,
      bookingDate: '${m['bookingDate'] ?? ''}',
      startText: '${m['startText'] ?? ''}',
      endText: '${m['endText'] ?? ''}',
      checkInLabel: '${m['checkInLabel'] ?? ''}',
      total: total,
      advance: advance,
      advanceMethod: '${m['advanceMethod'] ?? ''}',
      paid: paid,
      due: due,
      balanceDueOn: '${m['balanceDueOn'] ?? ''}',
      otp1Done: m['otp1Done'] == true,
      otp2Done: m['otp2Done'] == true,
      otp1Triggered: m['otp1Triggered'] == true,
      otp2Triggered: m['otp2Triggered'] == true,
      reviewed: m['reviewed'] == true,
      cancelReason: '${m['cancelReason'] ?? ''}',
      reference: '${m['reference'] ?? ''}',
      paymentStatus: pStatus,
      paymentHistory: history,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'confirmId': confirmId,
        'kind': kind,
        'propertyName': propertyName,
        'unitName': unitName,
        'source': source,
        'status': status,
        'customerName': customerName,
        'mobile': mobile,
        'eventType': eventType,
        'guests': guests,
        'bookingDate': bookingDate,
        'startText': startText,
        'endText': endText,
        'checkInLabel': checkInLabel,
        'total': total,
        'advance': advance,
        'advanceMethod': advanceMethod,
        'paid': paid,
        'due': due,
        'balanceDueOn': balanceDueOn,
        'otp1Done': otp1Done,
        'otp2Done': otp2Done,
        'otp1Triggered': otp1Triggered,
        'otp2Triggered': otp2Triggered,
        'reviewed': reviewed,
        'cancelReason': cancelReason,
        'reference': reference,
        'paymentStatus': paymentStatus,
        'paymentHistory': paymentHistory.map((e) => e.toMap()).toList(),
      };
}
