// Figma: 1:2576 (Request change - stay)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_static_data.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';

/// "Request change" - ask the host to modify dates or guests.
/// Static UI; "Save & next" just returns to the previous screen.
class StayRequestChangeScreen extends StatelessWidget {
  final StayBookingDraft draft;
  final String? bookingId;
  const StayRequestChangeScreen({super.key, this.draft = const StayBookingDraft(), this.bookingId});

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
              BookingInfoRow(
                  icon: Icons.event_available_outlined,
                  text: 'Check in - ${draft.checkIn}\nCheck out - ${draft.checkOut}'),
              BookingInfoRow(icon: Icons.meeting_room_outlined, text: '${draft.rooms} Rooms'),
              BookingInfoRow(
                  icon: Icons.people_outline_rounded, text: '${draft.adults} Adults'),
              BookingInfoRow(
                  icon: Icons.people_outline_rounded, text: '${draft.children} Children'),
              const SizedBox(height: 10),
              TextField(
                maxLines: 3,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Share message here',
                  hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              CustomButton(
                text: 'Save & next',
                onPressed: () async {
                  if (bookingId != null && bookingId!.trim().isNotEmpty) {
                    final res = await CustomerStayService.requestBookingChange(
                      bookingId!,
                      {
                        'rooms': draft.rooms,
                        'adults': draft.adults,
                        'children': draft.children,
                      },
                    );
                    if (!context.mounted) return;
                    if (res['success'] != true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(res['message']?.toString() ?? 'Could not save change request.')),
                      );
                      return;
                    }
                  }
                  if (context.mounted) Navigator.maybePop(context);
                },
              ),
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
