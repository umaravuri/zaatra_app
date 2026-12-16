// Figma: 1:1447 (Cities)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'stay_rate_sheet.dart';

/// City page (e.g. Hyderabad): about, stays and event halls nearby, reviews,
/// FAQs and map. Static UI with sample content from the Figma file.
class CityDetailScreen extends StatelessWidget {
  final String city;
  final VoidCallback? onBrowseStays;
  final VoidCallback? onBrowseEventHalls;
  const CityDetailScreen({
    super.key,
    this.city = 'The Hyderabad , Telengana',
    this.onBrowseStays,
    this.onBrowseEventHalls,
  });

  static const _cityImage = 'assets/images/customer_dashboard_heritage_sample.png';
  static const _stayImage = 'assets/images/customer_dashboard_stay_sample.png';
  static const _hallImage = 'assets/images/event_unit_banquet_sample.png';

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
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(children: [
            const BookingImage(
                path: _cityImage, width: double.infinity, height: 200, radius: 0),
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 8,
              right: 16,
              child: Row(children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 18),
                  onPressed: () => Navigator.maybePop(context),
                ),
                const Expanded(
                  child: Text('Cities',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 40),
              ]),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                LayoutBuilder(builder: (context, c) {
                  final w = (c.maxWidth - 16) / 3;
                  return Row(children: [
                    const BookingImage(path: _cityImage, width: 0, height: 70, radius: 6)
                        .wrap(w),
                    const SizedBox(width: 8),
                    const BookingImage(path: _stayImage, width: 0, height: 70, radius: 6)
                        .wrap(w),
                    const SizedBox(width: 8),
                    Stack(children: [
                      const BookingImage(path: _cityImage, width: 0, height: 70, radius: 6)
                          .wrap(w),
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                              color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                          alignment: Alignment.center,
                          child: const Text('View More 20 +',
                              style: TextStyle(color: Colors.white, fontSize: 11)),
                        ),
                      ),
                    ]),
                  ]);
                }),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(city,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        const Row(children: [
                          Text('4.8 ',
                              style: TextStyle(fontSize: 12, color: Color(0xFFE8590C))),
                          Icon(Icons.star_rounded, size: 14, color: Color(0xFFE8590C)),
                          Text('  ( 1000 + Customers view)', style: TextStyle(fontSize: 12)),
                        ]),
                      ],
                    ),
                  ),
                  const Text('2.5 KM', style: TextStyle(fontSize: 12, color: Color(0xFFE03131))),
                ]),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2DEEF)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('About',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      SizedBox(height: 6),
                      Text(
                          'Experience the perfect blend of heritage, technology, and vibrant city life. Discover the charm of Hyderabad, from the iconic Charminar and historic palaces to world-class IT hubs, delicious cuisine, and lively streets. A city where timeless traditions meet a modern lifestyle. Explore Hyderabad →',
                          style: TextStyle(
                              fontSize: 10, height: 1.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Stay Near by',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                for (var i = 0; i < 5; i++) const _NearbyTile(image: _stayImage),
                CustomButton(text: 'Browser & Book on zaatra', onPressed: onBrowseStays),
                const SizedBox(height: 18),
                const Text('Event Halls Nearby',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                for (var i = 0; i < 5; i++) const _NearbyTile(image: _hallImage),
                CustomButton(text: 'Browser & Book on zaatra', onPressed: onBrowseEventHalls),
                const SizedBox(height: 18),
                const Text('Reviews',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEDF2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        CircleAvatar(radius: 13, backgroundColor: Color(0xFFBDB6D8)),
                        SizedBox(width: 10),
                        Expanded(
                            child: Text('Madhu K . Warangal in Hyderabad',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500))),
                        Icon(Icons.star_rounded, size: 14, color: Color(0xFFE8590C)),
                        Text(' 4.3',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ]),
                      SizedBox(height: 10),
                      Text(
                          'This room is very comfortable and clean , perfect for a good night , check in and check out was smooth',
                          style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                CustomButton(
                  text: 'Post Your reviews',
                  onPressed: () => StayRateSheet.show(
                    context,
                    propertyTitle: city,
                    propertyLocation: city,
                    propertyImage: _cityImage,
                  ),
                ),
                const SizedBox(height: 18),
                const Text("FAQ'S",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                for (final f in _faqs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f[0],
                            style:
                                const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(f[1],
                            style: const TextStyle(
                                fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                const Text('Locations',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Container(
                  height: 220,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EEF5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.location_on, color: Color(0xFFE03131), size: 32),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

extension on BookingImage {
  /// Gives the image a concrete width inside a Row.
  Widget wrap(double width) => SizedBox(
        width: width,
        child: BookingImage(path: path, width: width, height: height, radius: radius),
      );
}

class _NearbyTile extends StatelessWidget {
  final String image;
  const _NearbyTile({required this.image});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookingImage(path: image, width: 78, height: 66, radius: 4),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Novatel Hotel',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                SizedBox(height: 6),
                Text('₹ 4,500 / 1 night.', style: TextStyle(fontSize: 11)),
                SizedBox(height: 4),
                Text.rich(TextSpan(
                  style: TextStyle(fontSize: 11),
                  children: [
                    TextSpan(text: '4.5', style: TextStyle(color: Color(0xFFE8590C))),
                    TextSpan(text: ' Rating (1000+ viewed)'),
                  ],
                )),
              ],
            ),
          ),
          const Text('2.5 KM', style: TextStyle(fontSize: 11, color: Color(0xFFE03131))),
        ],
      ),
    );
  }
}
