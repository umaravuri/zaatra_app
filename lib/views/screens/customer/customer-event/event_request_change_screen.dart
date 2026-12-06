// Figma: 1:2650 (Request change - event hall)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';

/// "Request change" for an event hall booking. Static UI; "Save & next"
/// returns to the previous screen.
class EventRequestChangeScreen extends StatelessWidget {
  final EventBookingDraft draft;
  const EventRequestChangeScreen({super.key, this.draft = const EventBookingDraft()});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: bookingAppBar(context, 'Request change'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          BookingSummaryCard(
            padding: const EdgeInsets.all(16),
            children: [
              Text(draft.hallName.replaceFirst('Halls', 'hall'),
                  style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              Text(draft.city,
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 8),
              BookingInfoRow(icon: Icons.schedule_rounded, text: 'Event  :  ${draft.event}'),
              BookingInfoRow(
                  icon: Icons.event_available_outlined, text: 'Time   :  ${draft.time}'),
              BookingInfoRow(
                  icon: Icons.people_outline_rounded, text: 'Guest  :  ${draft.guests} Guest'),
              BookingInfoRow(
                  icon: Icons.auto_awesome_outlined,
                  text: 'Decoration : ${draft.decoration}'),
              BookingInfoRow(
                  icon: Icons.speaker_outlined, text: 'DJ / Sounds : ${draft.dj}'),
              BookingInfoRow(
                  icon: Icons.restaurant_outlined, text: 'Veg Plate  : ${draft.vegPlates}'),
              BookingInfoRow(
                  icon: Icons.restaurant_outlined,
                  text: 'Non-Veg Plate  : ${draft.nonVegPlates}'),
              BookingInfoRow(
                  icon: Icons.meeting_room_outlined, text: '${draft.deluxeRooms} Deluxe room'),
              BookingInfoRow(
                  icon: Icons.people_outline_rounded, text: '${draft.acRooms} AC rooms'),
              const SizedBox(height: 8),
              Text.rich(TextSpan(
                style: const TextStyle(fontSize: 13),
                children: [
                  const TextSpan(text: 'Rs, '),
                  const TextSpan(
                      text: '85000',
                      style: TextStyle(decoration: TextDecoration.lineThrough)),
                  const TextSpan(
                      text: '  75,000 +₹212 taxes and charges',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ],
              )),
              const SizedBox(height: 14),
              TextField(
                maxLines: 3,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Share message here',
                  hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.primaryLight),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CustomButton(text: 'Save & next', onPressed: () => Navigator.maybePop(context)),
            ],
          ),
          const SizedBox(height: 16),
          const _Bullet('If host approved, the customer lands on the booking details screen.'),
          const _Bullet('If customer clicks accept, continue from the message screen.'),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}
