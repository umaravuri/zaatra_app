// Figma: 1:3310 (View details of my booking - event halls)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';
import '../customer-common/help_support_screen_48.dart';

/// "View details of my booking" for an event hall. Static UI with sample
/// content from the Figma file; actions show placeholders.
class EventBookingDetailsScreen extends StatelessWidget {
  const EventBookingDetailsScreen({super.key});

  static const _amenities = [
    [Icons.wifi, 'Wi-Fi'],
    [Icons.tv, 'Tv'],
    [Icons.kitchen_outlined, 'Kitchen'],
    [Icons.local_parking, 'Parking'],
    [Icons.pool, 'Pool'],
    [Icons.local_laundry_service_outlined, 'Washing'],
    [Icons.local_fire_department_outlined, 'hot water'],
    [Icons.free_breakfast_outlined, 'Break fast'],
    [Icons.restaurant_outlined, 'Lunch'],
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(children: [
            const BookingImage(
                path: kEventHallImage, width: double.infinity, height: 250, radius: 0),
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 12,
              child: InkWell(
                onTap: () => Navigator.maybePop(context),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration:
                      const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                ),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                _gallery(),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Event Hall',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          SizedBox(height: 4),
                          Row(children: [
                            Icon(Icons.location_on, size: 13),
                            Text(' 01 , KRCR Colony Rd, Hyderabad',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ]),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: const Color(0xFFFFEFD9),
                          borderRadius: BorderRadius.circular(8)),
                      child: const Row(children: [
                        Icon(Icons.star_rounded, size: 14, color: Color(0xFFF08C00)),
                        Text(' 4.9', style: TextStyle(fontSize: 12)),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Table(
                  columnWidths: const {
                    0: FixedColumnWidth(48),
                    1: FlexColumnWidth(),
                    2: FixedColumnWidth(54),
                    3: FlexColumnWidth(),
                  },
                  children: const [
                    TableRow(children: [
                      _Cell('Event', muted: true),
                      _Cell(':  Marriage'),
                      _Cell('Time', muted: true),
                      _Cell(':  6:00 - 20:00'),
                    ]),
                    TableRow(children: [
                      _Cell('Date', muted: true),
                      _Cell(':  29 Aug 2026'),
                      _Cell('Guests', muted: true),
                      _Cell(':  200 members'),
                    ]),
                    TableRow(children: [
                      _Cell('Hall', muted: true),
                      _Cell(':  Main Hall 2'),
                      _Cell(''),
                      _Cell(''),
                    ]),
                  ],
                ),
                const SizedBox(height: 12),
                const Text.rich(TextSpan(children: [
                  TextSpan(
                      text: '₹ 3000',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  TextSpan(
                      text: ' / night',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ])),
                const SizedBox(height: 16),
                const Text('Popular Amenities',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in _amenities)
                      Container(
                        width: (width - 32 - 16) / 3,
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(children: [
                          Icon(a[0] as IconData, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(a[1] as String,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ]),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                CustomButton(text: 'View More', onPressed: () {}),
                const SizedBox(height: 18),
                const Text('Host', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                _hostCard(),
                const SizedBox(height: 18),
                const Text('Payment Summery',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                _paymentCard(),
                const SizedBox(height: 18),
                const Text('Location',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EEF5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.location_on, color: Color(0xFFE03131), size: 32),
                ),
                const SizedBox(height: 18),
                _outlineAction(Icons.download_outlined, 'Download invoice', () {}),
                const SizedBox(height: 10),
                _outlineAction(Icons.cancel_presentation_outlined, 'Cancellation policy', () {}),
                const SizedBox(height: 14),
                CustomButton(text: 'Cancel Booking', onPressed: () {}),
                const SizedBox(height: 10),
                _outlineAction(Icons.download_outlined, 'Booking terms', () {}),
                const SizedBox(height: 14),
                CustomButton(
                  text: 'Get support',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gallery() {
    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth - 16) / 3;
      Widget tile(double width, {Widget? overlay}) => Stack(children: [
            BookingImage(path: kEventHallImage, width: width, height: 78, radius: 6),
            if (overlay != null) Positioned.fill(child: overlay),
          ]);
      return Column(children: [
        Row(children: [
          tile(w),
          const SizedBox(width: 8),
          tile(w),
          const SizedBox(width: 8),
          tile(w),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          tile(w * 2 + 8),
          const SizedBox(width: 8),
          tile(
            w,
            overlay: Container(
              decoration: BoxDecoration(
                  color: Colors.black54, borderRadius: BorderRadius.circular(6)),
              alignment: Alignment.center,
              child: const Text('View More',
                  style: TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ),
        ]),
      ]);
    });
  }

  Widget _hostCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryLight),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 74,
                height: 74,
                decoration: const BoxDecoration(
                    color: Color(0xFFE3F4EA), shape: BoxShape.circle),
                child: const Icon(Icons.apartment_rounded,
                    size: 38, color: Color(0xFF3B82A0)),
              ),
              const SizedBox(width: 20),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ramu host 4 years',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    SizedBox(height: 10),
                    Text('Respond in 1 year', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ]),
          ),
          Container(
            height: 46,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(9)),
            ),
            child: const Text('Send to Message',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _paymentCard() {
    Widget line(String l, String v, {Color? color, bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(l, style: const TextStyle(fontSize: 12))),
            Text(v,
                style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: bold ? FontWeight.w600 : FontWeight.w500)),
          ]),
        );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2DEEF)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(children: [
              Row(children: [
                const Text('Base price ', style: TextStyle(fontSize: 12)),
                const Text('(2 nights )',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const Icon(Icons.keyboard_arrow_down, size: 18),
                const Spacer(),
                const Text('₹5,300', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              ]),
              line('Total Discount', '-₹3,00', color: const Color(0xFFE03131)),
              line('Price after discount', '₹5,300'),
              line('Taxes & services fees', '₹300', color: const Color(0xFF2E7D32)),
              line('Total amount to be paid', '₹5,000'),
            ]),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(children: [
              line('Advanced paid (2000)', '₹2,000'),
              line('At venue', '₹1,456'),
            ]),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Booking Details',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                line('Booking ID', '#568954'),
                line('Booking by Ramu', '+ 91 000-000-0000'),
                line('Booked request', '10, May 2026, 10:26 PM'),
                line('Host accepted', '10, May 2026, 10:26 PM'),
                line('Check in', '10, May 2026, 10:26 PM'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _outlineAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2DEEF)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final bool muted;
  const _Cell(this.text, {this.muted = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(text,
          style: TextStyle(
              fontSize: 11,
              color: muted ? AppColors.textSecondary : AppColors.textPrimary)),
    );
  }
}
