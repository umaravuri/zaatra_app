// Figma: 1:4112 (Event detail)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'event_choose_venue_screen.dart';

/// Event hall detail page. Static UI with sample content.
class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  String _slot = 'Morning 7:00 - 13 :00';
  bool _aboutExpanded = false;
  bool _amenitiesExpanded = false;

  static const _amenities = [
    ['Bride room with Toilets', Icons.meeting_room_outlined],
    ['Groom room with toilet', Icons.meeting_room_outlined],
    ['Lift', Icons.elevator_outlined],
    ['Separate Toilets', Icons.wc_outlined],
    ['Ramp', Icons.accessible_forward_outlined],
    ['Power backup generator', Icons.power_outlined],
    ['Lighting', Icons.light_outlined],
    ['Kitchen', Icons.kitchen_outlined],
  ];

  static const _ratings = [
    ['Cleanliness', 4.3],
    ['Comfort', 4.1],
    ['Amenities', 4.3],
    ['Locations', 4.3],
    ['Staff', 4.3],
    ['Value For Money', 5.0],
  ];

  static const _faqs = [
    [
      '1. What time is check-in and check-out?',
      'Check-in is usually from 2:00 PM, and check-out is usually by 12:00 PM. Early check-in or late check-out may be available upon request.'
    ],
    [
      '2. Is the hotel close to Hyderabad Airport?',
      'Yes. Novotel Hyderabad Airport is located close to Rajiv Gandhi International Airport, making it convenient for travelers.'
    ],
    [
      '3. Does the hotel provide airport transfers?',
      'Yes, airport transfer services are available. Guests can contact the hotel to confirm availability and charges.'
    ],
    [
      '4. Does the hotel offer free Wi-Fi?',
      'Yes, complimentary Wi-Fi is available for guests.'
    ],
    [
      '5. Does the hotel have restaurants?',
      'Yes, guests can enjoy a variety of dining options serving local and international cuisine.'
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _hero(context),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      _gallery(),
                      const SizedBox(height: 18),
                      _titleBlock(),
                      const SizedBox(height: 14),
                      _dateCard(),
                      const SizedBox(height: 14),
                      _pricingLines(),
                      const SizedBox(height: 18),
                      _section('About Property'),
                      Text(
                        'Expense Luxury Resort with friends and family and have ' * 3 +
                            (_aboutExpanded
                                ? 'Spacious halls, a lawn, in-house catering and ample parking make this venue ideal for weddings and large celebrations.'
                                : ''),
                        style: const TextStyle(fontSize: 12, height: 1.5),
                      ),
                      const SizedBox(height: 12),
                      _showMore(
                          _aboutExpanded, () => setState(() => _aboutExpanded = !_aboutExpanded)),
                      const SizedBox(height: 18),
                      _section('Amenities'),
                      _amenityGrid(),
                      const SizedBox(height: 12),
                      _showMore(_amenitiesExpanded,
                          () => setState(() => _amenitiesExpanded = !_amenitiesExpanded)),
                      const SizedBox(height: 18),
                      _section('Guests review'),
                      _reviewSummary(),
                      const SizedBox(height: 18),
                      _section('What Our Guests say'),
                      _guestQuote(),
                      const SizedBox(height: 18),
                      _section("FAQ'S"),
                      for (final f in _faqs) _faq(f[0], f[1]),
                      const SizedBox(height: 10),
                      _askHost(),
                      const SizedBox(height: 18),
                      _section('Location'),
                      _mapPlaceholder(),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                            '•  The Exact location Will be shared after booking confirmation.',
                            style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(height: 8),
                      _section('Policies'),
                      _policy('Cancellation Policy :',
                          'for 24 hours cancel before 17 th august for a particle refer'),
                      _policy('Property Roles :',
                          'Check in from 14 : 00 PM Check Out : 1100 AM , 12 Guests Maximum'),
                      _policy('Decor, Catering, DJ , Liquor rules :', 'In House Dj mandorite'),
                      const SizedBox(height: 10),
                      Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: kBookingChipBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('see policies of property  >',
                            style: TextStyle(fontSize: 13, color: AppColors.primary)),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: CustomButton(
                text: 'See Availability',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EventChooseVenueScreen()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context) {
    return Stack(
      children: [
        BookingImage(path: kEventHallImage, width: double.infinity, height: 250, radius: 0),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 12,
          child: _roundIcon(Icons.arrow_back_ios_new_rounded,
              onTap: () => Navigator.maybePop(context)),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 12,
          child: Row(children: [
            _roundIcon(Icons.favorite_border, onTap: () {}),
            const SizedBox(width: 8),
            _roundIcon(Icons.share_outlined, onTap: () {}),
          ]),
        ),
      ],
    );
  }

  Widget _roundIcon(IconData icon, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: const BoxDecoration(color: Colors.white70, shape: BoxShape.circle),
        child: Icon(icon, size: 17),
      ),
    );
  }

  Widget _gallery() {
    Widget tile(double w, double h, {Widget? overlay}) => Stack(children: [
          BookingImage(path: kEventHallImage, width: w, height: h, radius: 6),
          if (overlay != null) Positioned.fill(child: overlay),
        ]);
    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth - 16) / 3;
      return Column(children: [
        Row(children: [
          tile(w, 76),
          const SizedBox(width: 8),
          tile(w, 76),
          const SizedBox(width: 8),
          tile(w, 76),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          tile((w * 2) + 8, 76),
          const SizedBox(width: 8),
          tile(
            w,
            76,
            overlay: Container(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: const Text('View More',
                  style: TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ),
        ]),
      ]);
    });
  }

  Widget _titleBlock() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('The Luxury Halls',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              SizedBox(height: 6),
              Row(children: [
                Icon(Icons.star_rounded, size: 14, color: Color(0xFFE8590C)),
                Text('  4.8 ( 12 Reviews ).Very good', style: TextStyle(fontSize: 12)),
              ]),
              SizedBox(height: 4),
              Row(children: [
                Icon(Icons.location_on, size: 14),
                Text(' 01 , KRCR Colony Rd, Hyderabad', style: TextStyle(fontSize: 11)),
              ]),
              SizedBox(height: 2),
              Text('2.5 KMs Away', style: TextStyle(fontSize: 11)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F0F5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text('Banquet Halls', style: TextStyle(fontSize: 11)),
        ),
      ],
    );
  }

  Widget _dateCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Event date', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Container(
                height: 38,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(8)),
                child: const Text('15 Aug , Fri ,10:00 PM', style: TextStyle(fontSize: 13)),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.edit_calendar_outlined, size: 18, color: AppColors.primary),
            ),
          ]),
          const SizedBox(height: 10),
          for (final s in const ['Morning 7:00 - 13 :00', 'Afternoon 16:00 - 20 :00'])
            InkWell(
              onTap: () => setState(() => _slot = s),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _slot == s ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: _slot == s
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Text(s, style: const TextStyle(fontSize: 13)),
                ]),
              ),
            ),
          const SizedBox(height: 4),
          Row(children: [
            const Text('Custom Time', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 14),
            for (final t in const ['16:00', '16:00']) ...[
              Container(
                width: 56,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(6)),
                child: Text(t, style: const TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.primary),
          ]),
        ],
      ),
    );
  }

  Widget _pricingLines() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('800 Guests ,veg plate ₹500 for 300 guests ,',
            style: TextStyle(fontSize: 12, height: 1.6)),
        Text('Non veg plate ₹600 for 500 guests.', style: TextStyle(fontSize: 12, height: 1.6)),
        Text('2 AC rooms 4 Deluxe rooms', style: TextStyle(fontSize: 12, height: 1.6)),
        Text('Price for 1 Day,1000 Guests', style: TextStyle(fontSize: 12, height: 1.6)),
        SizedBox(height: 4),
        Text('₹85,000+₹5000 Taxes & Charges',
            style: TextStyle(fontSize: 12, color: AppColors.primary)),
      ],
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      );

  Widget _showMore(bool expanded, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFEDE9FA),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(expanded ? 'Show Less' : 'Show More',
            style: const TextStyle(fontSize: 12, color: AppColors.primary)),
      ),
    );
  }

  Widget _amenityGrid() {
    const shown = _amenities;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final a in shown)
          Container(
            width: (MediaQuery.of(context).size.width - 32 - 16) / 3,
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE5E3EE)),
            ),
            child: Row(children: [
              Icon(a[1] as IconData, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(a[0] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10)),
              ),
            ]),
          ),
      ],
    );
  }

  Widget _reviewSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: const Color(0xFFFFEFD9), borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.star_rounded, size: 14, color: Color(0xFFF08C00)),
              Text(' 4.9', style: TextStyle(fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 10),
          const Text('Fabulous (41 Reviews)', style: TextStyle(fontSize: 11)),
        ]),
        const SizedBox(height: 12),
        Wrap(
          runSpacing: 10,
          spacing: 18,
          children: [
            for (final r in _ratings)
              SizedBox(
                width: (MediaQuery.of(context).size.width - 32 - 18) / 2,
                child: Column(children: [
                  Row(children: [
                    Expanded(child: Text(r[0] as String, style: const TextStyle(fontSize: 11))),
                    Text('${r[1]}', style: const TextStyle(fontSize: 11)),
                  ]),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (r[1] as double) / 5,
                      minHeight: 5,
                      backgroundColor: const Color(0xFFE5E3EE),
                      color: AppColors.primary,
                    ),
                  ),
                ]),
              ),
          ],
        ),
      ],
    );
  }

  Widget _guestQuote() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEEDF2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(radius: 14, backgroundColor: Color(0xFFBDB6D8)),
            SizedBox(width: 10),
            Expanded(
                child: Text('Madhu K . Warangal in Hyderabad',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500))),
            Icon(Icons.star_rounded, size: 14, color: Color(0xFFE8590C)),
            Text(' 4.3', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
          SizedBox(height: 10),
          Text(
              'This room is very comfortable and clean , perfect for a good night , check in and check out was smooth',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _faq(String q, String a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(q, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(a,
              style: const TextStyle(
                  fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _askHost() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E3EE)),
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Have A Question ?', style: TextStyle(fontSize: 11)),
                SizedBox(height: 8),
                Text('Ask the host about the property details...........',
                    style: TextStyle(fontSize: 10)),
                SizedBox(height: 40),
              ],
            ),
          ),
          Container(
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFC9BDF2),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(10)),
            ),
            child: const Text('Message Host',
                style: TextStyle(fontSize: 13, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Widget _mapPlaceholder() {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEF5),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.location_on, color: Color(0xFFE03131), size: 32),
    );
  }

  Widget _policy(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 4, right: 8),
            child: Icon(Icons.circle, size: 7),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        decoration: TextDecoration.underline)),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 20),
        ],
      ),
    );
  }
}
