import 'stay_availability.dart';
import 'stay_json.dart';

/// `calculation` object of `POST /api/bookings/calculate-stay`.
/// An invalid coupon is a normal 200 response with `discountAmount: 0` and a
/// [couponMessage]; it is not an error.
class StayQuote {
  final int? nights;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int? rooms;
  final List<SelectedUnitLine> selectedUnits;
  final bool? requiresHostApproval;
  final num? pricePerNight;
  final num? roomPriceTotal;
  final num? cleaningFee;
  final num? serviceFee;
  final num? taxPercent;
  final num? taxAmount;
  final num? taxesAndCharges;
  final num? subtotal;
  final String? couponCode;
  final num? discountAmount;
  final String? couponMessage;
  final num? totalAmount;
  final num? advancePercentage;
  final num? advanceAmount;
  final num? remainingAmount;
  final Map<String, dynamic>? appliedCoupon;

  // From the `property` object next to `calculation`.
  final Map<String, dynamic> property;

  const StayQuote({
    this.nights,
    this.checkIn,
    this.checkOut,
    this.rooms,
    this.selectedUnits = const [],
    this.requiresHostApproval,
    this.pricePerNight,
    this.roomPriceTotal,
    this.cleaningFee,
    this.serviceFee,
    this.taxPercent,
    this.taxAmount,
    this.taxesAndCharges,
    this.subtotal,
    this.couponCode,
    this.discountAmount,
    this.couponMessage,
    this.totalAmount,
    this.advancePercentage,
    this.advanceAmount,
    this.remainingAmount,
    this.appliedCoupon,
    this.property = const {},
  });

  bool get couponApplied => appliedCoupon != null && (discountAmount ?? 0) > 0;

  factory StayQuote.fromResponse(Map<String, dynamic> res) {
    final c = StayJson.map(res['calculation']);
    return StayQuote(
      nights: StayJson.integer(c['nights']),
      checkIn: StayJson.date(c['checkIn']),
      checkOut: StayJson.date(c['checkOut']),
      rooms: StayJson.integer(c['rooms']),
      selectedUnits: StayJson.maps(c['selectedUnits']).map(SelectedUnitLine.fromJson).toList(),
      requiresHostApproval: StayJson.boolean(c['requiresHostApproval']),
      pricePerNight: StayJson.number(c['pricePerNight']),
      roomPriceTotal: StayJson.number(c['roomPriceTotal']),
      cleaningFee: StayJson.number(c['cleaningFee']),
      serviceFee: StayJson.number(c['serviceFee']),
      taxPercent: StayJson.number(c['taxPercent']),
      taxAmount: StayJson.number(c['taxAmount']),
      taxesAndCharges: StayJson.number(c['taxesAndCharges']),
      subtotal: StayJson.number(c['subtotal']),
      couponCode: StayJson.str(c['couponCode']),
      discountAmount: StayJson.number(c['discountAmount']),
      couponMessage: StayJson.str(c['couponMessage']),
      totalAmount: StayJson.number(c['totalAmount']),
      advancePercentage: StayJson.number(c['advancePercentage']),
      advanceAmount: StayJson.number(c['advanceAmount']),
      remainingAmount: StayJson.number(c['remainingAmount']),
      appliedCoupon: c['appliedCoupon'] is Map ? StayJson.map(c['appliedCoupon']) : null,
      property: StayJson.map(res['property']),
    );
  }
}
