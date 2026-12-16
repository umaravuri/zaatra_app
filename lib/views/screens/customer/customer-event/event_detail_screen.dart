// Figma: 1:4112 (Event detail)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
import 'event_choose_venue_screen.dart';
import 'event_host_chat_screen.dart';

/// Event hall detail page backed by `GET /api/properties/events/:id`.
class EventDetailScreen extends StatefulWidget {
  final String propertyId;
  final String? date;
  final int guests;
  final String? eventType;

  const EventDetailScreen({
    super.key,
    required this.propertyId,
    this.date,
    this.guests = 300,
    this.eventType,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  EventDetailModel? _detail;
  bool _loading = true;
  String? _error;
  bool _wishlisted = false;
  int _selectedSlotIndex = 0;
  bool _aboutExpanded = false;
  bool _amenitiesExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await EventApiService.getEventDetails(
        widget.propertyId,
        date: widget.date,
        guests: widget.guests,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _wishlisted = detail.isWishlisted;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _toggleWishlist() async {
    final prev = _wishlisted;
    setState(() => _wishlisted = !prev);
    try {
      await EventApiService.toggleWishlist(widget.propertyId);
    } catch (_) {
      if (mounted) setState(() => _wishlisted = prev);
    }
  }

  Future<void> _showMessageHostDialog() async {
    final ctrl = TextEditingController();
    String? createdConversationId;
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Message Host'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Ask about availability, catering, or custom packages...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final msg = ctrl.text.trim();
              if (msg.isEmpty) return;
              try {
                final res = await EventApiService.messageHost(widget.propertyId, {
                  'message': msg,
                  if (widget.date != null) 'date': widget.date,
                  'guests': widget.guests,
                });
                createdConversationId = (res['conversationId'] ?? '').toString().trim();
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (sent == true && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventHostChatScreen(
            conversationId: createdConversationId != null && createdConversationId!.isNotEmpty
                ? createdConversationId
                : null,
            propertyId: widget.propertyId,
            propertyTitle: _detail?.name,
            initialDetails: {
              if (widget.eventType != null && widget.eventType!.isNotEmpty)
                'eventType': widget.eventType,
              if (widget.date != null && widget.date!.isNotEmpty) 'date': widget.date,
              'guests': widget.guests,
              if (_detail != null && _detail!.pricingSummary.grandTotal > 0) ...{
                'price': _detail!.pricingSummary.grandTotal,
                if (_detail!.pricingSummary.taxesAndCharges > 0)
                  'taxes': _detail!.pricingSummary.taxesAndCharges,
              } else if (_detail != null && _detail!.pricingSummary.hallRent > 0) ...{
                'price': _detail!.pricingSummary.hallRent,
              },
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || _detail == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: const Text('Event Hall')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error ?? 'Failed to load details',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                CustomButton(text: 'Retry', onPressed: _loadDetails),
              ],
            ),
          ),
        ),
      );
    }

    final d = _detail!;
    final selectedSlot = d.timeSlots.isNotEmpty
        ? d.timeSlots[_selectedSlotIndex.clamp(0, d.timeSlots.length - 1)]
        : null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _hero(context, d),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      if (d.photos.length > 1) _gallery(d.photos),
                      const SizedBox(height: 18),
                      _titleBlock(d),
                      const SizedBox(height: 14),
                      if (d.timeSlots.isNotEmpty) _timeSlotsCard(d.timeSlots),
                      const SizedBox(height: 14),
                      _pricingLines(d.pricingSummary),
                      const SizedBox(height: 18),
                      _section('About Property'),
                      Text(
                        d.aboutProperty,
                        maxLines: _aboutExpanded ? null : 3,
                        overflow: _aboutExpanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, height: 1.5),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () =>
                            setState(() => _aboutExpanded = !_aboutExpanded),
                        child: Text(
                          _aboutExpanded ? 'Show less' : 'Show more',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (d.amenities.isNotEmpty) ...[
                        _section('Amenities'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: (_amenitiesExpanded
                                  ? d.amenities
                                  : d.amenities.take(6).toList())
                              .map((a) => Chip(
                                    label: Text(a,
                                        style: const TextStyle(fontSize: 11)),
                                    backgroundColor: const Color(0xFFF6F4FC),
                                  ))
                              .toList(),
                        ),
                        if (d.amenities.length > 6)
                          TextButton(
                            onPressed: () => setState(
                                () => _amenitiesExpanded = !_amenitiesExpanded),
                            child: Text(
                                _amenitiesExpanded ? 'Show less' : 'Show all'),
                          ),
                        const SizedBox(height: 18),
                      ],
                      if (d.reviewsSummary.totalReviews > 0) ...[
                        _section(
                            'Reviews (${d.reviewsSummary.overallRating.toStringAsFixed(1)} • ${d.reviewsSummary.totalReviews})'),
                        for (final r in d.reviewsSummary.items.take(3))
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAFAFC),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: const Color(0xFFEFEDF6)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(r.customerName,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600)),
                                    Text('★ ${r.rating.toStringAsFixed(1)}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFFF59E0B))),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(r.comment,
                                    style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                          ),
                        const SizedBox(height: 14),
                      ],
                      if (d.faqs.isNotEmpty) ...[
                        _section('FAQs'),
                        for (final f in d.faqs)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(f.question,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600)),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(f.answer,
                                    style: const TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _showMessageHostDialog,
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: const Text('Message Host'),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFEFEDF6))),
            ),
            child: CustomButton(
              text: 'Choose Event Venue',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventChooseVenueScreen(
                      propertyId: d.propertyId,
                      propertyName: d.name,
                      date: widget.date ?? '',
                      slotType: selectedSlot?.slotType ?? 'full_day',
                      startTime: selectedSlot?.startTime ?? '07:00',
                      endTime: selectedSlot?.endTime ?? '13:00',
                      guests: widget.guests,
                      eventType: widget.eventType ?? 'Wedding',
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context, EventDetailModel d) {
    final photo = d.photos.isNotEmpty ? d.photos.first : '';
    return Stack(
      children: [
        Container(
          height: 240,
          width: double.infinity,
          color: const Color(0xFFEEEAF6),
          child: photo.isNotEmpty
              ? Image.network(
                  photo,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.apartment,
                      size: 48, color: AppColors.primary),
                )
              : const Icon(Icons.apartment, size: 48, color: AppColors.primary),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 12,
          right: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
              CircleAvatar(
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: Icon(
                    _wishlisted ? Icons.favorite : Icons.favorite_border,
                    color: _wishlisted ? Colors.red : AppColors.textPrimary,
                    size: 18,
                  ),
                  onPressed: _toggleWishlist,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _gallery(List<String> photos) {
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            photos[i],
            width: 80,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 80,
              color: const Color(0xFFEEEAF6),
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleBlock(EventDetailModel d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (d.categoryBadge.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF3EFFB),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(d.categoryBadge,
                style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 6),
        Text(d.name,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.star, size: 15, color: Color(0xFFF59E0B)),
            const SizedBox(width: 4),
            Text(
              '${d.rating.toStringAsFixed(1)} (${d.reviewCount} reviews)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(d.approximateAddress,
            style:
                const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        if (d.locationNote.isNotEmpty)
          Text(d.locationNote,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _timeSlotsCard(List<EventTimeSlot> slots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Select Time Slot'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < slots.length; i++)
              ChoiceChip(
                label: Text(slots[i].label.isNotEmpty
                    ? slots[i].label
                    : '${slots[i].slotName} ${slots[i].startTime}-${slots[i].endTime}'),
                selected: _selectedSlotIndex == i,
                onSelected: slots[i].isAvailable
                    ? (_) => setState(() => _selectedSlotIndex = i)
                    : null,
              ),
          ],
        ),
      ],
    );
  }

  Widget _pricingLines(EventPricingSummary p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEFEDF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('Pricing Summary'),
          _priceRow('Hall Rent', '₹${p.hallRent.toInt()}'),
          _priceRow('Taxes & Charges (${p.taxPercent.toInt()}%)',
              '₹${p.taxesAndCharges.toInt()}'),
          const Divider(),
          _priceRow('Grand Total', '₹${p.grandTotal.toInt()}', bold: true),
          _priceRow('Advance (${p.advancePercentage}%)',
              '₹${p.advanceAmount.toInt()}'),
          _priceRow('Balance at Venue', '₹${p.balanceAtVenueAmount.toInt()}'),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          Text(value,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
    );
  }
}
