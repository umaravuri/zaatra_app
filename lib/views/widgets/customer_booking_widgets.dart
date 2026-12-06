import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'custom_button.dart';

/// Shared building blocks for the customer stay and event-hall booking
/// funnels (choose -> details -> summary -> confirmed -> rate). UI only.

const Color kBookingCardBorder = Color(0xFFC9BDF2);
const Color kBookingChipBg = Color(0xFFF0ECFB);

/// Rounded, lavender-bordered card used for summaries and request forms.
class BookingSummaryCard extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  const BookingSummaryCard({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBookingCardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

/// Icon in a lavender ring followed by a line of text.
class BookingInfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? textColor;
  const BookingInfoRow({super.key, required this.icon, required this.text, this.textColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: kBookingCardBorder),
            ),
            child: Icon(icon, size: 19, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 13, color: textColor ?? AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}

/// "Enter coupon code" field with an Apply button and an applied message.
class CouponRow extends StatelessWidget {
  final TextEditingController? controller;
  final VoidCallback? onApply;
  final VoidCallback? onSeeAll;
  final String? appliedMessage;
  const CouponRow({
    super.key,
    this.controller,
    this.onApply,
    this.onSeeAll,
    this.appliedMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Apply Coupon',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            GestureDetector(
              onTap: onSeeAll,
              child: const Row(children: [
                Text('See All', style: TextStyle(fontSize: 12)),
                Icon(Icons.chevron_right, size: 16),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 42,
          decoration: BoxDecoration(
            color: kBookingChipBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const SizedBox(width: 10),
              const Icon(Icons.discount_rounded, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: controller,
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'Enter Coupon Code',
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                height: 42,
                child: ElevatedButton(
                  onPressed: onApply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ),
        if (appliedMessage != null) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(appliedMessage!,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
        ],
      ],
    );
  }
}

/// Label on the left, value (primary colored) on the right.
class BookingPriceLine extends StatelessWidget {
  final String label;
  final String value;
  const BookingPriceLine({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          SizedBox(
            width: 110,
            child: Text(value,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

/// Bottom bar: optional price block on the left, primary button on the right
/// (or full width when no price is given).
class PriceBreakdownBar extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final String buttonText;
  final VoidCallback? onPressed;
  const PriceBreakdownBar({
    super.key,
    this.title,
    this.subtitle,
    required this.buttonText,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null)
              Text(title!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            ],
            if (title != null) const SizedBox(height: 10),
            CustomButton(text: buttonText, onPressed: onPressed),
          ],
        ),
      ),
    );
  }
}

/// Label plus a row of tappable stars (1-5).
class RatingCategoryRow extends StatelessWidget {
  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final double starSize;
  const RatingCategoryRow({
    super.key,
    required this.label,
    required this.value,
    this.onChanged,
    this.starSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: kBookingChipBg, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 128,
            child: Text(label,
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          ),
          for (var i = 1; i <= 5; i++)
            GestureDetector(
              onTap: onChanged == null ? null : () => onChanged!(i.toDouble()),
              child: Icon(
                value >= i
                    ? Icons.star_rounded
                    : (value >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
                size: starSize,
                color: const Color(0xFFFBC02D),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shared "Booking Confirmed" layout.
class ConfirmationScaffold extends StatelessWidget {
  final String title;
  final String bookingId;
  final List<BookingInfoRow> rows;
  final String primaryText;
  final VoidCallback? onPrimary;
  final String secondaryText;
  final VoidCallback? onSecondary;
  const ConfirmationScaffold({
    super.key,
    this.title = 'Booking Confirmed',
    required this.bookingId,
    required this.rows,
    this.primaryText = 'View My Booking',
    this.onPrimary,
    this.secondaryText = 'Go To Home',
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
          child: Column(
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2ECC40),
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF2ECC40).withValues(alpha: 0.35),
                        blurRadius: 24,
                        spreadRadius: 6),
                  ],
                ),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 56),
              ),
              const SizedBox(height: 34),
              Text(title,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Booking ID  ',
                      style: TextStyle(fontSize: 15, color: AppColors.textMuted)),
                  Text(bookingId,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 10),
              ...rows,
              const SizedBox(height: 26),
              CustomButton(text: primaryText, onPressed: onPrimary),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onSecondary,
                child: Text(secondaryText,
                    style: const TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple back-arrow + centered title app bar used by the funnel screens.
PreferredSizeWidget bookingAppBar(BuildContext context, String title,
    {List<Widget>? actions}) {
  return AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    leading: IconButton(
      tooltip: 'Back',
      icon: const Icon(Icons.arrow_back_ios_new_rounded,
          size: 18, color: AppColors.textPrimary),
      onPressed: () => Navigator.maybePop(context),
    ),
    title: Text(title,
        style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
    actions: actions,
  );
}

/// Labelled text field used by the "Fill your detail" screens.
class BookingField extends StatelessWidget {
  final String label;
  final String? initialValue;
  final String? hint;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final String? errorText;
  const BookingField({
    super.key,
    required this.label,
    this.initialValue,
    this.hint,
    this.keyboardType,
    this.controller,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            initialValue: controller == null ? initialValue : null,
            keyboardType: keyboardType,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: hint,
              errorText: errorText,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Network or asset image with a neutral fallback, for static booking screens.
class BookingImage extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final double radius;
  const BookingImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Container(
          width: width,
          height: height,
          color: kBookingChipBg,
          child: const Icon(Icons.apartment_rounded, color: AppColors.primaryLight),
        );
    final isNet = path.startsWith('http');
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: isNet
          ? Image.network(path,
              width: width, height: height, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback())
          : Image.asset(path,
              width: width, height: height, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback()),
    );
  }
}
