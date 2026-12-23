/// Typed response model for `GET /api/bookings/:id/details` (Stay & Event).
class StayEventBookingDetails {
  final String id;
  final String bookingId;
  final String confirmId;
  final String kind;
  final String status;
  final String bookingApprovalStatus;
  final String rejectionReason;
  final String cancellationReason;
  final String propertyId;
  final String propertyName;
  final String propertyType;
  final String image;
  final String unitId;
  final String unitName;
  final List<BookingSelectedUnit> selectedUnits;
  final String eventType;
  final String bookingDate;
  final String checkIn;
  final String checkOut;
  final String checkInTime;
  final String checkOutTime;
  final String startText;
  final String endText;
  final int nights;
  final int rooms;
  final int adults;
  final int children;
  final int guests;
  final String fullName;
  final String phone;
  final String email;
  final BookingLocationInfo location;
  final BookingOtpState otp1;
  final BookingOtpState otp2;
  final BookingPaymentSummary payment;
  final BookingHostInfo host;
  final String cancellationPolicy;
  final String createdAt;
  final String updatedAt;

  const StayEventBookingDetails({
    this.id = '',
    this.bookingId = '',
    this.confirmId = '',
    this.kind = 'stay',
    this.status = '',
    this.bookingApprovalStatus = '',
    this.rejectionReason = '',
    this.cancellationReason = '',
    this.propertyId = '',
    this.propertyName = '',
    this.propertyType = '',
    this.image = '',
    this.unitId = '',
    this.unitName = '',
    this.selectedUnits = const [],
    this.eventType = '',
    this.bookingDate = '',
    this.checkIn = '',
    this.checkOut = '',
    this.checkInTime = '',
    this.checkOutTime = '',
    this.startText = '',
    this.endText = '',
    this.nights = 0,
    this.rooms = 0,
    this.adults = 0,
    this.children = 0,
    this.guests = 0,
    this.fullName = '',
    this.phone = '',
    this.email = '',
    this.location = const BookingLocationInfo(),
    this.otp1 = const BookingOtpState(),
    this.otp2 = const BookingOtpState(),
    this.payment = const BookingPaymentSummary(),
    this.host = const BookingHostInfo(),
    this.cancellationPolicy = '',
    this.createdAt = '',
    this.updatedAt = '',
  });

  bool get isEvent {
    final k = kind.toLowerCase();
    return k == 'event' || k == 'banquet';
  }

  bool get canCancel {
    final s = status.toLowerCase();
    return s == 'pending' || s == 'confirmed' || s == 'upcoming';
  }

  StayEventBookingDetails copyWith({
    String? status,
    BookingOtpState? otp1,
    BookingOtpState? otp2,
  }) =>
      StayEventBookingDetails(
        id: id,
        bookingId: bookingId,
        confirmId: confirmId,
        kind: kind,
        status: status ?? this.status,
        bookingApprovalStatus: bookingApprovalStatus,
        rejectionReason: rejectionReason,
        cancellationReason: cancellationReason,
        propertyId: propertyId,
        propertyName: propertyName,
        propertyType: propertyType,
        image: image,
        unitId: unitId,
        unitName: unitName,
        selectedUnits: selectedUnits,
        eventType: eventType,
        bookingDate: bookingDate,
        checkIn: checkIn,
        checkOut: checkOut,
        checkInTime: checkInTime,
        checkOutTime: checkOutTime,
        startText: startText,
        endText: endText,
        nights: nights,
        rooms: rooms,
        adults: adults,
        children: children,
        guests: guests,
        fullName: fullName,
        phone: phone,
        email: email,
        location: location,
        otp1: otp1 ?? this.otp1,
        otp2: otp2 ?? this.otp2,
        payment: payment,
        host: host,
        cancellationPolicy: cancellationPolicy,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  factory StayEventBookingDetails.fromJson(Map<String, dynamic> b) {
    final otpMap = _map(b['otp']);
    final units = (b['selectedUnits'] as List?)
            ?.whereType<Map>()
            .map((e) => BookingSelectedUnit.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        const <BookingSelectedUnit>[];

    return StayEventBookingDetails(
      id: _s(b['_id']),
      bookingId: _s(b['bookingId']),
      confirmId: _s(b['confirmId']),
      kind: _s(b['kind']).isNotEmpty ? _s(b['kind']).toLowerCase() : 'stay',
      status: _s(b['status']).toLowerCase(),
      bookingApprovalStatus: _s(b['bookingApprovalStatus']),
      rejectionReason: _s(b['rejectionReason']),
      cancellationReason: _s(b['cancellationReason']),
      propertyId: _s(b['propertyId']),
      propertyName: _s(b['propertyName']),
      propertyType: _s(b['propertyType']),
      image: _s(b['image']),
      unitId: _s(b['unitId']),
      unitName: _s(b['unitName']),
      selectedUnits: units,
      eventType: _s(b['eventType']),
      bookingDate: _s(b['bookingDate']),
      checkIn: _s(b['checkIn']),
      checkOut: _s(b['checkOut']),
      checkInTime: _s(b['checkInTime']),
      checkOutTime: _s(b['checkOutTime']),
      startText: _s(b['startText']),
      endText: _s(b['endText']),
      nights: _i(b['nights']),
      rooms: _i(b['rooms']),
      adults: _i(b['adults']),
      children: _i(b['children']),
      guests: _i(b['guests']),
      fullName: _s(b['fullName']),
      phone: _s(b['phone']),
      email: _s(b['email']),
      location: BookingLocationInfo.fromJson(_map(b['location'])),
      otp1: BookingOtpState.fromJson(_map(otpMap['otp1'])),
      otp2: BookingOtpState.fromJson(_map(otpMap['otp2'])),
      payment: BookingPaymentSummary.fromJson(_map(b['payment'])),
      host: BookingHostInfo.fromJson(_map(b['host'])),
      cancellationPolicy: _s(b['cancellationPolicy']),
      createdAt: _s(b['createdAt']),
      updatedAt: _s(b['updatedAt']),
    );
  }
}

class BookingSelectedUnit {
  final String unitId;
  final String unitName;
  final int roomsBooked;
  final int occupancyGuests;

  const BookingSelectedUnit({
    this.unitId = '',
    this.unitName = '',
    this.roomsBooked = 0,
    this.occupancyGuests = 0,
  });

  factory BookingSelectedUnit.fromJson(Map<String, dynamic> j) => BookingSelectedUnit(
        unitId: _s(j['unitId']),
        unitName: _s(j['unitName']),
        roomsBooked: _i(j['roomsBooked']),
        occupancyGuests: _i(j['occupancyGuests']),
      );
}

class BookingLocationInfo {
  final String address;
  final String city;
  final String state;
  final String pincode;
  final double? latitude;
  final double? longitude;
  final bool isExactVisible;

  const BookingLocationInfo({
    this.address = '',
    this.city = '',
    this.state = '',
    this.pincode = '',
    this.latitude,
    this.longitude,
    this.isExactVisible = false,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  factory BookingLocationInfo.fromJson(Map<String, dynamic> j) => BookingLocationInfo(
        address: _s(j['address']),
        city: _s(j['city']),
        state: _s(j['state']),
        pincode: _s(j['pincode']),
        latitude: _nullableDouble(j['latitude']),
        longitude: _nullableDouble(j['longitude']),
        isExactVisible: j['isExactVisible'] == true,
      );
}

class BookingOtpState {
  final bool triggered;
  final String code;
  final bool verified;
  final String triggeredAt;
  final String verifiedAt;

  const BookingOtpState({
    this.triggered = false,
    this.code = '',
    this.verified = false,
    this.triggeredAt = '',
    this.verifiedAt = '',
  });

  factory BookingOtpState.fromJson(Map<String, dynamic> j) => BookingOtpState(
        triggered: j['triggered'] == true,
        code: _s(j['code']),
        verified: j['verified'] == true,
        triggeredAt: _s(j['triggeredAt']),
        verifiedAt: _s(j['verifiedAt']),
      );
}

class BookingPaymentSummary {
  final double roomPriceTotal;
  final double taxAmount;
  final double discountAmount;
  final double totalAmount;
  final double advanceAmount;
  final double remainingAmount;
  final String balanceDueOn;
  final String paymentMethod;
  final String paymentStatus;
  final PendingPaymentRequest? pendingPaymentRequest;
  final List<BookingPaymentRecord> payments;

  const BookingPaymentSummary({
    this.roomPriceTotal = 0,
    this.taxAmount = 0,
    this.discountAmount = 0,
    this.totalAmount = 0,
    this.advanceAmount = 0,
    this.remainingAmount = 0,
    this.balanceDueOn = '',
    this.paymentMethod = '',
    this.paymentStatus = '',
    this.pendingPaymentRequest,
    this.payments = const [],
  });

  factory BookingPaymentSummary.fromJson(Map<String, dynamic> j) {
    final pendingRaw = j['pendingPaymentRequest'];
    final paymentsList = (j['payments'] as List?)
            ?.whereType<Map>()
            .map((e) => BookingPaymentRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        const <BookingPaymentRecord>[];

    return BookingPaymentSummary(
      roomPriceTotal: _d(j['roomPriceTotal']),
      taxAmount: _d(j['taxAmount']),
      discountAmount: _d(j['discountAmount']),
      totalAmount: _d(j['totalAmount']),
      advanceAmount: _d(j['advanceAmount']),
      remainingAmount: _d(j['remainingAmount']),
      balanceDueOn: _s(j['balanceDueOn']),
      paymentMethod: _s(j['paymentMethod']),
      paymentStatus: _s(j['paymentStatus']),
      pendingPaymentRequest: pendingRaw is Map
          ? PendingPaymentRequest.fromJson(Map<String, dynamic>.from(pendingRaw))
          : null,
      payments: paymentsList,
    );
  }
}

class PendingPaymentRequest {
  final String requestId;
  final String kind;
  final double amount;
  final String method;
  final String status;
  final String requestedAt;

  const PendingPaymentRequest({
    this.requestId = '',
    this.kind = '',
    this.amount = 0,
    this.method = '',
    this.status = '',
    this.requestedAt = '',
  });

  factory PendingPaymentRequest.fromJson(Map<String, dynamic> j) => PendingPaymentRequest(
        requestId: _s(j['requestId']),
        kind: _s(j['kind']),
        amount: _d(j['amount']),
        method: _s(j['method']),
        status: _s(j['status']),
        requestedAt: _s(j['requestedAt']),
      );
}

class BookingPaymentRecord {
  final String paymentId;
  final String kind;
  final double amount;
  final String method;
  final String status;
  final String paidAt;

  const BookingPaymentRecord({
    this.paymentId = '',
    this.kind = '',
    this.amount = 0,
    this.method = '',
    this.status = '',
    this.paidAt = '',
  });

  factory BookingPaymentRecord.fromJson(Map<String, dynamic> j) => BookingPaymentRecord(
        paymentId: _s(j['paymentId']),
        kind: _s(j['kind']),
        amount: _d(j['amount']),
        method: _s(j['method']),
        status: _s(j['status']),
        paidAt: _s(j['paidAt']),
      );
}

class BookingHostInfo {
  final String hostId;
  final String name;
  final String phone;

  const BookingHostInfo({
    this.hostId = '',
    this.name = '',
    this.phone = '',
  });

  factory BookingHostInfo.fromJson(Map<String, dynamic> j) => BookingHostInfo(
        hostId: _s(j['hostId']),
        name: _s(j['name']),
        phone: _s(j['phone']),
      );
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

String _s(dynamic v) {
  if (v == null) return '';
  final s = v.toString().trim();
  return s.toLowerCase() == 'null' ? '' : s;
}

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

double? _nullableDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}
