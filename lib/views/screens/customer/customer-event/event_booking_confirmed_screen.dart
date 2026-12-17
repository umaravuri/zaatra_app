// Figma: 1:3410 (Booking confirmed)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';

/// Screen 10: Booking Confirmed backed by `GET /api/bookings/event/:id/confirmation`.
class EventBookingConfirmedScreen extends StatefulWidget {
  final String bookingId;

  const EventBookingConfirmedScreen({super.key, required this.bookingId});

  @override
  State<EventBookingConfirmedScreen> createState() =>
      _EventBookingConfirmedScreenState();
}

class _EventBookingConfirmedScreenState
    extends State<EventBookingConfirmedScreen> {
  EventConfirmationModel? _confirmation;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConfirmation();
  }

  Future<void> _loadConfirmation() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await EventApiService.getConfirmation(widget.bookingId);
      if (!mounted) return;
      setState(() {
        _confirmation = res;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _confirmation == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error ?? 'Failed to load confirmation',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        CustomButton(
                            text: 'Retry', onPressed: _loadConfirmation),
                      ],
                    ),
                  ),
                )
              : _buildBody(_confirmation!),
      ),
    );
  }

  Widget _buildBody(EventConfirmationModel c) {
    final venueLine = [
      if (c.venueName.isNotEmpty) c.venueName,
      if (c.hallName.isNotEmpty) c.hallName,
    ].join(', ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
      children: [
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF22C55E).withValues(alpha: 0.14),
            ),
            child: Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF16A34A),
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 36),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Booking Confirmed',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Center(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 14),
              children: [
                const TextSpan(
                  text: 'Booking ID  ',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                TextSpan(
                  text: c.confirmId,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Divider(color: Color(0xFFEFEDF6)),
        const SizedBox(height: 16),
        _detailRow(
          Icons.apartment_rounded,
          venueLine.isNotEmpty ? venueLine : c.exactAddress,
        ),
        _detailRow(Icons.calendar_today_outlined, c.eventDate),
        _detailRow(Icons.access_time_rounded, 'Time : ${c.timeWindow}'),
        _detailRow(Icons.people_outline_rounded, '${c.guestCount} Guest'),
        _detailRow(
          Icons.monetization_on_outlined,
          'Paid (${c.advancePercentage}% , advance ₹ ${c.paidAdvanceAmount.toInt()})',
        ),
        _detailRow(
          Icons.remove_circle_outline_rounded,
          'Balance due at venue : ',
          trailingHighlight: '₹${c.balanceDueAtVenue.toInt()}',
          isWarning: true,
        ),
        const SizedBox(height: 28),
        CustomButton(
          text: 'View My Booking',
          onPressed: () =>
              Navigator.popUntil(context, (route) => route.isFirst),
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton(
            onPressed: () =>
                Navigator.popUntil(context, (route) => route.isFirst),
            child: const Text(
              'Go To Home',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(
    IconData icon,
    String text, {
    String? trailingHighlight,
    bool isWarning = false,
  }) {
    final bg = isWarning ? const Color(0xFFFEF2F2) : const Color(0xFFF3F1FA);
    final fg = isWarning ? const Color(0xFFEF4444) : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: fg.withValues(alpha: 0.25)),
            ),
            child: Icon(icon, size: 16, color: fg),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
                children: [
                  TextSpan(text: text),
                  if (trailingHighlight != null)
                    TextSpan(
                      text: trailingHighlight,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
