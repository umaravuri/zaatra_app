import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/host_booking_model.dart';
import '../../../services/host_api_service.dart';
import '../../../services/ride_socket_service.dart';
import 'host_bookings_list_screen.dart' show formatInr;
import 'host_cancel_booking_screen.dart';
import 'host_collect_payment_screen.dart';
import 'host_otp_confirm_screen.dart';
import 'host_payment_history_screen.dart';
import 'host_payment_success_screen.dart';
import 'widgets/host_components.dart';

const _purple = Color(0xFF5E42C2);
const _ink = Color(0xFF1E1E24);
const _grey = Color(0xFF757585);
const _border = Color(0xFFE5E4ED);

/// Figma: frame 1228744531 (node 1:4141)
class HostBookingDetailsScreen extends StatefulWidget {
  const HostBookingDetailsScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<HostBookingDetailsScreen> createState() => _HostBookingDetailsScreenState();
}

class _HostBookingDetailsScreenState extends State<HostBookingDetailsScreen> {
  bool _loading = true;
  String? _error;
  HostBooking? _booking;
  bool _changed = false;
  bool _requestingAdvance = false;
  bool _triggeringOtp = false;
  final _advanceCtrl = TextEditingController();
  Timer? _pollTimer;
  double? _lastKnownPaid;

  @override
  void initState() {
    super.initState();
    _load(initial: true);
    _initSocket();
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted) return;
      final st = _booking?.paymentStatus.toLowerCase();
      if (RideSocketService.socket?.connected != true &&
          (st == 'pending' || st == 'cash_selected')) {
        _load(silent: true);
      }
    });
  }

  Future<void> _initSocket() async {
    await RideSocketService.ensureConnected();
    if (!mounted) return;
    RideSocketService.socket?.off('booking:payment_updated', _onPaymentUpdated);
    RideSocketService.socket?.on('booking:payment_updated', _onPaymentUpdated);
  }

  void _onPaymentUpdated(dynamic data) {
    if (!mounted || data is! Map) return;
    final map = Map<String, dynamic>.from(data);
    final id = (map['bookingId'] ?? map['id'] ?? '').toString().trim();
    if (id.isNotEmpty && id != widget.bookingId && id != _booking?.id) return;
    _load(silent: true, socketEvent: map);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    RideSocketService.socket?.off('booking:payment_updated', _onPaymentUpdated);
    _advanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({
    bool initial = false,
    bool silent = false,
    Map<String, dynamic>? socketEvent,
  }) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final res = await HostApiService.getBooking(widget.bookingId);
    if (!mounted) return;
    if (res['success'] == true && res['booking'] is Map) {
      final parsed =
          HostBooking.fromMap(Map<String, dynamic>.from(res['booking'] as Map));
      final newPaid = parsed.paid > 0 ? parsed.paid : parsed.advance;
      final prevPaid = _lastKnownPaid;
      _lastKnownPaid = newPaid;
      _booking = parsed;
      _loading = false;
      setState(() {});

      final pStatus =
          (socketEvent?['paymentStatus'] ?? '').toString().toLowerCase();
      final socketPaidAmt = (socketEvent?['paidAmount'] is num)
          ? (socketEvent!['paidAmount'] as num).toDouble()
          : (socketEvent?['amount'] is num)
              ? (socketEvent!['amount'] as num).toDouble()
              : 0.0;
      final delta = (!initial && prevPaid != null && newPaid > prevPaid)
          ? (newPaid - prevPaid)
          : (pStatus == 'paid' ? socketPaidAmt : 0.0);

      if (!initial && delta > 0) {
        _changed = true;
        final lastPaidRecord = parsed.paymentHistory
            .where((r) => r.isPaid)
            .cast<HostPaymentRecord?>()
            .lastWhere((_) => true, orElse: () => null);
        final txId = (socketEvent?['transactionId'] ??
                lastPaidRecord?.transactionId ??
                '')
            .toString();
        final kind = (socketEvent?['kind'] ?? lastPaidRecord?.kind ?? 'advance')
            .toString()
            .toLowerCase();
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HostPaymentSuccessScreen(
              bookingId: parsed.id.isNotEmpty ? parsed.id : widget.bookingId,
              amount: delta,
              transactionId: txId,
              isAdvance: kind != 'balance',
            ),
          ),
        );
      }
    } else if (!silent) {
      _error = '${res['message'] ?? 'Could not load booking'}';
      setState(() => _loading = false);
    }
  }

  /// Opens [screen], then reloads; remembers that something may have changed.
  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _changed = true;
    if (mounted) _load();
  }

  Future<void> _openOtp(HostBooking b, int otpNumber) async {
    if (_triggeringOtp) return;
    final alreadyTriggered = otpNumber == 1 ? b.otp1Triggered : b.otp2Triggered;
    if (!alreadyTriggered) {
      setState(() => _triggeringOtp = true);
      final res = await HostApiService.triggerBookingOtp(
        bookingId: b.id,
        otpNumber: otpNumber,
      );
      if (!mounted) return;
      setState(() => _triggeringOtp = false);
      if (res['success'] != true) {
        _snack('${res['message'] ?? 'Could not trigger OTP $otpNumber'}');
        return;
      }
      _snack('OTP $otpNumber sent to guest');
    }
    if (!mounted) return;
    await _open(HostOtpConfirmScreen(bookingId: b.id, otpNumber: otpNumber));
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _requestAdvance(HostBooking b) async {
    final amount = double.tryParse(_advanceCtrl.text.trim());
    if (amount == null || amount <= 0) {
      _snack('Enter a valid advance amount');
      return;
    }
    if (amount >= b.total) {
      _snack('Advance must be less than total amount');
      return;
    }
    if (amount > b.due) {
      _snack('Advance cannot exceed balance amount');
      return;
    }
    setState(() => _requestingAdvance = true);
    final res = await HostApiService.collectPayment(
      bookingId: b.id,
      kind: 'advance',
      amount: amount,
      method: 'online',
    );
    if (!mounted) return;
    setState(() => _requestingAdvance = false);
    if (res['success'] == true) {
      _changed = true;
      _advanceCtrl.clear();
      _snack(res['message']?.toString() ?? 'Advance payment request sent to customer');
      _load(silent: true);
    } else {
      _snack('${res['message'] ?? 'Could not send payment request'}');
    }
  }

  void _close() => Navigator.pop(context, _changed);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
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
                  HostTopBar(title: 'Booking Details', onBack: _close),
                  Expanded(child: _body()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading && _booking == null) {
      return const Center(child: CircularProgressIndicator(color: _purple));
    }
    final b = _booking;
    if (b == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? 'Could not load booking',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: _grey),
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _detailsCard(b),
        const SizedBox(height: 16),
        _paymentCard(b),
        const SizedBox(height: 16),
        _paymentHistoryCard(b),
        if (b.status == 'upcoming' || b.status == 'active') ...[
          const SizedBox(height: 14),
          HostBottomButton(
            text: 'Cancel booking',
            isSecondary: true,
            onPressed: () => _open(HostCancelBookingScreen(bookingId: b.id)),
          ),
        ],
      ],
    );
  }

  String _money(double v) => '₹ ${formatInr(v)}';

  Widget _detailsCard(HostBooking b) {
    final timeText = [b.startText, b.endText].where((s) => s.isNotEmpty).join('\n');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          _iconRow(Icons.calendar_month_rounded, b.isEvent ? 'Event' : 'Stay',
              b.isEvent ? b.eventType : 'Stay'),
          _iconRow(Icons.event_available_rounded, 'Booking Date', b.bookingDate),
          if (timeText.isNotEmpty) _iconRow(Icons.access_time_filled_rounded, 'Time', timeText),
          _iconRow(Icons.groups_rounded, 'Guests', '${b.guests} members'),
          _iconRow(Icons.person_rounded, 'Customers', b.customerName),
          _iconRow(Icons.phone_android_rounded, 'Mobile No', b.mobile),
        ],
      ),
    );
  }

  Widget _paymentCard(HostBooking b) {
    final upcoming = b.status == 'upcoming';
    final active = b.status == 'active';
    final canPay = b.due > 0 && (upcoming || active);
    final advance = b.advance > 0
        ? '${_money(b.advance)}${b.advanceMethod.isEmpty ? '' : ' (${b.advanceMethod})'}'
        : '-';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          _paymentStatusBanner(b),
          _iconRow(Icons.payments_rounded, 'Total Amount', _money(b.total)),
          _iconRow(null, 'Advance', advance),
          if (canPay) ...[
            _advanceInputRow(b),
            const SizedBox(height: 14),
            HostBottomButton(
              text: _requestingAdvance ? 'Sending request...' : 'Collect advance amount',
              onPressed: _requestingAdvance ? null : () => _requestAdvance(b),
            ),
            const SizedBox(height: 14),
          ],
          _iconRow(Icons.account_balance_wallet_rounded, 'Balance Amount', _money(b.due)),
          if (b.balanceDueOn.isNotEmpty) _iconRow(null, 'Balance due on', b.balanceDueOn),
          if (canPay) ...[
            const SizedBox(height: 14),
            HostBottomButton(
              text: 'Collect Balance amount',
              onPressed: () => _open(HostCollectPaymentScreen(bookingId: b.id, isAdvance: false)),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _gridBtn(
                  'Get OTP 1',
                  (upcoming || active) && !b.otp1Done && !_triggeringOtp
                      ? () => _openOtp(b, 1)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _gridBtn(
                  'Get OTP 2',
                  active && b.otp1Done && !b.otp2Done && !_triggeringOtp
                      ? () => _openOtp(b, 2)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _gridBtn(
                  'Edit Event',
                  b.isEvent && upcoming ? () => _snack('Editing is not available yet') : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _gridBtn(
                  'Get support',
                  () => _snack('Support will contact you shortly'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentStatusBanner(HostBooking b) {
    final (label, bg, fg) = paymentStatusStyle(b.paymentStatus);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Payment Status',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: Text(
              label,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentHistoryCard(HostBooking b) {
    final list = b.paymentHistory;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Payment History',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HostPaymentHistoryScreen(bookingId: b.id),
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _purple),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const Text(
              'No payment requests or transactions recorded yet.',
              style: TextStyle(fontSize: 12.5, color: _grey),
            )
          else
            for (final item in list) _paymentHistoryRow(item),
        ],
      ),
    );
  }

  Widget _paymentHistoryRow(HostPaymentRecord r) {
    final (label, bg, fg) = paymentStatusStyle(r.status);
    final kindLabel = r.kind.isEmpty
        ? 'Payment'
        : '${r.kind[0].toUpperCase()}${r.kind.substring(1)}';
    final dateText = r.paidAt.isNotEmpty ? r.paidAt : r.requestedAt;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$kindLabel • ${_money(r.amount)}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _ink),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  label,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (r.method.isNotEmpty)
            Text('Method: ${r.method}', style: const TextStyle(fontSize: 12, color: _grey)),
          if (r.transactionId.isNotEmpty)
            Text('Txn ID: ${r.transactionId}', style: const TextStyle(fontSize: 11.5, color: _purple)),
          if (dateText.isNotEmpty)
            Text(dateText, style: const TextStyle(fontSize: 11, color: _grey)),
        ],
      ),
    );
  }

  Widget _gridBtn(String text, VoidCallback? onTap) => ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: _purple,
          disabledBackgroundColor: _purple.withValues(alpha: 0.35),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      );

  Widget _iconRow(IconData? icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: icon == null
                ? null
                : Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: _purple.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 14, color: _purple),
                  ),
          ),
          SizedBox(
            width: 122,
            child: Text('$label :', style: TextStyle(fontSize: 13, color: _grey)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _advanceInputRow(HostBooking b) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text('Request Advance', style: TextStyle(fontSize: 13, color: _grey)),
          ),
          Expanded(
            flex: 6,
            child: TextField(
              controller: _advanceCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _ink),
              decoration: InputDecoration(
                prefixText: '₹ ',
                hintText: 'Enter amount',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _border),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}

