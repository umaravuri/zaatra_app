import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../models/host_booking_model.dart';
import '../../../services/host_api_service.dart';
import '../../../services/ride_socket_service.dart';
import 'host_bookings_list_screen.dart' show formatInr;
import 'host_cancel_booking_screen.dart';
import 'host_collect_payment_screen.dart';
import 'host_otp_confirm_screen.dart';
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
  final _advanceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    RideSocketService.socket?.on('booking:payment_updated', _onPaymentUpdated);
  }

  void _onPaymentUpdated(dynamic data) {
    if (!mounted || data is! Map) return;
    final id = (data['bookingId'] ?? data['id'] ?? '').toString();
    if (id.isEmpty || id == widget.bookingId || id == _booking?.id) {
      _load();
    }
  }

  @override
  void dispose() {
    RideSocketService.socket?.off('booking:payment_updated', _onPaymentUpdated);
    _advanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await HostApiService.getBooking(widget.bookingId);
    if (!mounted) return;
    if (res['success'] == true && res['booking'] is Map) {
      _booking = HostBooking.fromMap(Map<String, dynamic>.from(res['booking'] as Map));
    } else {
      _error = '${res['message'] ?? 'Could not load booking'}';
    }
    setState(() => _loading = false);
  }

  /// Opens [screen], then reloads; remembers that something may have changed.
  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _changed = true;
    if (mounted) _load();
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
      _snack('Advance payment request sent to customer');
      _load();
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
                  (upcoming || active) && !b.otp1Done
                      ? () => _open(HostOtpConfirmScreen(bookingId: b.id, otpNumber: 1))
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _gridBtn(
                  'Get OTP 2',
                  active && b.otp1Done && !b.otp2Done
                      ? () => _open(HostOtpConfirmScreen(bookingId: b.id, otpNumber: 2))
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

