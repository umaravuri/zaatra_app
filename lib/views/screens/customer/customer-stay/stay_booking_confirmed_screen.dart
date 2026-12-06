// Figma: 1:5121 (Booking Confirmed - stay)
import 'package:flutter/material.dart';
import '../../../../data/customer_static_data.dart';
import '../../../../models/stay/stay_booking_result.dart';
import '../../../../models/stay/stay_booking_session.dart';
import '../../../widgets/customer_booking_widgets.dart';

/// "Booking Confirmed" for a stay, built from the `POST /bookings/stay`
/// response. Only values the server returned are shown.
class StayBookingConfirmedScreen extends StatelessWidget {
  final StayBookingSession session;
  final StayBookingResult result;
  const StayBookingConfirmedScreen({super.key, required this.session, required this.result});

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String _d(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  @override
  Widget build(BuildContext context) {
    final b = result.booking;
    final checkIn = b.checkIn ?? session.query.checkIn;
    final nights = b.nights ?? session.query.nights;
    final rooms = b.rooms ?? session.totalRooms;
    final adults = b.adults ?? session.query.adults;
    final children = b.children ?? session.query.children;
    return ConfirmationScaffold(
      title: b.bookingApprovalStatus == 'pending' ? 'Booking Requested' : 'Booking Confirmed',
      bookingId: b.confirmId ?? result.bookingId ?? b.bookingId ?? '',
      rows: [
        BookingInfoRow(icon: Icons.apartment_rounded, text: b.propertyName ?? session.propertyTitle),
        if (checkIn != null)
          BookingInfoRow(icon: Icons.event_available_outlined, text: 'Check in : ${_d(checkIn)}'),
        if (nights != null)
          BookingInfoRow(icon: Icons.schedule_rounded, text: '$nights ${nights == 1 ? 'Night' : 'Nights'}'),
        BookingInfoRow(icon: Icons.meeting_room_outlined, text: '$rooms ${rooms == 1 ? 'room' : 'rooms'}'),
        BookingInfoRow(icon: Icons.people_outline_rounded, text: '$adults Adults , $children Children'),
        if (b.checkInOtp != null)
          BookingInfoRow(icon: Icons.lock_outline_rounded, text: 'Check-in OTP : ${b.checkInOtp}'),
        if (b.paymentStatus != null)
          BookingInfoRow(icon: Icons.event_available_outlined, text: 'Payment : ${b.paymentStatus}'),
        if (b.remainingAmount != null)
          BookingInfoRow(
              icon: Icons.schedule_rounded, text: 'Balance due at venue : ${formatRupees(b.remainingAmount!)}'),
      ],
      onPrimary: () => Navigator.of(context).popUntil((r) => r.isFirst),
      onSecondary: () => Navigator.of(context).popUntil((r) => r.isFirst),
    );
  }
}
