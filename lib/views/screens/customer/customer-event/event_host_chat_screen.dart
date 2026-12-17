import 'package:flutter/material.dart';
import '../customer-stay/stay_host_chat_screen.dart';

/// Customer ↔ Host conversation & negotiation screen for Event inquiries and bookings.
class EventHostChatScreen extends StatelessWidget {
  final String? bookingId;
  final String? conversationId;
  final String? propertyId;
  final String? propertyTitle;
  final Map<String, dynamic>? initialDetails;
  final Map<String, dynamic>? bookingPayload;

  const EventHostChatScreen({
    super.key,
    this.bookingId,
    this.conversationId,
    this.propertyId,
    this.propertyTitle,
    this.initialDetails,
    this.bookingPayload,
  });

  @override
  Widget build(BuildContext context) {
    return StayHostChatScreen(
      bookingId: bookingId,
      conversationId: conversationId,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      moduleType: 'event',
      initialDetails: initialDetails,
      bookingPayload: bookingPayload,
    );
  }
}
