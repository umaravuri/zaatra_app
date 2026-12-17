// Figma: 1:2780 (Booking Summary - stay)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_static_data.dart';
import '../../../../models/stay/promotion.dart';
import '../../../../models/stay/stay_booking_session.dart';
import '../../../../models/stay/stay_quote.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';
import '../customer-common/booking_awaiting_approval_screen.dart';
import 'stay_booking_confirmed_screen.dart';
import 'stay_host_chat_screen.dart';

/// "Booking Summary": property, dates, coupon, totals. Totals come from
/// `POST /bookings/calculate-stay`; Continue calls `POST /bookings/stay`
/// with `paymentMethod: PAY_AT_PROPERTY`.
class StayBookingSummaryScreen extends StatefulWidget {
  final StayBookingSession session;
  const StayBookingSummaryScreen({super.key, required this.session});

  @override
  State<StayBookingSummaryScreen> createState() => _StayBookingSummaryScreenState();
}

class _StayBookingSummaryScreenState extends State<StayBookingSummaryScreen> {
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  final _coupon = TextEditingController();
  late StayBookingSession _session;
  bool _agreed = true;
  bool _expanded = false;
  bool _working = false;
  String? _couponMessage;
  String? _error;

  @override
  void initState() {
    super.initState();
    _session = widget.session;
    _coupon.text = _session.couponCode;
    if (_session.quote == null) _requote();
  }

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  StayQuote? get _quote => _session.quote;

  Future<void> _requote({String? coupon}) async {
    final next = _session.copyWith(couponCode: coupon ?? _session.couponCode);
    setState(() {
      _working = true;
      _error = null;
    });
    final res = await CustomerStayService.calculateStay(next);
    if (!mounted) return;
    setState(() {
      _working = false;
      if (res.ok) {
        _session = next.copyWith(quote: res.data);
        if (coupon != null) {
          // An invalid coupon is a 200 with discountAmount 0 and a message.
          _couponMessage = res.data!.couponMessage;
        }
      } else {
        _error = res.message;
      }
    });
  }

  Future<void> _showCoupons() async {
    final res = await CustomerStayService.getStayCoupons();
    if (!mounted) return;
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message ?? 'Could not load coupons')));
      return;
    }
    final picked = await showModalBottomSheet<Promotion>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: res.data!.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(32),
                child: Text('No coupons are available right now.', textAlign: TextAlign.center),
              )
            : ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  for (final p in res.data!)
                    ListTile(
                      title: Text(p.code, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(p.title ?? p.description ?? ''),
                      onTap: () => Navigator.pop(ctx, p),
                    ),
                ],
              ),
      ),
    );
    if (picked != null) {
      _coupon.text = picked.code;
      _requote(coupon: picked.code);
    }
  }

  Future<void> _book() async {
    setState(() {
      _working = true;
      _error = null;
    });
    final res = await CustomerStayService.createStayBooking(_session);
    if (!mounted) return;
    setState(() => _working = false);
    if (!res.ok) {
      setState(() => _error = res.message);
      return;
    }
    final result = res.data!;
    final convId = result.conversationId?.trim() ?? '';
    final bId = result.bookingId ?? result.booking.bookingId;
    if (result.isReviewRequest) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => BookingAwaitingApprovalScreen(
            bookingId: bId,
            conversationId: convId,
            onMessageHost: convId.isNotEmpty
                ? () {
                    Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) => StayHostChatScreen(
                          conversationId: convId,
                          bookingId: bId,
                          propertyId: _session.propertyId,
                          propertyTitle: _session.propertyTitle,
                          session: _session,
                        ),
                      ),
                    );
                  }
                : null,
          ),
        ),
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => StayBookingConfirmedScreen(session: _session, result: result)),
    );
  }

  String _fmtDate(DateTime? d, String? time) =>
      d == null ? '' : '${d.day} ${_months[d.month - 1]} ${time != null ? ', $time' : ''}';

  @override
  Widget build(BuildContext context) {
    final s = _session;
    final q = _quote;
    final nights = q?.nights ?? s.query.nights;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: bookingAppBar(context, 'Booking Summary'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          BookingSummaryCard(
            children: [
              Row(
                children: [
                  if (s.propertyImage != null) ...[
                    BookingImage(path: s.propertyImage!, width: 96, height: 66),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.propertyTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Row(children: [
                          if (s.propertyCity != null)
                            Text(s.propertyCity!,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          if (s.rating != null) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.star_rounded, size: 14, color: Colors.grey),
                            Text(' ${s.reviewsCount != null ? '(${s.reviewsCount} reviews)' : ''}',
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Check in : ${_fmtDate(s.query.checkIn, s.checkInTime)}', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              Text('Check out : ${_fmtDate(s.query.checkOut, s.checkOutTime)}', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: kBookingChipBg, borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${nights ?? '-'} ${nights == 1 ? 'Night' : 'Nights'} , ${s.totalRooms} ${s.totalRooms == 1 ? 'Room' : 'Rooms'} , ${s.query.adults} ${s.query.adults == 1 ? 'Adult' : 'Adults'}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 22),
                    ],
                  ),
                ),
              ),
              if (_expanded)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    [
                      '${s.query.children} ${s.query.children == 1 ? 'Child' : 'Children'}',
                      for (final u in q?.selectedUnits ?? s.selectedUnits)
                        '${u.roomsBooked}x ${u.unitName ?? 'Room'}',
                    ].join('  •  '),
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              if (q?.roomPriceTotal != null) ...[
                const SizedBox(height: 12),
                Text(
                  q?.taxesAndCharges != null ? ' + ₹${q!.taxesAndCharges!.round()} taxes and charges' : '',
                  style: const TextStyle(fontSize: 12, color: AppColors.primary),
                ),
              ],
              const SizedBox(height: 14),
              CouponRow(
                controller: _coupon,
                appliedMessage: _couponMessage,
                onSeeAll: _showCoupons,
                onApply: _working || _coupon.text.trim().isEmpty
                    ? () {
                        if (_coupon.text.trim().isEmpty) {
                          setState(() => _couponMessage = null);
                        }
                      }
                    : () => _requote(coupon: _coupon.text.trim()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          BookingSummaryCard(
            children: [
              if (q?.discountAmount != null && q!.discountAmount! > 0)
                BookingPriceLine(label: 'Discount', value: '- ${formatRupees(q.discountAmount!)}'),
              if (q?.totalAmount != null) BookingPriceLine(label: 'Ground Total', value: formatRupees(q!.totalAmount!)),
              if (q?.advanceAmount != null)
                BookingPriceLine(
                  label: 'Pay Now${q!.advancePercentage != null ? ' (${q.advancePercentage!.round()}%)' : ''}',
                  value: formatRupees(q.advanceAmount!),
                ),
              if (q?.remainingAmount != null)
                BookingPriceLine(label: 'Pay at venue', value: formatRupees(q!.remainingAmount!)),
              if (q == null && _working)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Checkbox(
                value: _agreed,
                activeColor: AppColors.textPrimary,
                onChanged: (v) => setState(() => _agreed = v ?? false),
              ),
              const Expanded(
                child: Text(
                  'Agree to booking terms & cancellation policy',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 60),
          CustomButton(
            text: _working ? 'Please wait...' : 'Continue',
            onPressed: (!_agreed || _working || q == null) ? null : _book,
          ),
        ],
      ),
    );
  }
}
