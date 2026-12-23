import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/customer_booking_model.dart';
import '../../../../models/stay/stay_event_booking_details.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../../services/ride_socket_service.dart';
import '../customer-common/help_support_screen_48.dart';
import '../customer_collect_advance_screen.dart';

class StayEventBookingDetailsScreen extends StatefulWidget {
  final String bookingId;
  final MyBookingCardItem? initialBooking;

  const StayEventBookingDetailsScreen({
    super.key,
    required this.bookingId,
    this.initialBooking,
  });

  @override
  State<StayEventBookingDetailsScreen> createState() =>
      _StayEventBookingDetailsScreenState();
}

class _StayEventBookingDetailsScreenState
    extends State<StayEventBookingDetailsScreen> {
  StayEventBookingDetails? _details;
  bool _loading = true;
  bool _cancelling = false;
  bool _changed = false;
  String? _error;

  static const _bgColor = Color(0xFFF6F5FA);
  static const _ink = Color(0xFF1E1B1E);
  static const _muted = Color(0xFF6B6573);
  static const _green = Color(0xFF2E7D32);
  static const _orange = Color(0xFFE65100);
  static const _red = Color(0xFFD32F2F);

  @override
  void initState() {
    super.initState();
    _loadDetails();
    _attachSocketListeners();
  }

  @override
  void dispose() {
    for (final event in RideSocketService.bookingEventNames) {
      RideSocketService.offBookingEvent(event, _handleBookingSocketEvent);
    }
    super.dispose();
  }

  Future<void> _attachSocketListeners() async {
    for (final event in RideSocketService.bookingEventNames) {
      await RideSocketService.listenBookingEvent(event, _handleBookingSocketEvent);
    }
  }

  bool _matchesThisBooking(Map<String, dynamic> map) {
    final incomingId = '${map['bookingId'] ?? ''}'.trim();
    if (incomingId.isEmpty) return false;
    return incomingId == widget.bookingId.trim() ||
        incomingId == _details?.bookingId ||
        incomingId == _details?.id;
  }

  void _handleBookingSocketEvent(dynamic data) {
    if (!mounted || data is! Map) return;
    final map = Map<String, dynamic>.from(data);
    if (!_matchesThisBooking(map)) return;

    final otpNumber = map['otpNumber'];
    final code = '${map['code'] ?? ''}'.trim();
    if (otpNumber is num && code.isNotEmpty && _details != null) {
      final triggeredAt = '${map['triggeredAt'] ?? ''}';
      setState(() {
        if (otpNumber.toInt() == 1) {
          _details = _details!.copyWith(
            otp1: BookingOtpState(
              triggered: true,
              code: code,
              verified: false,
              triggeredAt: triggeredAt,
            ),
          );
        } else if (otpNumber.toInt() == 2) {
          _details = _details!.copyWith(
            otp2: BookingOtpState(
              triggered: true,
              code: code,
              verified: false,
              triggeredAt: triggeredAt,
            ),
          );
        }
      });
    }
    _changed = true;
    _loadDetails(silent: true);
  }

  Future<void> _loadDetails({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final res = await CustomerStayService.getBookingDetails(widget.bookingId);
    if (!mounted) return;
    if (res.ok && res.data != null) {
      setState(() {
        _details = res.data;
        _loading = false;
        _error = null;
      });
    } else {
      setState(() {
        _loading = false;
        if (!silent || _details == null) {
          _error = res.message ?? 'Could not load booking details.';
        }
      });
    }
  }

  Future<void> _openMaps(BookingLocationInfo loc) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _callHost(String phone) async {
    final cleaned = phone.trim();
    if (cleaned.isEmpty) return;
    final launched = await launchUrl(Uri(scheme: 'tel', path: cleaned));
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone dialer.')),
      );
    }
  }

  Future<void> _payPendingRequest(PendingPaymentRequest req) async {
    final d = _details;
    final paid = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerCollectAdvanceScreen(
          bookingId: d?.bookingId.isNotEmpty == true ? d!.bookingId : widget.bookingId,
          requestId: req.requestId,
          amount: req.amount,
          propertyName: d?.propertyName ?? widget.initialBooking?.title ?? '',
        ),
      ),
    );
    if (paid == true && mounted) {
      _changed = true;
      _loadDetails();
    }
  }

  Future<void> _confirmAndCancel() async {
    final d = _details;
    if (d == null || _cancelling) return;

    setState(() => _cancelling = true);
    final previewRes = await CustomerStayService.getCancellationPreview(d.bookingId);
    if (!mounted) return;
    setState(() => _cancelling = false);

    final previewData = previewRes['data'] is Map
        ? Map<String, dynamic>.from(previewRes['data'] as Map)
        : previewRes;
    final summaryLines = <String>[
      if ('${previewData['policySummary'] ?? ''}'.trim().isNotEmpty)
        '${previewData['policySummary']}',
      if (previewData['cancellationFee'] is num)
        'Cancellation Fee: ₹${(previewData['cancellationFee'] as num).round()}',
      if (previewData['refundAmount'] is num)
        'Refund Amount: ₹${(previewData['refundAmount'] as num).round()}',
    ];

    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              summaryLines.isNotEmpty
                  ? summaryLines.join('\n')
                  : 'Are you sure you want to cancel this booking?',
              style: const TextStyle(fontSize: 13.5, color: _muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Booking'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Booking', style: TextStyle(color: _red)),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    final res = await CustomerStayService.cancelBooking(d.bookingId, reason: reason);
    if (!mounted) return;
    setState(() => _cancelling = false);

    if (res['success'] == true) {
      _changed = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${res['message'] ?? 'Booking cancelled'}')),
      );
      _loadDetails();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${res['message'] ?? 'Could not cancel booking'}')),
      );
    }
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  String _inr(double v) => '₹${v.round()}';

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'confirmed' || s == 'upcoming' || s == 'active' || s == 'completed') {
      return _green;
    }
    if (s == 'cancelled' || s == 'rejected' || s == 'declined') {
      return _red;
    }
    return _orange;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _ink, size: 20),
            onPressed: () => Navigator.pop(context, _changed),
          ),
          title: const Text(
            'Booking Details',
            style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/image 31.png',
                  width: double.infinity,
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.bottomCenter,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
            _buildBody(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _details == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null && _details == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 44, color: _red),
              const SizedBox(height: 10),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: _ink)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final d = _details!;
    final reason = d.rejectionReason.isNotEmpty ? d.rejectionReason : d.cancellationReason;

    return RefreshIndicator(
      onRefresh: _loadDetails,
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _buildHeaderCard(d),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            _card(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 18, color: _red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(reason, style: const TextStyle(fontSize: 13, color: _red)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          _buildBookingInfoCard(d),
          if (d.status != 'cancelled' && d.status != 'rejected') ...[
            const SizedBox(height: 8),
            _buildOtpCard(d),
          ],
          const SizedBox(height: 8),
          _buildPaymentCard(d.payment),
          const SizedBox(height: 8),
          _buildLocationCard(d.location),
          const SizedBox(height: 8),
          _buildSupportCard(d.host),
          if (d.canCancel) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: _cancelling ? null : _confirmAndCancel,
                icon: _cancelling
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _red),
                      )
                    : const Icon(Icons.cancel_outlined, size: 18, color: _red),
                label: Text(
                  _cancelling ? 'Please wait...' : 'Cancel Booking',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: _red),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: _red),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderCard(StayEventBookingDetails d) {
    final statusColor = _statusColor(d.status);
    final placeholder = Icon(
      d.isEvent ? Icons.celebration_rounded : Icons.hotel_rounded,
      size: 36,
      color: AppColors.primary,
    );

    return _card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 96,
              height: 108,
              color: const Color(0xFFF3EDF7),
              child: d.image.startsWith('http')
                  ? Image.network(d.image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder)
                  : placeholder,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _pill(d.isEvent ? 'Event Venue' : 'Stay', AppColors.primary, const Color(0xFFF0EBFA)),
                    const Spacer(),
                    if (d.status.isNotEmpty)
                      _pill(d.status.toUpperCase(), statusColor, statusColor.withValues(alpha: 0.12)),
                  ],
                ),
                if (d.propertyName.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    d.propertyName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _ink),
                  ),
                ],
                if (d.unitName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    d.unitName,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                  ),
                ],
                if (d.location.address.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on_outlined, size: 15, color: _muted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          d.location.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: _muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingInfoCard(StayEventBookingDetails d) {
    final checkInFmt = _formatDate(d.checkIn);
    final checkOutFmt = _formatDate(d.checkOut);
    final dateText = d.isEvent
        ? (d.startText.isNotEmpty
            ? (d.endText.isNotEmpty ? '${d.startText} – ${d.endText}' : d.startText)
            : (checkInFmt.isNotEmpty ? checkInFmt : _formatDate(d.bookingDate)))
        : [
            if (checkInFmt.isNotEmpty)
              d.checkInTime.isNotEmpty ? '$checkInFmt (${d.checkInTime})' : checkInFmt,
            if (checkOutFmt.isNotEmpty)
              d.checkOutTime.isNotEmpty ? '$checkOutFmt (${d.checkOutTime})' : checkOutFmt,
          ].join(' → ');

    final capacityText = d.isEvent
        ? [if (d.unitName.isNotEmpty) d.unitName, if (d.guests > 0) '${d.guests} Guests'].join(' • ')
        : [
            if (d.rooms > 0) '${d.rooms} Room${d.rooms == 1 ? '' : 's'}',
            if (d.adults > 0) '${d.adults} Adult${d.adults == 1 ? '' : 's'}',
            if (d.children > 0) '${d.children} Child${d.children == 1 ? '' : 'ren'}',
          ].join(' • ');

    final rows = <Widget>[
      if (d.isEvent && d.eventType.isNotEmpty)
        _infoRow(Icons.celebration_outlined, 'Event Type', d.eventType),
      if (dateText.isNotEmpty)
        _infoRow(
          Icons.calendar_today_outlined,
          d.isEvent ? 'Event Date' : 'Check-in – Check-out',
          dateText,
        ),
      if (d.bookingId.isNotEmpty)
        _infoRow(
          Icons.confirmation_number_outlined,
          'Booking ID',
          d.bookingId,
          trailing: IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.copy_rounded, size: 17, color: AppColors.primary),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: d.bookingId));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Booking ID copied')),
              );
            },
          ),
        ),
      if (d.fullName.isNotEmpty)
        _infoRow(Icons.person_outline_rounded, 'Guest Name', d.fullName),
      if (capacityText.isNotEmpty)
        _infoRow(
          d.isEvent ? Icons.groups_outlined : Icons.bed_outlined,
          d.isEvent ? 'Hall & Guests' : 'Rooms & Guests',
          capacityText,
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Booking Information', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _ink)),
          const SizedBox(height: 12),
          ...rows,
        ],
      ),
    );
  }

  Widget _buildOtpCard(StayEventBookingDetails d) {
    final otp1 = d.otp1;
    final otp2 = d.otp2;
    final hasAnyState = otp1.triggered || otp1.verified || otp2.triggered || otp2.verified;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Verification OTP', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _ink)),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasAnyState)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE7E2F1)),
              ),
              child: const Text(
                'OTP 1 / OTP 2 will appear here once triggered by the host.',
                style: TextStyle(fontSize: 12.5, color: _muted),
              ),
            )
          else ...[
            if (otp1.triggered || otp1.verified)
              _otpRow(d.isEvent ? 'OTP 1 (Event Start)' : 'OTP 1 (Check-in)', otp1),
            if ((otp1.triggered || otp1.verified) && (otp2.triggered || otp2.verified))
              const SizedBox(height: 8),
            if (otp2.triggered || otp2.verified)
              _otpRow(d.isEvent ? 'OTP 2 (Completion)' : 'OTP 2 (Check-out)', otp2),
          ],
        ],
      ),
    );
  }

  Widget _otpRow(String label, BookingOtpState otp) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: otp.verified ? const Color(0xFFE8F5E9) : const Color(0xFFF3EFFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: otp.verified
              ? _green.withValues(alpha: 0.35)
              : AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink)),
          if (otp.verified)
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded, size: 17, color: _green),
                SizedBox(width: 4),
                Text('Verified', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _green)),
              ],
            )
          else if (otp.code.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
              ),
              child: Text(
                otp.code.split('').join(' '),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(BookingPaymentSummary p) {
    final pending = p.pendingPaymentRequest;
    final dueDate = _formatDate(p.balanceDueOn);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Payment Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _ink)),
              const Spacer(),
              if (p.paymentStatus.isNotEmpty)
                _pill(p.paymentStatus.replaceAll('_', ' ').toUpperCase(), AppColors.primary, const Color(0xFFF0EBFA)),
            ],
          ),
          const SizedBox(height: 12),
          if (p.roomPriceTotal > 0) _paymentRow('Base Amount', _inr(p.roomPriceTotal)),
          if (p.taxAmount > 0) _paymentRow('Taxes & Charges', _inr(p.taxAmount)),
          if (p.discountAmount > 0) _paymentRow('Discount', '-${_inr(p.discountAmount)}', valueColor: _green),
          _paymentRow('Total Amount', _inr(p.totalAmount), isBold: true),
          _paymentRow('Amount Paid', _inr(p.advanceAmount), valueColor: _green, isBold: true),
          _paymentRow(
            'Balance to be Paid',
            _inr(p.remainingAmount),
            valueColor: p.remainingAmount > 0 ? _orange : _green,
            isBold: true,
          ),
          if (dueDate.isNotEmpty && p.remainingAmount > 0) _paymentRow('Balance Due On', dueDate),
          if (p.paymentMethod.isNotEmpty) ...[
            const Divider(height: 20, color: Color(0xFFECE9F2)),
            _paymentRow('Payment Method', p.paymentMethod),
          ],
          if (pending != null && pending.amount > 0) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _orange.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.payment_rounded, size: 20, color: _orange),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Payment Requested',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _ink),
                        ),
                        Text(
                          '${_inr(pending.amount)} (${pending.kind})',
                          style: const TextStyle(fontSize: 12.5, color: _orange, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _payPendingRequest(pending),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Pay Now', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
          if (p.payments.isNotEmpty) ...[
            const Divider(height: 22, color: Color(0xFFECE9F2)),
            const Text('Payment History', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _ink)),
            const SizedBox(height: 6),
            ...p.payments.map(
              (rec) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${rec.kind.isNotEmpty ? rec.kind : 'Payment'} • ${rec.method}'
                        '${rec.paidAt.isNotEmpty ? ' • ${_formatDate(rec.paidAt)}' : ''}',
                        style: const TextStyle(fontSize: 12.5, color: _muted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(_inr(rec.amount), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _green)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationCard(BookingLocationInfo loc) {
    final canOpenMaps = loc.isExactVisible && loc.hasCoordinates;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Location & Map', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _ink)),
          if (loc.address.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(loc.address, style: const TextStyle(fontSize: 13, color: _muted)),
          ],
          const SizedBox(height: 12),
          Container(
            height: 136,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF3EFFB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2DAF3)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.map_outlined, size: 36, color: AppColors.primary),
                const SizedBox(height: 6),
                Text(
                  loc.isExactVisible ? 'Google Map View' : 'Approximate Location',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink),
                ),
                const SizedBox(height: 4),
                Text(
                  loc.isExactVisible
                      ? (canOpenMaps
                          ? '${loc.latitude!.toStringAsFixed(4)}, ${loc.longitude!.toStringAsFixed(4)}'
                          : 'Coordinates unavailable.')
                      : 'Exact address is shared once booking is confirmed.',
                  style: const TextStyle(fontSize: 12, color: _muted),
                  textAlign: TextAlign.center,
                ),
                if (canOpenMaps) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _openMaps(loc),
                    icon: const Icon(Icons.directions_rounded, size: 17),
                    label: const Text('Open in Google Maps'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard(BookingHostInfo host) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Need Help?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _ink)),
          if (host.name.isNotEmpty || host.phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE7E2F1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_pin_circle_outlined, color: AppColors.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Host', style: TextStyle(fontSize: 11, color: _muted)),
                        if (host.name.isNotEmpty)
                          Text(host.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _ink)),
                      ],
                    ),
                  ),
                  if (host.phone.isNotEmpty)
                    IconButton(
                      onPressed: () => _callHost(host.phone),
                      icon: const Icon(Icons.call_rounded, color: AppColors.primary),
                      tooltip: 'Call Host',
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Zaatra support chat coming soon.')),
                );
              },
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              label: const Text('Connect with Zaatra', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
              ),
              icon: const Icon(Icons.support_agent_rounded, size: 19),
              label: const Text('Connect with Helpdesk', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFECE9F2)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: child,
      );

  Widget _pill(String label, Color fg, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg)),
      );

  Widget _infoRow(IconData icon, String label, String value, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11.5, color: Color(0xFF7A7585))),
                  const SizedBox(height: 2),
                  Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _ink)),
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      );

  Widget _paymentRow(String label, String value, {Color? valueColor, bool isBold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                color: isBold ? _ink : _muted,
                fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                  color: valueColor ?? _ink,
                ),
              ),
            ),
          ],
        ),
      );
}
