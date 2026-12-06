// Figma: 1:3593 (Event results)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'event_detail_screen.dart';

/// Event hall search results. Static UI backed by [staticEventHalls].
class EventSearchResultsScreen extends StatelessWidget {
  final String location;
  const EventSearchResultsScreen({super.key, this.location = 'Goa, India'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
                8, MediaQuery.of(context).padding.top + 8, 16, 22),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 18),
                  onPressed: () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(location,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      const Text('12 May - 15 May . 2 guest, 1 child ,1 room',
                          style: TextStyle(color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.search, color: Colors.white),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Row(
              children: const [
                Expanded(child: _ToolPill(icon: Icons.swap_vert_rounded, label: 'Sort')),
                SizedBox(width: 12),
                Expanded(child: _ToolPill(icon: Icons.filter_list_rounded, label: 'Filter')),
                SizedBox(width: 12),
                Expanded(child: _ToolPill(icon: Icons.map_outlined, label: 'Map')),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: staticEventHalls.length,
              itemBuilder: (context, i) => _HallCard(
                hall: staticEventHalls[i],
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EventDetailScreen()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ToolPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: kBookingChipBg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

class _HallCard extends StatelessWidget {
  final EventHall hall;
  final VoidCallback onTap;
  const _HallCard({required this.hall, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE9E6F3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                BookingImage(path: hall.image, width: 90, height: 176, radius: 6),
                const Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(Icons.favorite_border, color: Colors.white, size: 18),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(hall.name,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEFD9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(children: [
                          Text(hall.rating.toString(),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          const SizedBox(width: 2),
                          const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF08C00)),
                        ]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(hall.city,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 6),
                  Text.rich(TextSpan(
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    children: [
                      const TextSpan(text: 'Capacity : '),
                      TextSpan(
                          text: '${hall.seating}',
                          style: const TextStyle(color: AppColors.primary)),
                      const TextSpan(text: ' Seating , '),
                      TextSpan(
                          text: '${hall.floating}',
                          style: const TextStyle(color: AppColors.primary)),
                      const TextSpan(text: ' Floating'),
                    ],
                  )),
                  const SizedBox(height: 6),
                  Text(hall.facilities,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Text(hall.policy,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(hall.extras,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Text(hall.priceFor,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text.rich(TextSpan(
                    children: [
                      TextSpan(
                          text: '${hall.amount} + ${hall.taxes}',
                          style: const TextStyle(
                              color: AppColors.primary, fontWeight: FontWeight.w600)),
                      const TextSpan(text: ' Taxes & Charges'),
                    ],
                    style: const TextStyle(fontSize: 13),
                  )),
                  const SizedBox(height: 6),
                  Row(children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFFE03131)),
                    const SizedBox(width: 4),
                    Text(hall.distance, style: const TextStyle(fontSize: 11)),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
