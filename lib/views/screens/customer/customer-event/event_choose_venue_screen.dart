// Figma: 1:4588 (Choose event venue)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/customer_event_static_data.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'event_guest_details_screen.dart';

/// "Choose your Event venue" - recommended hall bundle plus hall rate plans.
/// Static UI; reuses [StayRatePlan] for the plan tiles.
class EventChooseVenueScreen extends StatefulWidget {
  const EventChooseVenueScreen({super.key});

  @override
  State<EventChooseVenueScreen> createState() => _EventChooseVenueScreenState();
}

class _EventChooseVenueScreenState extends State<EventChooseVenueScreen> {
  final Map<int, int> _selected = {0: 0};

  static const _halls = ['Hall 1', 'Hall 2'];

  void _goNext() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EventGuestDetailsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: bookingAppBar(
        context,
        'Choose your Event venue 18 Aug',
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined, size: 20, color: AppColors.textPrimary),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          _recommended(),
          for (var i = 0; i < _halls.length; i++) _hallCard(i, _halls[i]),
        ],
      ),
      bottomNavigationBar: PriceBreakdownBar(
        title: '5 Rooms',
        subtitle: 'Rs 25,400 +₹2700 Taxes and charges',
        buttonText: 'Reserve',
        onPressed: _goNext,
      ),
    );
  }

  Widget _recommended() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recommended for 800 guests',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    SizedBox(height: 4),
                    Text('Main Hall 1 - Indoor',
                        style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                    SizedBox(height: 8),
                    Text('•  1000 Seating | 1500 Floating', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const BookingImage(path: kEventHallImage, width: 68, height: 62),
            ],
          ),
          const SizedBox(height: 10),
          _specRow(const [
            [Icons.ac_unit, 'AC'],
            [Icons.visibility_outlined, 'Lawns'],
            [Icons.pool_outlined, 'Pools'],
          ]),
          const SizedBox(height: 8),
          _specRow(const [
            [Icons.crop_square, 'Hall size 400m2'],
            [Icons.crop_square, 'Stage size 100m2'],
          ]),
          const SizedBox(height: 6),
          _specRow(const [
            [Icons.crop_square, 'Dining Hall 50m2'],
            [Icons.crop_square, 'Lawn size 100m2'],
          ]),
          const SizedBox(height: 8),
          const Row(children: [
            Icon(Icons.cancel_outlined, size: 14),
            SizedBox(width: 6),
            Text('Free cancellation before 18 Aug 2026', style: TextStyle(fontSize: 11)),
          ]),
          const SizedBox(height: 8),
          const Text('₹ pay online, 0% advance',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('2 AC rooms , 4 Deluxe rooms', style: TextStyle(fontSize: 13)),
          const Text('Total ₹85,120 + ₹2000 Taxes & Charges',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: _goNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Reserve', style: TextStyle(fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hallCard(int index, String name) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    _specRow(const [
                      [Icons.landscape_outlined, 'Lake View'],
                      [Icons.visibility_outlined, 'Lake View'],
                      [Icons.bed_outlined, '4bedrooms'],
                    ]),
                    const SizedBox(height: 6),
                    _specRow(const [
                      [Icons.tv, 'TV'],
                      [Icons.bed_outlined, '1 Double Bed'],
                      [Icons.straighten, 'Size 1200m2'],
                    ]),
                  ],
                ),
              ),
              const BookingImage(path: kEventHallImage, width: 68, height: 62),
            ],
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1EEFB),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var p = 0; p < staticStayRoomOffers.first.plans.length; p++) ...[
                    if (p > 0) const SizedBox(width: 10),
                    Expanded(
                      flex: p == 0 ? 6 : 4,
                      child: _planTile(index, p, staticStayRoomOffers.first.plans[p]),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planTile(int hallIndex, int planIndex, StayRatePlan plan) {
    final selected = _selected[hallIndex] == planIndex;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE5FA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: () => setState(() => _selected[hallIndex] = planIndex),
              child: Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                size: 20,
              ),
            ),
          ),
          _planLine(Icons.person_outline, plan.guestsLabel),
          _planLine(Icons.cancel_outlined, plan.cancellation),
          _planLine(Icons.payments_outlined, plan.payment),
          _planLine(Icons.receipt_long_outlined, plan.refund),
          if (plan.priceLine != null) ...[
            const SizedBox(height: 8),
            Text(plan.priceLine!,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
          if (plan.amountLine != null) ...[
            const SizedBox(height: 4),
            Text(plan.amountLine!,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
          const Spacer(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton(
              onPressed: () => setState(() => _selected[hallIndex] = planIndex),
              style: ElevatedButton.styleFrom(
                backgroundColor: selected ? AppColors.primary : Colors.white,
                foregroundColor: selected ? Colors.white : AppColors.textPrimary,
                elevation: 0,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Select', style: TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  Widget _specRow(List<List<Object>> items) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        for (final it in items)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(it[0] as IconData, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(it[1] as String,
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ]),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4DEF7)),
      ),
      child: child,
    );
  }
}
