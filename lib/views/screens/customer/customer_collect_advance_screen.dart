import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../core/constants/razorpay_config.dart';
import '../../../services/api_service.dart';
import '../../../services/auth_service.dart';

const _kPurple = Color(0xFF5E42C2);
const _kInk = Color(0xFF1E1E24);
const _kBorder = Color(0xFFE5E4ED);

class CustomerCollectAdvanceScreen extends StatefulWidget {
  const CustomerCollectAdvanceScreen({
    super.key,
    required this.bookingId,
    required this.requestId,
    required this.amount,
    this.propertyName = '',
  });

  final String bookingId;
  final String requestId;
  final double amount;
  final String propertyName;

  @override
  State<CustomerCollectAdvanceScreen> createState() => _CustomerCollectAdvanceScreenState();
}

class _CustomerCollectAdvanceScreenState extends State<CustomerCollectAdvanceScreen> {
  static const _methods = [
    ('UPI', Icons.account_balance_wallet_outlined),
    ('Credit/debit card', Icons.credit_card_rounded),
    ('Net Banking', Icons.account_balance_rounded),
    ('Cash', Icons.payments_outlined),
    ('Pay later', Icons.access_time_rounded),
  ];

  late final Razorpay _razorpay;
  String _selected = 'UPI';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onRazorpaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onRazorpayError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _onRazorpaySuccess(PaymentSuccessResponse response) async {
    try {
      final res = await ApiService.post('/payments/verify', {
        'bookingId': widget.bookingId,
        'paymentRequestId': widget.requestId,
        'razorpay_order_id': response.orderId,
        'razorpay_payment_id': response.paymentId,
        'razorpay_signature': response.signature,
      });
      if (!mounted) return;
      setState(() => _loading = false);
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Advance payment successful')),
        );
        Navigator.pop(context, true);
      } else {
        _showError('${res['message'] ?? 'Payment verification failed'}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError('Payment verification failed: $e');
    }
  }

  void _onRazorpayError(PaymentFailureResponse response) {
    if (!mounted) return;
    setState(() => _loading = false);
    _showError(response.message ?? 'Payment cancelled or failed');
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _continue() async {
    if (_loading) return;
    if (_selected == 'Pay later') {
      Navigator.pop(context, false);
      return;
    }

    setState(() => _loading = true);
    if (_selected == 'Cash') {
      try {
        final res = await ApiService.post(
          '/bookings/${widget.bookingId}/payment-requests/${widget.requestId}/cash-intent',
          {'method': 'Cash'},
        );
        if (!mounted) return;
        setState(() => _loading = false);
        if (res['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Host notified that you will pay in Cash')),
          );
          Navigator.pop(context, true);
        } else {
          _showError('${res['message'] ?? 'Could not record cash preference'}');
        }
      } catch (e) {
        if (!mounted) return;
        setState(() => _loading = false);
        _showError('Could not record cash preference: $e');
      }
      return;
    }

    try {
      final orderRes = await ApiService.post(
        '/bookings/${widget.bookingId}/payment-requests/${widget.requestId}/pay',
        {'method': _selected},
      );
      if (!mounted) return;
      if (orderRes['success'] != true) {
        setState(() => _loading = false);
        _showError('${orderRes['message'] ?? 'Could not initiate payment'}');
        return;
      }

      final user = await AuthService.getCurrentUser();
      final orderId = (orderRes['orderId'] ?? orderRes['order_id'] ?? '').toString();
      final keyId = (orderRes['keyId'] ?? RazorpayConfig.keyId).toString();
      final amountPaise = orderRes['amount'] ?? (widget.amount * 100).round();

      _razorpay.open({
        'key': keyId,
        'amount': amountPaise,
        if (orderId.isNotEmpty) 'order_id': orderId,
        'name': RazorpayConfig.businessName,
        'description': widget.propertyName.isEmpty ? 'Advance Payment' : widget.propertyName,
        'prefill': {
          'contact': '${user?['phone'] ?? user?['mobile'] ?? ''}',
          'email': '${user?['email'] ?? ''}',
        },
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError('Could not launch Razorpay: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.7,
                child: Image.asset(
                  'assets/images/image 31.png',
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, size: 28, color: _kInk),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          'Collect advance',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: _kInk),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFD99026), Color(0xFF6B420D)],
                          ),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 22,
                              backgroundColor: Color(0xFFFFD54F),
                              child: Text('₹', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF6B420D))),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Advance amount',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                                ),
                                Text(
                                  '₹ ${widget.amount.round()}',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Select Payment Method',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kInk),
                      ),
                      const SizedBox(height: 12),
                      for (final (label, icon) in _methods)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            onTap: () => setState(() => _selected = label),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _selected == label ? _kPurple : _kBorder,
                                  width: _selected == label ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(icon, size: 22, color: const Color(0xFF6E6E82)),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: _kInk),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded, color: _kInk),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _continue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        _loading ? 'Processing...' : 'Continue',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
