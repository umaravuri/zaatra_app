// Figma: 1:2960 (Booking summary & 50% advance payment)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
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
        EventApiService.getCoupons(),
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
      final requiresApproval = confirmRes['requiresHostApproval'] == true ||
          confirmRes['bookingMode'] == 'review_request';
      final conversationId =
          (confirmRes['conversationId'] ?? '').toString().trim();
      if (requiresApproval && conversationId.isNotEmpty) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => EventHostChatScreen(
              conversationId: conversationId,
              bookingId: widget.bookingId,
              propertyId: _summary?.property['propertyId']?.toString(),
              propertyTitle: (_summary?.property['name'] ??
                      _summary?.property['title'])
                  ?.toString(),
              initialDetails: _summary?.eventSummary,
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
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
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
    final propName = (s.property['name'] ?? 'Event Venue').toString();
    final eventDate = (s.eventSummary['date'] ?? '').toString();
    final timeWindow = (s.eventSummary['timeWindow'] ?? '').toString();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(propName,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('$eventDate • $timeWindow',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _couponCtrl,
                      decoration: InputDecoration(
                        hintText: 'Enter coupon code',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _applyCoupon(_couponCtrl.text),
                    child: const Text('Apply'),
                  ),
                ],
              ),
              if (_coupons.isNotEmpty) ...[
                const SizedBox(height: 10),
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
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFEFEDF6)),
                ),
                child: Column(
                  children: [
                    _row('Subtotal', '₹${s.subtotal.toInt()}'),
                    _row('Taxes & Charges', '₹${s.taxesAndCharges.toInt()}'),
                    if (s.discountAmount > 0)
                      _row('Discount (${s.couponCode})',
                          '- ₹${s.discountAmount.toInt()}'),
                    const Divider(),
                    _row('Grand Total', '₹${s.grandTotal.toInt()}', bold: true),
                    _row('Pay Now (${s.payNowPercentage}%)',
                        '₹${s.payNowAmount.toInt()}',
                        bold: true),
                    _row('Pay at Venue', '₹${s.payAtVenueAmount.toInt()}'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('I accept the terms and conditions',
                    style: TextStyle(fontSize: 13)),
                value: _termsAccepted,
                onChanged: (v) => setState(() => _termsAccepted = v ?? false),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFEFEDF6))),
          ),
          child: CustomButton(
            text: _paying
                ? 'Processing...'
                : 'Pay ₹${s.payNowAmount.toInt()} & Confirm',
            onPressed: _paying ? () {} : _payAndConfirm,
          ),
        ),
      ],
    );
  }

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
