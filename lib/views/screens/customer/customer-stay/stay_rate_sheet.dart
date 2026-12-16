// Figma: 1:1859 (Rate your stay)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/hotel_model.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';

/// "Rate your stay" / "Rate your event" bottom sheet.
class StayRateSheet extends StatefulWidget {
  final Hotel? hotel;
  final String? bookingId;
  final String? propertyId;
  final String? propertyTitle;
  final String? propertyLocation;
  final String? propertyImage;
  final bool isEvent;

  const StayRateSheet({
    super.key,
    this.hotel,
    this.bookingId,
    this.propertyId,
    this.propertyTitle,
    this.propertyLocation,
    this.propertyImage,
    this.isEvent = false,
  });

  static Future<bool?> show(
    BuildContext context, {
    Hotel? hotel,
    String? bookingId,
    String? propertyId,
    String? propertyTitle,
    String? propertyLocation,
    String? propertyImage,
    bool isEvent = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StayRateSheet(
        hotel: hotel,
        bookingId: bookingId,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        propertyLocation: propertyLocation,
        propertyImage: propertyImage,
        isEvent: isEvent,
      ),
    );
  }

  @override
  State<StayRateSheet> createState() => _StayRateSheetState();
}

class _StayRateSheetState extends State<StayRateSheet> {
  final Map<String, double> _ratings = {
    'Cleaning': 4,
    'Comfort': 3,
    'Amenities': 5,
    'Location': 5,
    'Staff': 5,
    'Value for money': 4.5,
  };
  final TextEditingController _reviewController = TextEditingController();
  String _traveller = 'Single';

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  double get _overall => _ratings.values.reduce((a, b) => a + b) / _ratings.length;

  void _submitReview() {
    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Thank you for your review!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hotel = widget.hotel;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                  widget.isEvent ? 'Rate your event' : 'Rate your stay',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            const Divider(height: 24),
            Row(
              children: [
                BookingImage(
                    path: widget.propertyImage ??
                        hotel?.image ??
                        'assets/images/image 27.png',
                    width: 104,
                    height: 104),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          widget.propertyTitle ??
                              hotel?.title ??
                              'Hill View hotel',
                          style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 10),
                      Text(
                          (widget.propertyLocation?.isNotEmpty ?? false)
                              ? widget.propertyLocation!
                              : (hotel?.location.isNotEmpty ?? false)
                                  ? hotel!.location
                                  : 'Secunderabad, Hyderabad',
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (final e in _ratings.entries)
              RatingCategoryRow(
                label: e.key,
                value: e.value,
                onChanged: (v) => setState(() => _ratings[e.key] = v),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Text('Overall rating',
                    style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                const SizedBox(width: 12),
                Text(_overall.toStringAsFixed(1), style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 16),
                for (var i = 1; i <= 5; i++)
                  Icon(
                    _overall >= i
                        ? Icons.star_rounded
                        : (_overall >= i - 0.5
                            ? Icons.star_half_rounded
                            : Icons.star_outline_rounded),
                    size: 26,
                    color: const Color(0xFFFBC02D),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final t in const ['Single', 'Couple', 'Family', 'Friends'])
                  ChoiceChip(
                    label: Text(t),
                    selected: _traveller == t,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: kBookingChipBg,
                    labelStyle: TextStyle(
                        fontSize: 12,
                        color: _traveller == t ? Colors.white : AppColors.textPrimary),
                    side: BorderSide.none,
                    onSelected: (_) => setState(() => _traveller = t),
                  ),
                const Chip(
                  label: Text('Very good', style: TextStyle(fontSize: 12)),
                  backgroundColor: kBookingChipBg,
                  side: BorderSide.none,
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text('Review', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _reviewController,
              maxLines: 4,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Write review.....',
                hintStyle: const TextStyle(fontSize: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 14),
            CustomButton(text: 'Submit Review', onPressed: _submitReview),
          ],
        ),
      ),
    );
  }
}
