// Figma: 1:4343 (Choose Stay)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay/stay_availability.dart';
import '../../../../models/stay/stay_booking_session.dart';
import '../../../../models/stay/stay_quote.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'stay_guest_details_screen.dart';

/// "Choose your stay": recommended package plus the property's room units,
/// each with occupancy plans. Data from `GET /properties/:id/availability`;
/// totals from `POST /bookings/calculate-stay`.
class SelectRoomScreen extends StatefulWidget {
  final StayBookingSession session;
  const SelectRoomScreen({super.key, required this.session});

  @override
  State<SelectRoomScreen> createState() => _SelectRoomScreenState();
}

class _Pick {
  int rooms;
  int guests;
  _Pick(this.rooms, this.guests);
}

class _SelectRoomScreenState extends State<SelectRoomScreen> {
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  StayAvailability? _availability;
  bool _loading = true;
  String? _error;

  /// unitId -> chosen rooms + occupancy
  final Map<String, _Pick> _picks = {};
  StayQuote? _quote;
  bool _quoting = false;
  String? _quoteError;
  int _quoteSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await CustomerStayService.getAvailability(widget.session.propertyId, widget.session.query);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _availability = res.data;
      _error = res.ok ? null : res.message;
    });
  }

  List<SelectedUnitLine> _lines() => _picks.entries
      .map((e) => SelectedUnitLine(unitId: e.key, roomsBooked: e.value.rooms, occupancyGuests: e.value.guests))
      .toList();

  Future<void> _requote() async {
    final lines = _lines();
    final seq = ++_quoteSeq;
    if (lines.isEmpty) {
      setState(() {
        _quote = null;
        _quoteError = null;
        _quoting = false;
      });
      return;
    }
    setState(() {
      _quoting = true;
      _quoteError = null;
    });
    final res = await CustomerStayService.calculateStay(widget.session.copyWith(selectedUnits: lines));
    if (!mounted || seq != _quoteSeq) return;
    setState(() {
      _quoting = false;
      _quote = res.data;
      _quoteError = res.ok ? null : res.message;
    });
  }

  void _select(StayUnit unit, OccupancyPlan plan) {
    _picks[unit.unitId] = _Pick(_picks[unit.unitId]?.rooms ?? 1, plan.guests);
    setState(() {});
    _requote();
  }

  void _setRooms(StayUnit unit, int rooms) {
    if (rooms <= 0) {
      _picks.remove(unit.unitId);
    } else {
      _picks[unit.unitId]!.rooms = rooms.clamp(1, unit.availableRooms);
    }
    setState(() {});
    _requote();
  }

  void _applyPackage(RecommendedPackage p) {
    _picks
      ..clear()
      ..addEntries(p.selectedUnits.map((l) => MapEntry(l.unitId, _Pick(l.roomsBooked, l.occupancyGuests))));
    setState(() {});
    _requote();
  }

  void _goNext() {
    final lines = _lines();
    if (lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a room to continue')));
      return;
    }
    if (_quote == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_quoteError ?? 'Calculating the price, please wait')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StayGuestDetailsScreen(session: widget.session.copyWith(selectedUnits: lines, quote: _quote)),
      ),
    );
  }

  String _fmt(DateTime d) => '${d.day} ${_months[d.month - 1].toLowerCase()}';

  String _title() {
    final q = widget.session.query;
    if (q.checkIn != null && q.checkOut != null) {
      return 'Choose your stay ${_fmt(q.checkIn!)} - ${_fmt(q.checkOut!)}';
    }
    return 'Choose your stay';
  }

  @override
  Widget build(BuildContext context) {
    final totalRooms = _picks.values.fold(0, (a, p) => a + p.rooms);
    final q = _quote;
    String? subtitle;
    if (_quoting) {
      subtitle = 'Calculating price...';
    } else if (_quoteError != null) {
      subtitle = _quoteError;
    } else if (q != null) {
      subtitle = [
        if (q.roomPriceTotal != null) '₹${q.roomPriceTotal!.round()}',
        if (q.taxesAndCharges != null) '+ ₹${q.taxesAndCharges!.round()} Taxes and charges',
      ].join(' ');
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: bookingAppBar(context, _title()),
      body: _buildBody(),
      bottomNavigationBar: _availability == null
          ? null
          : PriceBreakdownBar(
              title: totalRooms == 0 ? 'No room selected' : '$totalRooms ${totalRooms == 1 ? 'Room' : 'Rooms'}',
              subtitle: subtitle,
              buttonText: 'Reserve',
              onPressed: _goNext,
            ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_error != null || _availability == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Could not load rooms.',
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final a = _availability!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        if (a.recommendedPackage != null) _recommendedCard(a.recommendedPackage!),
        if (a.units.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text('No rooms are available for these dates.',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
          ),
        for (final u in a.units) _roomCard(u),
      ],
    );
  }

  String _bedsText(Map<String, dynamic> beds) => beds.entries
      .where((e) => e.value is num && (e.value as num) > 0)
      .map((e) => '${e.value} ${e.key}')
      .join(', ');

  List<String> _specs(StayUnit u) => [
        if (_bedsText(u.beds).isNotEmpty) _bedsText(u.beds),
        if (u.roomSize != null) 'Size ${u.roomSize} ${u.roomSizeUnit ?? ''}'.trim(),
        if (u.maxGuests != null) 'Up to ${u.maxGuests} guests',
      ];

  Widget _recommendedCard(RecommendedPackage p) {
    final lines = p.selectedUnits.map((l) => '${l.roomsBooked}x ${l.unitName ?? ''}'.trim()).toList();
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
                    if (p.title != null)
                      Text(p.title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    if (p.subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(p.subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                    ],
                    if (lines.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      for (final l in lines) Text(l, style: const TextStyle(fontSize: 13)),
                    ],
                  ],
                ),
              ),
              if (p.selectedUnits.isNotEmpty && p.selectedUnits.first.image != null)
                BookingImage(path: p.selectedUnits.first.image!, width: 62, height: 62),
            ],
          ),
          if (p.cancellationText != null) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.cancel_outlined, size: 14),
              const SizedBox(width: 6),
              Expanded(child: Text(p.cancellationText!, style: const TextStyle(fontSize: 11))),
            ]),
          ],
          if (p.paymentText != null) ...[
            const SizedBox(height: 8),
            Text(p.paymentText!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
          if (p.totalPriceText != null) ...[
            const SizedBox(height: 8),
            Text(p.totalPriceText!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () => _applyPackage(p),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Select this package', style: TextStyle(fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roomCard(StayUnit u) {
    final pick = _picks[u.unitId];
    final image = u.image ?? (u.photos.isNotEmpty ? u.photos.first : null);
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
                    Text(u.roomName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    for (final s in _specs(u))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(s, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ),
                    Text(
                      u.canBook ? '${u.availableRooms} left' : 'Not available',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: u.canBook ? const Color(0xFF2E7D32) : Colors.redAccent,
                      ),
                    ),
                    if (u.bookingAcceptance == 'review_request')
                      const Text('Host approval required',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              if (image != null) BookingImage(path: image, width: 62, height: 62),
            ],
          ),
          if (u.canBook && u.occupancyPlans.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFF1EEFB), borderRadius: BorderRadius.circular(10)),
              child: Column(
                children: [
                  for (final plan in u.occupancyPlans) _planTile(u, plan, pick?.guests == plan.guests),
                ],
              ),
            ),
          ],
          if (pick != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Rooms', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => _setRooms(u, pick.rooms - 1),
                    ),
                    Text('${pick.rooms}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: pick.rooms < u.availableRooms ? () => _setRooms(u, pick.rooms + 1) : null,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _planTile(StayUnit u, OccupancyPlan plan, bool selected) {
    final price = plan.totalWithTaxes != null ? 'Total ₹${plan.totalWithTaxes!.round()}' : null;
    return GestureDetector(
      onTap: () => _select(u, plan),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFEAE5FA),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _planLine(Icons.person_outline, plan.label ?? '${plan.guests} guests'),
                  if (plan.refundableText != null) _planLine(Icons.cancel_outlined, plan.refundableText!),
                  if (plan.paymentModeText != null) _planLine(Icons.payments_outlined, plan.paymentModeText!),
                  if (plan.nightlyRate != null)
                    _planLine(Icons.receipt_long_outlined, '₹${plan.nightlyRate!.round()} per night'),
                  if (price != null)
                    Text(price, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ],
        ),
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
          Expanded(child: Text(text, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
        ],
      ),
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
