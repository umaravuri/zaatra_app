import 'package:flutter/material.dart';

/// Shown after a customer submits a Stay or Event booking that requires host
/// review/approval before confirmation.
class BookingAwaitingApprovalScreen extends StatelessWidget {
  final String? bookingId;
  final String? conversationId;
  final VoidCallback? onMessageHost;

  const BookingAwaitingApprovalScreen({
    super.key,
    this.bookingId,
    this.conversationId,
    this.onMessageHost,
  });

  static const Color _primaryPurple = Color(0xFF6B3FE3);

  @override
  Widget build(BuildContext context) {
    final hasConversation =
        conversationId != null && conversationId!.trim().isNotEmpty && onMessageHost != null;
    final displayBookingId = (bookingId ?? '').trim();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFF4E5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.hourglass_top_rounded,
                      color: Color(0xFFF59E0B),
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  "Booking Awaiting Host's Approval",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Your booking request has been sent and is awaiting the host's approval.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Color(0xFF757575),
                    height: 1.4,
                  ),
                ),
                if (displayBookingId.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Booking ID',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF757575),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayBookingId,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ],
                const SizedBox(height: 36),
                if (hasConversation)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: onMessageHost,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryPurple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Message Host',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  child: const Text(
                    'Go To Home',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _primaryPurple,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
