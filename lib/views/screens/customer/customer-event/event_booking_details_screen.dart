// Figma: 1:2764 (Event booking details)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_image_placeholder.dart';
import 'event_booking_summary_screen.dart';
import 'event_host_chat_screen.dart';

/// Booking Details (Screen 6) — displays event summary card,
/// "Any change requested? Message to Host" (opens Message Box),
/// and "Confirm Booking" (creates booking if needed -> Booking Summary).
class EventBookingDetailsScreen extends StatefulWidget {
  final String? bookingId;
  final Map<String, dynamic>? bookingDraft;

  const EventBookingDetailsScreen({
    super.key,
    this.bookingId,
    this.bookingDraft,
  });

  @override
  State<EventBookingDetailsScreen> createState() =>
      _EventBookingDetailsScreenState();
}

class _EventBookingDetailsScreenState extends State<EventBookingDetailsScreen> {
  EventBookingDetailsModel? _details;
  bool _loading = false;
  bool _confirming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final id = widget.bookingId?.trim() ?? '';
    if (id.isNotEmpty) {
      _loadBooking(id);
    }
  }

  Future<void> _loadBooking(String id) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await EventApiService.getBookingDetails(id);
      if (!mounted) return;
      setState(() {
        _details = d;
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

  Future<void> _confirmBooking() async {
    if (_confirming) return;
    final existingId = widget.bookingId?.trim() ?? '';
    if (existingId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventBookingSummaryScreen(bookingId: existingId),
        ),
      );
      return;
    }
    final payload = widget.bookingDraft?['payload'];
    if (payload is! Map<String, dynamic>) return;

    setState(() => _confirming = true);
    try {
      final res = await EventApiService.createEventBooking(payload);
      if (!mounted) return;
      final bookingId = (res['bookingId'] ?? '').toString().trim();
      if (bookingId.isEmpty) {
        throw Exception(
          res['message']?.toString() ?? 'Invalid booking response from server',
        );
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventBookingSummaryScreen(bookingId: bookingId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  void _openMessageHost({
    required String propertyId,
    required String propertyTitle,
    required Map<String, dynamic> initialDetails,
  }) {
    final payload = widget.bookingDraft?['payload'] is Map<String, dynamic>
        ? widget.bookingDraft!['payload'] as Map<String, dynamic>
        : null;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventHostChatScreen(
          bookingId: widget.bookingId,
          propertyId: propertyId,
          propertyTitle: propertyTitle,
          initialDetails: initialDetails,
          bookingPayload: payload,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.textPrimary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Booking Details',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                CustomButton(
                  text: 'Retry',
                  onPressed: () => _loadBooking(widget.bookingId!),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final d = _details;
    final draft = widget.bookingDraft ?? const <String, dynamic>{};

    final propertyId = d != null
        ? (d.property['propertyId'] ?? '').toString()
        : (draft['propertyId'] ?? '').toString();
    final title = d != null
        ? (d.property['name'] ?? d.property['title'] ?? 'Event Venue').toString()
        : (draft['propertyName'] ?? 'Event Venue').toString();
    final location = d != null
        ? (d.property['city'] ?? d.property['address'] ?? '').toString()
        : (draft['propertyAddress'] ?? '').toString();
    final imageUrl = d != null
        ? (d.property['image'] ?? d.property['coverImage'] ?? '').toString()
        : (draft['propertyImage'] ?? '').toString();
    final rating = d != null
        ? (d.property['rating'] ?? 0).toString()
        : ((draft['rating'] ?? 0) as num).toStringAsFixed(1);
    final reviewCount = d != null
        ? (d.property['reviewCount'] ?? d.property['reviewsCount'] ?? 0).toString()
        : (draft['reviewCount'] ?? 0).toString();

    final eventType = d != null
        ? (d.eventSummary['eventType'] ?? '').toString()
        : (draft['eventType'] ?? '').toString();
    final date = d != null
        ? (d.eventSummary['date'] ?? '').toString()
        : (draft['eventDate'] ?? '').toString();
    final timeWindow = d != null
        ? (d.eventSummary['timeWindow'] ?? '').toString()
        : (draft['timeWindow'] ?? '').toString();
    final guests = d != null
        ? (d.eventSummary['guests'] ?? '').toString()
        : (draft['guests'] ?? '').toString();
    final hallName = d != null
        ? (d.eventSummary['hallName'] ?? d.eventSummary['hall'] ?? '').toString()
        : (draft['hallName'] ?? '').toString();

    final acRooms = (draft['acRoomsCount'] as num?)?.toInt() ?? 0;
    final deluxeRooms = (draft['deluxeRoomsCount'] as num?)?.toInt() ?? 0;
    final decoText = draft['decorationIncluded'] == true ? 'Included' : 'Not Included';
    final djText = draft['djSoundIncluded'] == true ? 'Included' : 'Not Included';
    final roomsText = (acRooms > 0 || deluxeRooms > 0)
        ? '$acRooms AC, $deluxeRooms Deluxe Room'
        : 'None';

    final rent = d != null ? d.amount : ((draft['baseHallRent'] as num?)?.toDouble() ?? 0);
    final taxes = d != null
        ? d.taxesAndCharges
        : ((draft['taxesAndCharges'] as num?)?.toDouble() ?? 0);
    final amountText = taxes > 0
        ? 'Amount : ₹${rent.toInt()} + ₹${taxes.toInt()} Taxes & Charges'
        : 'Amount : ₹${rent.toInt()}';

    final initialDetails = <String, dynamic>{
      if (eventType.isNotEmpty) 'eventType': eventType,
      if (date.isNotEmpty) 'date': date,
      if (timeWindow.isNotEmpty) 'time': timeWindow,
      if (guests.isNotEmpty) 'guests': guests,
      if (hallName.isNotEmpty) 'hall': hallName,
      if (acRooms > 0) 'acRooms': acRooms,
      if (deluxeRooms > 0) 'deluxeRooms': deluxeRooms,
      'price': rent,
      'taxes': taxes,
    };

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Booking Details',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/image 31.png',
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          SingleChildScrollView(
            child: Column(
              children: [
                if (d != null && d.statusBannerMessage.isNotEmpty)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFF3EDF7),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_rounded,
                            size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            d.statusBannerMessage,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEEEEEE)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: imageUrl.isNotEmpty
                                      ? Image.network(
                                          imageUrl,
                                          width: 96,
                                          height: 76,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const CustomImagePlaceholder(
                                                  width: 96, height: 76),
                                        )
                                      : const CustomImagePlaceholder(
                                          width: 96, height: 76),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        location.isNotEmpty
                                            ? '$title, $location'
                                            : title,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(Icons.star_rounded,
                                              color: Colors.amber, size: 18),
                                          const SizedBox(width: 4),
                                          Text(
                                            '$rating ($reviewCount Reviews)',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (eventType.isNotEmpty) _colonRow('Event', eventType),
                            if (date.isNotEmpty) _colonRow('Date', date),
                            if (timeWindow.isNotEmpty) _colonRow('Time', timeWindow),
                            if (guests.isNotEmpty) _colonRow('Guest', '$guests Guests'),
                            if (hallName.isNotEmpty) _colonRow('Hall Type', hallName),
                            _colonRow('Decoration', decoText),
                            _colonRow('DJ / Sounds', djText),
                            _colonRow('Rooms', roomsText),
                            const SizedBox(height: 12),
                            Text(
                              amountText,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            InkWell(
                              onTap: () => _openMessageHost(
                                propertyId: propertyId,
                                propertyTitle: title,
                                initialDetails: initialDetails,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3EDF7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Any change requested ',
                                      style: TextStyle(
                                          fontSize: 13, color: AppColors.primary),
                                    ),
                                    Text(
                                      'Message to Host',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      CustomButton(
                        text: _confirming ? 'Confirming...' : 'Confirm Booking',
                        onPressed: _confirming ? () {} : _confirmBooking,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _colonRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary)),
          ),
          const Text(':   ',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
