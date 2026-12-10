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
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Booking Confirmed',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: _loading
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
    );
  }

  Widget _buildBody(EventConfirmationModel c) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 64),
        const SizedBox(height: 12),
        const Text('Booking Confirmed!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('Confirmation ID: ${c.confirmId}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEFEDF6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.venueName,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              if (c.hallName.isNotEmpty) Text(c.hallName),
              const SizedBox(height: 6),
              Text(c.exactAddress,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              const Divider(height: 20),
              Text('Date: ${c.eventDate} • ${c.timeWindow}'),
              Text('Guests: ${c.guestCount}'),
              const SizedBox(height: 8),
              Text('Paid Advance (${c.advancePercentage}%): ₹${c.paidAdvanceAmount.toInt()}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('Balance Due at Venue: ₹${c.balanceDueAtVenue.toInt()}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        CustomButton(
          text: 'Done',
          onPressed: () =>
              Navigator.popUntil(context, (route) => route.isFirst),
        ),
      ],
    );
  }
}
