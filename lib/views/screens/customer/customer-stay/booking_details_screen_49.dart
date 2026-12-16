import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/customer_booking_model.dart';
import '../../../../models/stay/stay_booking_result.dart';
import '../../../../models/stay/stay_booking_session.dart';
import '../../../../models/stay/stay_search_query.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_image_placeholder.dart';
// import 'booking_invoice_screen_50.dart';
import '../customer-common/help_support_screen_48.dart';
import 'stay_booking_confirmed_screen.dart';
import 'stay_host_chat_screen.dart';

class CustomerBookingDetailsScreen extends StatefulWidget {
  /// When provided, the screen shows this real booking (no invented values).
  /// Without it the legacy sample receipt is shown for flows that still use it.
  final CustomerBookingItem? booking;
  final String? bookingId;
  final StayBookingSession? session;

  const CustomerBookingDetailsScreen({Key? key, this.booking, this.bookingId, this.session}) : super(key: key);

  @override
  State<CustomerBookingDetailsScreen> createState() => _CustomerBookingDetailsScreenState();
}

class _CustomerBookingDetailsScreenState extends State<CustomerBookingDetailsScreen> {
  Map<String, dynamic>? _stayDetails;
  bool _isLoading = false;

  CustomerBookingItem? get booking => widget.booking;
  String? get bookingId => widget.bookingId;
  StayBookingSession? get session => widget.session;

  @override
  void initState() {
    super.initState();
    final effectiveId = (widget.bookingId ?? widget.booking?.bookingId ?? '').trim();
    if (effectiveId.isNotEmpty) {
      _loadStayDetails(effectiveId);
    }
  }

  Future<void> _loadStayDetails(String id) async {
    setState(() => _isLoading = true);
    try {
      final res = await CustomerStayService.getStayDetails(id);
      if (mounted && res['success'] == true) {
        setState(() {
          _stayDetails = res;
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _raw(List<String> keys) {
    final json = booking?.rawJson ?? const <String, dynamic>{};
    for (final k in keys) {
      final v = json[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  Widget _buildBookingSummary(BuildContext context) {
    final b = booking!;
    final checkIn = _raw(['checkIn', 'checkInDate']);
    final checkOut = _raw(['checkOut', 'checkOutDate']);
    final guests = _raw(['guests', 'capacity']);
    final rooms = _raw(['rooms', 'roomCount']);
    final location = _raw(['location', 'city', 'address']);
    final rows = <MapEntry<String, String>>[
      if (b.refId.isNotEmpty) MapEntry('Booking ID', b.refId),
      if (location.isNotEmpty) MapEntry('Location', location),
      if (checkIn.isNotEmpty) MapEntry('Check - in', checkIn),
      if (checkOut.isNotEmpty) MapEntry('Check - out', checkOut),
      if (rooms.isNotEmpty) MapEntry('Rooms', rooms),
      if (guests.isNotEmpty) MapEntry('Guests', guests),
      MapEntry('Amount', b.price),
    ];
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Booking Details',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(b.title,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: b.statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(b.status,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: b.statusColor)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(b.subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.border),
                  const SizedBox(height: 12),
                  for (final r in rows) ...[
                    _buildPriceRow(r.key, r.value),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            CustomButton(
              text: 'Support',
              isOutlined: true,
              backgroundColor: Colors.white,
              textColor: AppColors.primary,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const HelpSupportScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildFigmaBookingDetailsScaffold(
    BuildContext context, {
    required String bannerText,
    required String remainingFormatted,
    required String title,
    required String location,
    required String imageUrl,
    required String ratingText,
    required String checkIn,
    required String checkOut,
    required int rooms,
    required int adults,
    required int children,
    required String amountText,
    required VoidCallback onMessageHost,
  }) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Booking Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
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
                if (bannerText.trim().isNotEmpty)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFF3EDF7),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_rounded, size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            bannerText,
                            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (remainingFormatted.trim().isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE7F6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.access_time_rounded, size: 15, color: AppColors.primary),
                                  SizedBox(width: 6),
                                  Text(
                                    'Time Remaining',
                                    style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                remainingFormatted,
                                style: const TextStyle(
                                  fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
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
                                          errorBuilder: (_, __, ___) => const CustomImagePlaceholder(width: 96, height: 76),
                                        )
                                      : const CustomImagePlaceholder(width: 96, height: 76),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        location.isNotEmpty ? '$title, $location' : title,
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
                                          const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                                          const SizedBox(width: 4),
                                          Text(
                                            ratingText,
                                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildColonRow('Check in', checkIn),
                            _buildColonRow('Check Out', checkOut),
                            _buildColonRow('Rooms', '$rooms'),
                            _buildColonRow('Adults', '$adults'),
                            _buildColonRow('Children', '$children'),
                            if (amountText.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                amountText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            InkWell(
                              onTap: onMessageHost,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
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
                                      style: TextStyle(fontSize: 13, color: AppColors.primary),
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
                        text: 'Confirm Booking',
                        onPressed: () async {
                          final activeSession = session ??
                              StayBookingSession(
                                propertyId: '',
                                propertyTitle: title,
                                query: const StaySearchQuery(),
                              );
                          final res = await CustomerStayService.createStayBooking(activeSession);
                          if (!context.mounted) return;
                          if (!res.ok || res.data == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(res.message ?? 'Could not confirm booking.')),
                            );
                            return;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StayBookingConfirmedScreen(
                                session: activeSession,
                                result: res.data!,
                              ),
                            ),
                          );
                        },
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

  Widget _buildColonRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          const Text(':   ', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_stayDetails != null) {
      final prop = _stayDetails!['property'] is Map ? _stayDetails!['property'] as Map : const {};
      final stay = _stayDetails!['stayDetails'] is Map ? _stayDetails!['stayDetails'] as Map : const {};
      final pricing = _stayDetails!['pricing'] is Map ? _stayDetails!['pricing'] as Map : const {};
      final timer = _stayDetails!['timer'] is Map ? _stayDetails!['timer'] as Map : const {};
      final rating = prop['rating'] != null ? prop['rating'].toString() : '4.8';
      final reviewsCount = prop['reviewsCount'] != null ? prop['reviewsCount'].toString() : '0';

      return _buildFigmaBookingDetailsScaffold(
        context,
        bannerText: (_stayDetails!['statusBannerText'] ?? 'Your request is with host,').toString(),
        remainingFormatted: (timer['remainingFormatted'] ?? '45 Mins : 00 Secs').toString(),
        title: (prop['title'] ?? session?.propertyTitle ?? 'Property').toString(),
        location: (prop['location'] ?? '').toString(),
        imageUrl: (prop['image'] ?? '').toString(),
        ratingText: '$rating ($reviewsCount Reviews)',
        checkIn: (stay['checkInFormatted'] ?? '-').toString(),
        checkOut: (stay['checkOutFormatted'] ?? '-').toString(),
        rooms: (stay['rooms'] is num) ? (stay['rooms'] as num).toInt() : 1,
        adults: (stay['adults'] is num) ? (stay['adults'] as num).toInt() : 1,
        children: (stay['children'] is num) ? (stay['children'] as num).toInt() : 0,
        amountText: (pricing['amountText'] ?? '').toString(),
        onMessageHost: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StayHostChatScreen(
                bookingId: (_stayDetails!['bookingId'] ?? bookingId ?? booking?.bookingId)?.toString(),
                propertyId: (prop['propertyId'] ?? session?.propertyId)?.toString(),
                propertyTitle: (prop['title'] ?? session?.propertyTitle)?.toString(),
                session: session,
              ),
            ),
          );
        },
      );
    }

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (booking != null) return _buildBookingSummary(context);

    if (session != null) {
      final s = session!;
      final q = s.query;
      final checkInStr = q.checkIn != null ? '${q.checkIn!.day}/${q.checkIn!.month}/${q.checkIn!.year}' : '-';
      final checkOutStr = q.checkOut != null ? '${q.checkOut!.day}/${q.checkOut!.month}/${q.checkOut!.year}' : '-';
      final amountText = s.quote?.totalAmount != null ? 'Amount : ₹ ${s.quote!.totalAmount!.round()}' : '';

      return _buildFigmaBookingDetailsScaffold(
        context,
        bannerText: '',
        remainingFormatted: '',
        title: s.propertyTitle,
        location: s.propertyCity ?? '',
        imageUrl: s.propertyImage ?? '',
        ratingText: s.rating != null
            ? '${s.rating!.toStringAsFixed(1)} (${s.reviewsCount ?? 0} Reviews)'
            : '',
        checkIn: checkInStr,
        checkOut: checkOutStr,
        rooms: q.rooms,
        adults: q.adults,
        children: q.children,
        amountText: amountText,
        onMessageHost: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StayHostChatScreen(
                bookingId: bookingId ?? booking?.bookingId,
                propertyId: s.propertyId,
                propertyTitle: s.propertyTitle,
                session: s,
              ),
            ),
          );
        },
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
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
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Bottom Background Graphic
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
            Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Card matching 49.png
                      Row(
                        children: [
                          const CustomImagePlaceholder(
                            width: 80,
                            height: 80,
                            icon: Icons.villa_rounded,
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Sun set beach villa',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 4),
                                const Text('Baga Beach', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                                const SizedBox(height: 6),
                                Row(
                                  children: const [
                                    Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 18),
                                    SizedBox(width: 4),
                                    Text('4.7', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      const Divider(color: AppColors.border),
                      const SizedBox(height: 16),

                      // Check-in / Check-out Timeline Row matching 49.png
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Check - in', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                              SizedBox(height: 4),
                              Text('20 May . 2024', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            ],
                          ),
                          const Text('• • • • • • • • •', style: TextStyle(color: AppColors.border, fontSize: 16)),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: const [
                              Text('Check - Out', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                              SizedBox(height: 4),
                              Text('22 May . 2024', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),
                      const Divider(color: AppColors.border),
                      const SizedBox(height: 16),

                      // Price Breakdown Rows matching 49.png
                      _buildPriceRow('Deluxe Room\n₹5,000 x 3 nights', '₹15,100'),
                      const SizedBox(height: 14),
                      _buildPriceRow('Cleaning Fee', '₹600'),
                      const SizedBox(height: 14),
                      _buildPriceRow('Services Fee', '₹600'),

                      const SizedBox(height: 20),
                      const Divider(color: AppColors.border),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                          Text('₹16700', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Action Buttons matching 49.png
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  CustomButton(
                    text: 'Confirm Booking',
                    onPressed: () {
                      final activeSession = session ??
                          const StayBookingSession(
                            propertyId: '',
                            propertyTitle: 'Stay Booking',
                            query: StaySearchQuery(),
                          );
                      final activeResult = StayBookingResult.fromJson({
                        'booking': {
                          'bookingId': bookingId ?? booking?.bookingId ?? '',
                          'propertyTitle': activeSession.propertyTitle,
                          'totalAmount': activeSession.quote?.totalAmount ?? 0,
                          'status': 'confirmed',
                        },
                      });
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StayBookingConfirmedScreen(
                            session: activeSession,
                            result: activeResult,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  CustomButton(
                    text: 'Message to Host',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StayHostChatScreen(
                            bookingId: bookingId ?? booking?.bookingId,
                            propertyId: session?.propertyId,
                            propertyTitle: session?.propertyTitle,
                            session: session,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, String price) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.3)),
        Text(price, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    );
  }
}