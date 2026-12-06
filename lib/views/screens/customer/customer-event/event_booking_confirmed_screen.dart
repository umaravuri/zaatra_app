// Figma: 1:5204 (Booking Confirmed - event hall)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../../data/customer_static_data.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'event_booking_details_screen.dart';

/// "Booking Confirmed" for an event hall. Static UI (sample booking id).
class EventBookingConfirmedScreen extends StatelessWidget {
  final EventBookingDraft draft;
  const EventBookingConfirmedScreen({super.key, this.draft = const EventBookingDraft()});

  @override
  Widget build(BuildContext context) {
    final advance = draft.total / 2;
    return ConfirmationScaffold(
      bookingId: 'ZT12456',
      rows: [
        BookingInfoRow(
            icon: Icons.apartment_rounded,
            text: '${draft.hallName.replaceFirst('Halls', 'hall')} , ${draft.city} main hall -1.'),
        BookingInfoRow(icon: Icons.event_available_outlined, text: draft.date),
        BookingInfoRow(icon: Icons.schedule_rounded, text: 'Time : ${draft.time}'),
        BookingInfoRow(
            icon: Icons.people_outline_rounded, text: '${draft.guests} Guest'),
        BookingInfoRow(
            icon: Icons.paid_outlined,
            text: 'Paid (50 % , advanced ${formatRupees(advance)})'),
        BookingInfoRow(
          icon: Icons.remove_circle_outline,
          textColor: AppColors.textPrimary,
          text: 'Balance due at venue ${draft.date.split(' ,').first} : ${formatRupees(advance)}',
        ),
      ],
      onPrimary: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const EventBookingDetailsScreen()),
      ),
      onSecondary: () => Navigator.of(context).popUntil((r) => r.isFirst),
    );
  }
}
