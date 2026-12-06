// Figma: 1:2436 (Fill your detail - event hall)
import 'package:flutter/material.dart';
import '../customer-stay/stay_guest_details_screen.dart';
import 'event_booking_summary_screen.dart';

/// "Fill your detail" for an event hall booking. Same form as the stay flow;
/// only the next screen differs.
class EventGuestDetailsScreen extends StatelessWidget {
  const EventGuestDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StayGuestDetailsScreen(
      nextBuilder: (_) => const EventBookingSummaryScreen(),
    );
  }
}
