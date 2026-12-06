// Figma: 1:2847 (Booking Summary - event hall)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'event_booking_confirmed_screen.dart';

/// "Booking Summary" for an event hall: event details, coupon and totals.
/// Static UI backed by [EventBookingDraft].
class EventBookingSummaryScreen extends StatefulWidget {
  final EventBookingDraft draft;
  const EventBookingSummaryScreen({super.key, this.draft = const EventBookingDraft()});

  @override
  State<EventBookingSummaryScreen> createState() => _EventBookingSummaryScreenState();
}

class _EventBookingSummaryScreenState extends State<EventBookingSummaryScreen> {
  final _coupon = TextEditingController();
  bool _agreed = true;
  String? _couponMessage;

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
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
                  const BookingImage(path: kEventHallImage, width: 96, height: 66),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.hallName,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Row(children: [
                          Text(d.city,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(width: 8),
                          const Icon(Icons.star_rounded, size: 14, color: Color(0xFFE8590C)),
                          const Text(' 4.8(1200 reviews)', style: TextStyle(fontSize: 12)),
                        ]),
                        const SizedBox(height: 4),
                        Text('Hall type :  ${d.hallType}',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              BookingInfoRow(icon: Icons.schedule_rounded, text: 'Event  :  ${d.event}'),
              BookingInfoRow(
                  icon: Icons.event_available_outlined, text: 'Time   :  ${d.time}'),
              BookingInfoRow(
                  icon: Icons.people_outline_rounded, text: 'Guest  :  ${d.guests} Guest'),
              BookingInfoRow(
                  icon: Icons.auto_awesome_outlined, text: 'Decoration : ${d.decoration}'),
              BookingInfoRow(icon: Icons.speaker_outlined, text: 'DJ / Sounds : ${d.dj}'),
              BookingInfoRow(
                  icon: Icons.restaurant_outlined, text: 'Veg Plate  : ${d.vegPlates}'),
              BookingInfoRow(
                  icon: Icons.restaurant_outlined, text: 'Non-Veg Plate  : ${d.nonVegPlates}'),
              const SizedBox(height: 6),
              Text('Rs {d.taxes.round()} taxes and charges',
                  style: const TextStyle(fontSize: 12, color: AppColors.primary)),
              const SizedBox(height: 14),
              CouponRow(
                controller: _coupon,
                appliedMessage: _couponMessage,
                onApply: () => setState(() => _couponMessage =
                    _coupon.text.trim().isEmpty ? null : 'Coupon saves 500 applied'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          BookingSummaryCard(
            children: [
              BookingPriceLine(label: 'Ground Total', value: d.totalLabel),
              const BookingPriceLine(label: 'Pay Now (0%)', value: '₹ 0'),
              BookingPriceLine(label: 'Pay at venue', value: d.totalLabel),
            ],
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
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    children: [
                      TextSpan(text: 'Agree to '),
                      TextSpan(
                          text: 'booking terms',
                          style: TextStyle(decoration: TextDecoration.underline)),
                      TextSpan(text: ' & '),
                      TextSpan(
                          text: 'cancellation policy',
                          style: TextStyle(decoration: TextDecoration.underline)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
          CustomButton(
            text: 'Continue',
            onPressed: !_agreed
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => EventBookingConfirmedScreen(draft: d)),
                    ),
          ),
        ],
      ),
    );
  }
}
