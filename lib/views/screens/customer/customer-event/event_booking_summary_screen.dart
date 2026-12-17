// Figma: 1:2960 (Booking summary & 50% advance payment)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
import '../customer-common/booking_awaiting_approval_screen.dart';
import 'event_booking_confirmed_screen.dart';
import 'event_host_chat_screen.dart';

/// Screen 9: Booking Summary, Coupons & 50% Advance Payment.
class EventBookingSummaryScreen extends StatefulWidget {
  final String bookingId;

  const EventBookingSummaryScreen({super.key, required this.bookingId});

  @override
  State<EventBookingSummaryScreen> createState() =>
      _EventBookingSummaryScreenState();
}

class _EventBookingSummaryScreenState extends State<EventBookingSummaryScreen> {
  EventSummaryModel? _summary;
  List<EventCoupon> _coupons = [];
  bool _loading = true;
  String? _error;
  bool _termsAccepted = false;
  bool _paying = false;
  bool _showAllCoupons = false;
  final _couponCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        EventApiService.getBookingSummary(widget.bookingId),
        EventApiService.getCoupons().catchError((_) => <EventCoupon>[]),
      ]);
      if (!mounted) return;
      final summary = results[0] as EventSummaryModel;
      setState(() {
        _summary = summary;
        _coupons = results[1] as List<EventCoupon>;
        _termsAccepted = summary.termsAgreed;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _applyCoupon(String code) async {
    if (code.trim().isEmpty) return;
    try {
      await EventApiService.applyCoupon(widget.bookingId, code.trim());
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Coupon $code applied')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _payAndConfirm() async {
    if (!_termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the terms & conditions.')),
      );
      return;
    }
    setState(() => _paying = true);
    try {
      final initRes = await EventApiService.initiatePayment(widget.bookingId);
      // Confirm booking with order details (mock or Razorpay checkout result)
      final confirmRes = await EventApiService.confirmBooking(widget.bookingId, {
        'termsAccepted': true,
        'paymentMethod': 'RAZORPAY',
        'razorpayOrderId': initRes.razorpayOrderId,
        'razorpayPaymentId':
            initRes.isMock ? 'pay_mock_${DateTime.now().millisecondsSinceEpoch}' : '',
        'razorpaySignature': initRes.isMock ? 'sig_mock' : '',
      });
      if (!mounted) return;
      final approvalStatus =
          (confirmRes['bookingApprovalStatus'] ?? '').toString().toLowerCase();
      final status = (confirmRes['status'] ?? '').toString().toLowerCase();
      final requiresApproval = confirmRes['requiresHostApproval'] == true ||
          confirmRes['bookingMode'] == 'review_request' ||
          approvalStatus == 'pending' ||
          approvalStatus == 'pending_approval' ||
          status == 'pending_approval' ||
          status == 'awaiting_host';
      final conversationId =
          (confirmRes['conversationId'] ?? '').toString().trim();
      if (requiresApproval) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (ctx) => BookingAwaitingApprovalScreen(
              bookingId: widget.bookingId,
              conversationId: conversationId,
              onMessageHost: conversationId.isNotEmpty
                  ? () {
                      Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => EventHostChatScreen(
                            conversationId: conversationId,
                            bookingId: widget.bookingId,
                            propertyId:
                                _summary?.property['propertyId']?.toString(),
                            propertyTitle: (_summary?.property['name'] ??
                                    _summary?.property['title'])
                                ?.toString(),
                            initialDetails: _summary?.eventSummary,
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
        MaterialPageRoute(
          builder: (_) =>
              EventBookingConfirmedScreen(bookingId: widget.bookingId),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        title: const Text('Booking Summary',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _summary == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error ?? 'Failed to load summary',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        CustomButton(text: 'Retry', onPressed: _loadData),
                      ],
                    ),
                  ),
                )
              : _buildBody(_summary!),
    );
  }

  Widget _buildBody(EventSummaryModel s) {
    final rawName = (s.property['name'] ?? '').toString().trim();
    final rawHall = (s.property['hallType'] ?? '').toString().trim();
    final propName = rawName.isNotEmpty
        ? rawName
        : (rawHall.isNotEmpty ? rawHall : 'Event Venue');
    final city = (s.property['city'] ?? '').toString().trim();
    final rating = (s.property['rating'] ?? 4.5).toString();
    final reviewCount = (s.property['reviewCount'] ?? 0).toString();
    final imageUrl = (s.property['image'] ?? '').toString().trim();
    final eventType = (s.eventSummary['eventType'] ?? 'Event').toString();
    final timeWindow = (s.eventSummary['timeWindow'] ?? '—').toString();
    final guests = (s.eventSummary['guests'] ?? 0).toString();
    final decoration = s.eventSummary['decorationIncluded'] == true ? 'Included' : 'Not interested';
    final djSound = s.eventSummary['djSoundIncluded'] == true ? 'Included' : 'Not included';
    final vegPlates = (s.eventSummary['vegPlates'] ?? 0).toString();
    final nonVegPlates = (s.eventSummary['nonVegPlates'] ?? 0).toString();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDCD8EE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: imageUrl.isNotEmpty
                              ? Image.network(
                                  imageUrl,
                                  width: 88,
                                  height: 66,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _imageFallback(),
                                )
                              : _imageFallback(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(propName,
                                  style: const TextStyle(
                                      fontSize: 15, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  if (city.isNotEmpty) ...[
                                    Flexible(
                                      child: Text(city,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12, color: AppColors.textSecondary)),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  const Icon(Icons.star_rounded,
                                      size: 14, color: Color(0xFFFF6D00)),
                                  const SizedBox(width: 2),
                                  Text('$rating ($reviewCount reviews)',
                                      style: const TextStyle(
                                          fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                              if (rawHall.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text('Hall type : $rawHall',
                                    style: const TextStyle(
                                        fontSize: 12, color: AppColors.textPrimary)),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _specRow(Icons.access_time_rounded, 'Event : $eventType'),
                    _specRow(Icons.calendar_today_outlined, 'Time : $timeWindow'),
                    _specRow(Icons.people_outline_rounded, 'Guest : $guests Guest'),
                    _specRow(Icons.auto_awesome_outlined, 'Decoration : $decoration'),
                    _specRow(Icons.music_note_outlined, 'DJ / Sounds : $djSound'),
                    _specRow(Icons.restaurant_outlined, 'Veg Plate : $vegPlates'),
                    _specRow(Icons.restaurant_menu_outlined, 'Non-Veg Plate : $nonVegPlates'),
                    const SizedBox(height: 10),
                    Text(
                      '₹${s.subtotal.toInt()} + ₹${s.taxesAndCharges.toInt()} taxes and charges',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Apply Coupon',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        if (_coupons.isNotEmpty)
                          GestureDetector(
                            onTap: () => setState(() => _showAllCoupons = !_showAllCoupons),
                            child: const Row(
                              children: [
                                Text('See All',
                                    style: TextStyle(
                                        fontSize: 12, color: AppColors.textSecondary)),
                                Icon(Icons.chevron_right_rounded,
                                    size: 16, color: AppColors.textSecondary),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F1FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Icon(Icons.local_offer_rounded,
                                size: 18, color: AppColors.primary),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _couponCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Enter Coupon Code',
                                hintStyle: TextStyle(
                                    fontSize: 12.5, color: AppColors.textSecondary),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(82, 44),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () => _applyCoupon(_couponCtrl.text),
                            child: const Text('Apply'),
                          ),
                        ],
                      ),
                    ),
                    if (s.couponCode.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'Coupon ${s.couponCode} applied',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                    if (_showAllCoupons && _coupons.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _coupons
                            .map((c) => ActionChip(
                                  label: Text(c.code),
                                  onPressed: () {
                                    _couponCtrl.text = c.code;
                                    _applyCoupon(c.code);
                                  },
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDCD8EE)),
                ),
                child: Column(
                  children: [
                    _row('Grand Total', '₹ ${s.grandTotal.toInt()}', bold: true),
                    _row('Pay Now (${s.payNowPercentage}%)',
                        '₹ ${s.payNowAmount.toInt()}',
                        bold: true),
                    _row('Pay at venue', '₹ ${s.payAtVenueAmount.toInt()}'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _termsAccepted,
                      activeColor: AppColors.primary,
                      onChanged: (v) => setState(() => _termsAccepted = v ?? false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Agree to booking terms & cancellation policy',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, MediaQuery.of(context).padding.bottom + 14),
          child: CustomButton(
            text: _paying ? 'Processing...' : 'Continue',
            onPressed: _paying ? () {} : _payAndConfirm,
          ),
        ),
      ],
    );
  }

  Widget _imageFallback() => Container(
        width: 88,
        height: 66,
        color: const Color(0xFFF3F1FA),
        child: const Icon(Icons.apartment_rounded, color: AppColors.primary),
      );

  Widget _specRow(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F1FA),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 13, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary)),
            ),
          ],
        ),
      );

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600)),
        ],
      ),
    );
  }
}
