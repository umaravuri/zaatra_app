// Figma: 1:4112 (Event detail)
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/app_env.dart';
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
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  EventDetailModel? _detail;
  EventQuoteModel? _liveQuote;
  bool _loading = true;
  bool _quoting = false;
  String? _error;
  bool _wishlisted = false;
  int _selectedImageIndex = 0;
  int _selectedSlotIndex = 0;
  bool _useCustomTime = false;
  TimeOfDay _customStart = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _customEnd = const TimeOfDay(hour: 16, minute: 0);
  late DateTime _selectedDate;
  bool _aboutExpanded = false;
  bool _amenitiesExpanded = false;

  @override
  void initState() {
    super.initState();
    final parsed = widget.date != null ? DateTime.tryParse(widget.date!) : null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _selectedDate = (parsed != null && !parsed.isBefore(today)) ? parsed : today;
    _loadDetails();
  }

  String get _selectedDateIso =>
      '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

  String get _formattedEventDate =>
      '${_weekdays[_selectedDate.weekday - 1]}, ${_selectedDate.day} ${_months[_selectedDate.month - 1]} ${_selectedDate.year}';

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _loadDetails() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await EventApiService.getEventDetails(
        widget.propertyId,
        date: _selectedDateIso,
        guests: widget.guests,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _wishlisted = detail.isWishlisted;
        _liveQuote = null;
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

  Future<void> _recalculateQuote() async {
    final d = _detail;
    if (d == null) return;
    final slot = d.timeSlots.isNotEmpty
        ? d.timeSlots[_selectedSlotIndex.clamp(0, d.timeSlots.length - 1)]
        : null;
    setState(() => _quoting = true);
    try {
      final quote = await EventApiService.calculateQuote(widget.propertyId, {
        'date': _selectedDateIso,
        'guests': widget.guests,
        'slotType': _useCustomTime
            ? 'custom'
            : (slot == null
                ? 'full_day'
                : EventTimeSlot.normalizeSlotType(
                    slot.slotType,
                    slotName: slot.slotName,
                    startTime: slot.startTime,
                    slotIndex: slot.slotIndex,
                  )),
        'startTime': _useCustomTime
            ? _fmtTime(_customStart)
            : (slot?.startTime.isNotEmpty == true ? slot!.startTime : '07:00'),
        'endTime': _useCustomTime
            ? _fmtTime(_customEnd)
            : (slot?.endTime.isNotEmpty == true ? slot!.endTime : '13:00'),
      });
      if (!mounted) return;
      setState(() {
        _liveQuote = quote;
        _quoting = false;
      });
    } catch (_) {
      if (mounted) setState(() => _quoting = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _recalculateQuote();
    }
  }

  Future<void> _pickCustomTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _customStart : _customEnd,
    );
    if (picked != null && mounted) {
      setState(() {
        _useCustomTime = true;
        if (isStart) {
          _customStart = picked;
        } else {
          _customEnd = picked;
        }
      });
      _recalculateQuote();
    }
  }

  Future<void> _openGoogleMaps(double lat, double lng) async {
    if (lat == 0 && lng == 0) return;
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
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
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () async {
              final msg = ctrl.text.trim();
              if (msg.isEmpty) return;
              try {
                final res = await EventApiService.messageHost(widget.propertyId, {
                  'message': msg,
                  'date': _selectedDateIso,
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
      final p = _detail?.pricingSummary;
      final grand = _liveQuote?.grandTotal ?? p?.grandTotal ?? 0;
      final taxes = _liveQuote?.taxesAndCharges ?? p?.taxesAndCharges ?? 0;
      final rent = _liveQuote?.hallRent ?? p?.hallRent ?? 0;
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
              'date': _selectedDateIso,
              'guests': widget.guests,
              if (grand > 0) ...{
                'price': grand,
                if (taxes > 0) 'taxes': taxes,
              } else if (rent > 0) ...{
                'price': rent,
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
                Text(_error ?? 'Failed to load details', textAlign: TextAlign.center),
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
    final hallRent = _liveQuote?.hallRent ?? d.pricingSummary.hallRent;
    final taxes = _liveQuote?.taxesAndCharges ?? d.pricingSummary.taxesAndCharges;
    final grandTotal = _liveQuote?.grandTotal ?? d.pricingSummary.grandTotal;
    final advPct = _liveQuote?.advancePercentage ?? d.pricingSummary.advancePercentage;
    final advAmt = _liveQuote?.advanceAmount ?? d.pricingSummary.advanceAmount;
    final balAmt = _liveQuote?.balanceAtVenueAmount ?? d.pricingSummary.balanceAtVenueAmount;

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
                      const SizedBox(height: 16),
                      _titleBlock(d),
                      const SizedBox(height: 16),
                      _dateAndTimeCard(d),
                      const SizedBox(height: 16),
                      _pricingLines(
                        hallRent: hallRent,
                        taxPercent: d.pricingSummary.taxPercent,
                        taxes: taxes,
                        grandTotal: grandTotal,
                        advancePercent: advPct,
                        advanceAmount: advAmt,
                        balanceAtVenue: balAmt,
                      ),
                      if (d.aboutProperty.trim().isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _section('About Property'),
                        Text(
                          d.aboutProperty,
                          maxLines: _aboutExpanded ? null : 3,
                          overflow: _aboutExpanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => setState(() => _aboutExpanded = !_aboutExpanded),
                          child: Text(
                            _aboutExpanded ? 'Show less' : 'Show more',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (d.amenities.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildAmenitiesGrid(d.amenities),
                      ],
                      if (d.reviewsSummary.totalReviews > 0) ...[
                        const SizedBox(height: 20),
                        _buildReviewsSection(d.reviewsSummary),
                      ],
                      if (d.faqs.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _section("FAQ's"),
                        for (var i = 0; i < d.faqs.length; i++)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                              '${i + 1}. ${d.faqs[i].question}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    d.faqs[i].answer,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                      const SizedBox(height: 20),
                      _buildMessageHostCard(),
                      const SizedBox(height: 20),
                      _buildLocationPreview(d),
                      if (d.policies.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildPoliciesSection(d.policies),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFEFEDF6))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '₹${hallRent.toInt()} + ₹${taxes.toInt()} Taxes & Charges',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        '${widget.guests} Guests • $_selectedDateIso',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 175,
                  child: CustomButton(
                    text: 'Choose Event Venue',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EventChooseVenueScreen(
                            propertyId: d.propertyId.isNotEmpty ? d.propertyId : widget.propertyId,
                            propertyName: d.name.isNotEmpty ? d.name : 'Event Venue',
                            propertyImage: d.photos.isNotEmpty ? d.photos.first : '',
                            propertyAddress: d.approximateAddress,
                            rating: d.rating,
                            reviewCount: d.reviewCount,
                            date: _selectedDateIso,
                            slotType: _useCustomTime
                                ? 'custom'
                                : (selectedSlot == null
                                    ? 'full_day'
                                    : EventTimeSlot.normalizeSlotType(
                                        selectedSlot.slotType,
                                        slotName: selectedSlot.slotName,
                                        startTime: selectedSlot.startTime,
                                        slotIndex: selectedSlot.slotIndex,
                                      )),
                            startTime: _useCustomTime
                                ? _fmtTime(_customStart)
                                : (selectedSlot?.startTime.isNotEmpty == true
                                    ? selectedSlot!.startTime
                                    : '07:00'),
                            endTime: _useCustomTime
                                ? _fmtTime(_customEnd)
                                : (selectedSlot?.endTime.isNotEmpty == true
                                    ? selectedSlot!.endTime
                                    : '13:00'),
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
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context, EventDetailModel d) {
    final safeIdx = d.photos.isEmpty ? 0 : _selectedImageIndex.clamp(0, d.photos.length - 1);
    final photo = d.photos.isNotEmpty ? d.photos[safeIdx] : '';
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
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.apartment, size: 48, color: AppColors.primary),
                  ),
                )
              : const Center(
                  child: Icon(Icons.apartment, size: 48, color: AppColors.primary),
                ),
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
    final shownCount = photos.length > 4 ? 4 : photos.length;
    final extra = photos.length - shownCount;
    return SizedBox(
      height: 68,
      child: Row(
        children: List.generate(shownCount, (i) {
          final isSelected = _selectedImageIndex == i;
          final isLast = i == shownCount - 1 && extra > 0;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedImageIndex = i),
              child: Container(
                margin: EdgeInsets.only(right: i == shownCount - 1 ? 0 : 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        photos[i],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFEEEAF6),
                          child: const Icon(Icons.image_not_supported_outlined,
                              size: 20, color: AppColors.primary),
                        ),
                      ),
                      if (isLast)
                        Container(
                          color: Colors.black.withValues(alpha: 0.48),
                          child: Center(
                            child: Text(
                              '+$extra More',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _titleBlock(EventDetailModel d) {
    final displayTitle = d.name.isNotEmpty ? d.name : 'Event Venue';
    final hasCoords = d.approximateCoordinates.lat != 0 || d.approximateCoordinates.lng != 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                displayTitle,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            if (d.categoryBadge.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCE7F3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  d.categoryBadge,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9D174D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.star, size: 15, color: Color(0xFFF59E0B)),
            const SizedBox(width: 4),
            Text(
              d.reviewCount > 0
                  ? '${d.rating.toStringAsFixed(1)} (${d.reviewCount} reviews)'
                  : 'New (${d.reviewCount} reviews)',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        if (d.approximateAddress.isNotEmpty) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: hasCoords
                ? () => _openGoogleMaps(
                      d.approximateCoordinates.lat,
                      d.approximateCoordinates.lng,
                    )
                : null,
            child: Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 15,
                  color: hasCoords ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    d.approximateAddress,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: hasCoords ? AppColors.primary : AppColors.textSecondary,
                      decoration: hasCoords ? TextDecoration.underline : null,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _dateAndTimeCard(EventDetailModel d) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F5FD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8DEF8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Event Date',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE4DFEC)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _formattedEventDate,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 17, color: AppColors.primary),
                ],
              ),
            ),
          ),
          if (d.timeSlots.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Select Time Slot',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < d.timeSlots.length; i++)
              InkWell(
                onTap: d.timeSlots[i].isAvailable
                    ? () {
                        setState(() {
                          _useCustomTime = false;
                          _selectedSlotIndex = i;
                        });
                        _recalculateQuote();
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(
                        (!_useCustomTime && _selectedSlotIndex == i)
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 20,
                        color: (!d.timeSlots[i].isAvailable)
                            ? Colors.grey.shade400
                            : (!_useCustomTime && _selectedSlotIndex == i)
                                ? AppColors.primary
                                : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          d.timeSlots[i].label.isNotEmpty
                              ? d.timeSlots[i].label
                              : '${d.timeSlots[i].slotName} ${d.timeSlots[i].startTime} - ${d.timeSlots[i].endTime}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: (!_useCustomTime && _selectedSlotIndex == i)
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: d.timeSlots[i].isAvailable
                                ? AppColors.textPrimary
                                : Colors.grey.shade400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              InkWell(
                onTap: () {
                  setState(() => _useCustomTime = true);
                  _recalculateQuote();
                },
                child: Row(
                  children: [
                    Icon(
                      _useCustomTime
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 20,
                      color: _useCustomTime ? AppColors.primary : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Custom Time',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => _pickCustomTime(true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _useCustomTime ? AppColors.primary : const Color(0xFFE4DFEC),
                      ),
                    ),
                    child: Text(
                      _fmtTime(_customStart),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => _pickCustomTime(false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _useCustomTime ? AppColors.primary : const Color(0xFFE4DFEC),
                      ),
                    ),
                    child: Text(
                      _fmtTime(_customEnd),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pricingLines({
    required double hallRent,
    required double taxPercent,
    required double taxes,
    required double grandTotal,
    required int advancePercent,
    required double advanceAmount,
    required double balanceAtVenue,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEFEDF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _section('Pricing Summary'),
              if (_quoting)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          _priceRow('Hall Rent', '₹${hallRent.toInt()}'),
          _priceRow('Taxes & Charges (${taxPercent.toInt()}%)', '₹${taxes.toInt()}'),
          const Divider(),
          _priceRow('Grand Total', '₹${grandTotal.toInt()}', bold: true),
          _priceRow('Advance ($advancePercent%)', '₹${advanceAmount.toInt()}'),
          _priceRow('Balance at Venue', '₹${balanceAtVenue.toInt()}'),
        ],
      ),
    );
  }

  Widget _buildAmenitiesGrid(List<String> amenities) {
    final visible = _amenitiesExpanded ? amenities : amenities.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Amenities'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visible.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.45,
          ),
          itemBuilder: (_, i) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFEFEDF6)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_amenityIcon(visible[i]), size: 20, color: AppColors.textPrimary),
                const SizedBox(height: 4),
                Text(
                  visible[i],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
        if (amenities.length > 6) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => setState(() => _amenitiesExpanded = !_amenitiesExpanded),
              style: OutlinedButton.styleFrom(
                backgroundColor: const Color(0xFFF3EFFB),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                _amenitiesExpanded ? 'Show less' : 'Show more',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ],
    );
  }

  IconData _amenityIcon(String label) {
    final l = label.toLowerCase();
    if (l.contains('wifi')) return Icons.wifi_rounded;
    if (l.contains('ac') || l.contains('air')) return Icons.ac_unit_rounded;
    if (l.contains('park')) return Icons.local_parking_rounded;
    if (l.contains('kitchen') || l.contains('cater') || l.contains('dining')) {
      return Icons.restaurant_rounded;
    }
    if (l.contains('power') || l.contains('generator')) return Icons.bolt_rounded;
    if (l.contains('toilet') || l.contains('washroom')) return Icons.wc_rounded;
    if (l.contains('lift') || l.contains('elev')) return Icons.elevator_rounded;
    if (l.contains('light')) return Icons.lightbulb_outline_rounded;
    if (l.contains('bridal') || l.contains('groom') || l.contains('room')) {
      return Icons.meeting_room_outlined;
    }
    return Icons.check_circle_outline_rounded;
  }

  Widget _buildReviewsSection(EventReviewsSummary r) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEFEDF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('Guests review'),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star, size: 14, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 4),
                    Text(
                      r.overallRating.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Based on ${r.totalReviews} Reviews',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          if (r.categories.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final e in r.categories.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(e.key, style: const TextStyle(fontSize: 12)),
                    ),
                    Expanded(
                      flex: 3,
                      child: LinearProgressIndicator(
                        value: (e.value / 5).clamp(0.0, 1.0),
                        backgroundColor: const Color(0xFFEEEAF6),
                        color: AppColors.primary,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      e.value.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
          if (r.items.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'What Our Guests say',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final item in r.items.take(3))
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFEFEDF6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(item.customerName,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        Text('★ ${item.rating.toStringAsFixed(1)}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFFF59E0B))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(item.comment, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessageHostCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F5FD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8DEF8)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Have A Question?',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  'Ask the host about property details or request special packages.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: _showMessageHostDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Message Host', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationPreview(EventDetailModel d) {
    final lat = d.approximateCoordinates.lat;
    final lng = d.approximateCoordinates.lng;
    final hasCoords = lat != 0 || lng != 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Location'),
        if (d.approximateAddress.isNotEmpty) ...[
          Text(d.approximateAddress,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
        ],
        InkWell(
          onTap: hasCoords ? () => _openGoogleMaps(lat, lng) : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF3EDF7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE4DFEC)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (hasCoords)
                    Positioned.fill(
                      child: Image.network(
                        'https://maps.googleapis.com/maps/api/staticmap'
                        '?center=$lat,$lng'
                        '&zoom=15&size=600x300'
                        '&markers=color:red|$lat,$lng'
                        '&key=${AppEnv.googleMapsApiKey}',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.map_rounded, size: 42, color: AppColors.primary),
                        ),
                      ),
                    )
                  else
                    const Icon(Icons.map_rounded, size: 42, color: AppColors.primary),
                  Positioned(
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        hasCoords ? 'Tap to navigate' : (d.locationNote.isNotEmpty ? d.locationNote : 'Location preview'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPoliciesSection(Map<String, dynamic> policies) {
    final entries = <MapEntry<String, String>>[];
    const labels = {
      'cancellationPolicy': 'Cancellation Policy',
      'propertyRules': 'Property Rules',
      'safetySecurity': 'Safety & Security',
      'decorationPolicy': 'Decoration Policy',
      'cateringPolicy': 'Catering Policy',
      'djMusicPolicy': 'DJ / Music Policy',
      'alcoholPolicy': 'Alcohol Policy',
    };
    for (final e in policies.entries) {
      if (e.key == 'decorCateringDjLiquorRules') continue;
      final rawVal = e.value is Map
          ? ((e.value as Map)['conditions'] ?? (e.value as Map)['policyType'] ?? '').toString().trim()
          : (e.value ?? '').toString().trim();
      if (rawVal.isNotEmpty) {
        final formatted = rawVal.contains('_')
            ? '${rawVal[0].toUpperCase()}${rawVal.substring(1).replaceAll('_', ' ')}'
            : rawVal;
        entries.add(MapEntry(labels[e.key] ?? e.key, formatted));
      }
    }
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Policies'),
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
                      children: [
                        TextSpan(
                          text: '${entry.key}: ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: entry.value,
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _priceRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
    );
  }
}
