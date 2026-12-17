/// Response of `POST /api/bookings/stay` (201 Created), as documented by the
/// backend. Every field is nullable: nothing is defaulted or invented, so the
/// UI shows only what the server returned.
class StayBookingResult {
  final String? message;
  final String? bookingId;
  final String? bookingMode;
  final bool? requiresHostApproval;
  final String? conversationId;
  final DateTime? expiresAt;
  final StayBookingDetails booking;

  const StayBookingResult({
    this.message,
    this.bookingId,
    this.bookingMode,
    this.requiresHostApproval,
    this.conversationId,
    this.expiresAt,
    required this.booking,
  });

  bool get isReviewRequest {
    if (requiresHostApproval == true || bookingMode == 'review_request') {
      return true;
    }
    final approval = (booking.bookingApprovalStatus ?? '').toLowerCase();
    final st = (booking.status ?? '').toLowerCase();
    return approval == 'pending' ||
        approval == 'pending_approval' ||
        st == 'pending_approval' ||
        st == 'awaiting_host';
  }

  factory StayBookingResult.fromJson(Map<String, dynamic> json) {
    final raw = json['booking'];
    return StayBookingResult(
      message: json['message']?.toString(),
      bookingId: json['bookingId']?.toString(),
      bookingMode: json['bookingMode']?.toString(),
      requiresHostApproval: json['requiresHostApproval'] is bool
          ? json['requiresHostApproval'] as bool
          : null,
      conversationId: json['conversationId']?.toString(),
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.tryParse(json['expiresAt'].toString()),
      booking: StayBookingDetails.fromJson(
        raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{},
      ),
    );
  }
}

class StayBookingDetails {
  final String? id;
  final String? bookingId;
  final String? confirmId;
  final String? bookingType;
  final String? bookingApprovalStatus;
  final String? status;
  final String? propertyId;
  final String? propertyName;
  final String? unitId;
  final String? unitName;
  final List<Map<String, dynamic>> selectedUnits;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final String? checkInTime;
  final String? checkOutTime;
  final int? nights;
  final int? adults;
  final int? children;
  final int? rooms;
  final String? checkInOtp;
  final bool? otpRequired;
  final bool? otpVerified;
  final num? roomPriceTotal;
  final num? cleaningFee;
  final num? serviceFee;
  final num? taxAmount;
  final num? subtotal;
  final String? couponCode;
  final num? discountAmount;
  final num? totalAmount;
  final num? advancePercentage;
  final num? advanceAmount;
  final num? remainingAmount;
  final String? paymentMethod;
  final String? paymentStatus;
  final DateTime? createdAt;

  const StayBookingDetails({
    this.id,
    this.bookingId,
    this.confirmId,
    this.bookingType,
    this.bookingApprovalStatus,
    this.status,
    this.propertyId,
    this.propertyName,
    this.unitId,
    this.unitName,
    this.selectedUnits = const [],
    this.checkIn,
    this.checkOut,
    this.checkInTime,
    this.checkOutTime,
    this.nights,
    this.adults,
    this.children,
    this.rooms,
    this.checkInOtp,
    this.otpRequired,
    this.otpVerified,
    this.roomPriceTotal,
    this.cleaningFee,
    this.serviceFee,
    this.taxAmount,
    this.subtotal,
    this.couponCode,
    this.discountAmount,
    this.totalAmount,
    this.advancePercentage,
    this.advanceAmount,
    this.remainingAmount,
    this.paymentMethod,
    this.paymentStatus,
    this.createdAt,
  });

  static String? _s(dynamic v) => v?.toString();
  static num? _n(dynamic v) => v is num ? v : (v == null ? null : num.tryParse(v.toString()));
  static int? _i(dynamic v) => _n(v)?.toInt();
  static bool? _b(dynamic v) => v is bool ? v : null;
  static DateTime? _d(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

  factory StayBookingDetails.fromJson(Map<String, dynamic> j) {
    final units = j['selectedUnits'];
    return StayBookingDetails(
      id: _s(j['_id']),
      bookingId: _s(j['bookingId']),
      confirmId: _s(j['confirmId']),
      bookingType: _s(j['bookingType']),
      bookingApprovalStatus: _s(j['bookingApprovalStatus']),
      status: _s(j['status']),
      propertyId: _s(j['propertyId']),
      propertyName: _s(j['propertyName']),
      unitId: _s(j['unitId']),
      unitName: _s(j['unitName']),
      selectedUnits: units is List
          ? units.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : const [],
      checkIn: _d(j['checkIn']),
      checkOut: _d(j['checkOut']),
      checkInTime: _s(j['checkInTime']),
      checkOutTime: _s(j['checkOutTime']),
      nights: _i(j['nights']),
      adults: _i(j['adults']),
      children: _i(j['children']),
      rooms: _i(j['rooms']),
      checkInOtp: _s(j['checkInOtp']),
      otpRequired: _b(j['otpRequired']),
      otpVerified: _b(j['otpVerified']),
      roomPriceTotal: _n(j['roomPriceTotal']),
      cleaningFee: _n(j['cleaningFee']),
      serviceFee: _n(j['serviceFee']),
      taxAmount: _n(j['taxAmount']),
      subtotal: _n(j['subtotal']),
      couponCode: _s(j['couponCode']),
      discountAmount: _n(j['discountAmount']),
      totalAmount: _n(j['totalAmount']),
      advancePercentage: _n(j['advancePercentage']),
      advanceAmount: _n(j['advanceAmount']),
      remainingAmount: _n(j['remainingAmount']),
      paymentMethod: _s(j['paymentMethod']),
      paymentStatus: _s(j['paymentStatus']),
      createdAt: _d(j['createdAt']),
    );
  }
}
