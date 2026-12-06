import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay_models.dart';

class StayBookingConfirmedScreen extends StatelessWidget {
  final String propertyTitle;
  final String roomTitle;
  final String guestName;
  final StayBookingResult bookingResult;

  const StayBookingConfirmedScreen({
    super.key,
    required this.propertyTitle,
    required this.roomTitle,
    required this.guestName,
    required this.bookingResult,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = bookingResult.status == 'pending' ||
        bookingResult.bookingApprovalStatus == 'pending_host_approval';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isPending ? Icons.hourglass_top_rounded : Icons.check_circle_rounded,
                size: 76,
                color: isPending ? Colors.orange : Colors.green,
              ),
              const SizedBox(height: 16),
              Text(
                isPending ? 'Booking Request Sent' : 'Booking Confirmed!',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                bookingResult.message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _row('Property', propertyTitle),
                    _row('Room', roomTitle),
                    _row('Guest', guestName),
                    _row('Booking ID', bookingResult.bookingId),
                    if (bookingResult.confirmId.isNotEmpty) _row('Confirm ID', bookingResult.confirmId),
                    if (bookingResult.checkInOtp.isNotEmpty) _row('Check-in OTP', bookingResult.checkInOtp),
                    _row('Total Amount', '₹${bookingResult.totalAmount.toStringAsFixed(0)}'),
                    _row('Advance Paid', '₹${bookingResult.advanceAmount.toStringAsFixed(0)}'),
                    _row('Remaining Due', '₹${bookingResult.remainingAmount.toStringAsFixed(0)}'),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Back to Home', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
