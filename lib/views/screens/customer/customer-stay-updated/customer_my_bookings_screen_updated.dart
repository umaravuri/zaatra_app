import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/customer_booking_model.dart';
import '../../../../models/ride_booking_model.dart';
import '../../../../services/api_service.dart';
import '../../../../services/booking_service.dart';
import '../customer_collect_advance_screen.dart';
import '../customer-ride/ride_awaiting_confirmation_screen.dart';
import '../../shared/ride_messages_screen.dart';
import '../customer-ride/ride_confirmed_detail_screen_112.dart';
import '../customer-stay/stay_event_booking_details_screen.dart';

class CustomerMyBookingsScreenUpdated extends StatefulWidget {
  final int initialTabIndex;

  const CustomerMyBookingsScreenUpdated({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<CustomerMyBookingsScreenUpdated> createState() =>
      _CustomerMyBookingsScreenUpdatedState();
}

class _CustomerMyBookingsScreenUpdatedState
    extends State<CustomerMyBookingsScreenUpdated> {
  late int _selectedTab;
  final List<String> _tabs = const [
    'Upcoming',
    'Completed',
    'Active',
    'Pending',
    'Cancelled',
  ];

  final Map<String, List<MyBookingCardItem>> _tabBookings = {};
  final Map<String, bool> _tabLoading = {};
  final Map<String, String?> _tabErrors = {};
  Map<String, int> _tabCounts = {};
  Map<String, Map<String, dynamic>> _pendingRequestsByBookingId = {};

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex.clamp(0, _tabs.length - 1);
    _fetchTab(_selectedTab);
  }

  String _tabKeyForIndex(int index) => _tabs[index].toLowerCase();

  Future<void> _fetchTab(int index, {bool force = false}) async {
    final key = _tabKeyForIndex(index);
    if (_tabLoading[key] == true) return;
    if (!force && _tabBookings.containsKey(key)) return;

    setState(() {
      _tabLoading[key] = true;
      _tabErrors[key] = null;
    });

    try {
      final results = await Future.wait([
        BookingService.fetchMyBookingsByTab(tab: key),
        ApiService.get('/bookings/payment-requests/pending')
            .catchError((_) => const <String, dynamic>{}),
      ]);
      if (!mounted) return;
      final res = results[0] as MyBookingsResponse;
      final pendingRes = results[1] as Map<String, dynamic>;
      final pendingMap = <String, Map<String, dynamic>>{};
      if (pendingRes['success'] == true && pendingRes['requests'] is List) {
        for (final r in pendingRes['requests'] as List) {
          if (r is Map) {
            final map = Map<String, dynamic>.from(r);
            final bId = (map['bookingId'] ?? '').toString();
            if (bId.isNotEmpty) pendingMap[bId] = map;
          }
        }
      }
      setState(() {
        _tabLoading[key] = false;
        _pendingRequestsByBookingId = pendingMap;
        if (res.success) {
          _tabBookings[key] = res.bookings;
          if (res.counts.isNotEmpty) {
            _tabCounts = res.counts;
          }
        } else {
          _tabBookings[key] = res.bookings;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _tabLoading[key] = false;
        _tabErrors[key] = 'Could not load bookings. Pull down to retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentKey = _tabKeyForIndex(_selectedTab);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FD),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // 1. Purple Header Bar with Back Button
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 50, 16, 18),
              decoration: const BoxDecoration(
                color: Color(0xFF5B3AA8),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'My Booking',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 2. Horizontal Scrollable Pill Tabs
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _tabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final isSelected = _selectedTab == index;
                  final key = _tabKeyForIndex(index);
                  final count = _tabCounts[key];
                  final label = count != null ? '${_tabs[index]} ($count)' : _tabs[index];

                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedTab = index);
                      _fetchTab(index);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF5B3AA8) : const Color(0xFFEDE7F6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : const Color(0xFF1E1B1E),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // 3. Dynamic Tab Body View
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFF5B3AA8),
                onRefresh: () => _fetchTab(_selectedTab, force: true),
                child: _buildDynamicTabBody(currentKey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicTabBody(String tabKey) {
    final isLoading = _tabLoading[tabKey] == true;
    final items = _tabBookings[tabKey] ?? const <MyBookingCardItem>[];
    final error = _tabErrors[tabKey];

    if (isLoading && items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF5B3AA8)),
      );
    }

    if (error != null && items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.cloud_off_rounded, size: 48, color: Color(0xFF9E9E9E)),
          const SizedBox(height: 12),
          Text(
            error,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton(
              onPressed: () => _fetchTab(_selectedTab, force: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B3AA8),
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.calendar_today_outlined, size: 48, color: Color(0xFFBDBDBD)),
          const SizedBox(height: 12),
          Text(
            'No $tabKey bookings yet',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4A4A5A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pull down to refresh your bookings.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Color(0xFF757575)),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final item = items[index];
        return item.isRide
            ? _buildApiRideCard(item, tabKey)
            : _buildApiStayCard(item, tabKey);
      },
    );
  }

  Widget _buildApiStayCard(MyBookingCardItem item, String tabKey) {
    final isCancelled = tabKey == 'cancelled' || item.status == 'cancelled';
    final statusBadgeText = item.conformedResortText.isNotEmpty
        ? item.conformedResortText
        : item.status;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEDE7F6), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B3AA8).withValues(alpha: 0.04),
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
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/images/sample_property_1.png',
                  width: 105,
                  height: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 105,
                    height: 100,
                    color: const Color(0xFFEDE7F6),
                    child: const Icon(Icons.apartment_rounded, color: Color(0xFF5B3AA8), size: 36),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.title.isNotEmpty ? item.title : 'Stay Booking',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E1B1E),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.share_outlined, size: 20, color: Color(0xFF1E1B1E)),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Sharing booking details...')),
                            );
                          },
                        ),
                      ],
                    ),
                    if (item.location.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(item.location, style: const TextStyle(fontSize: 12, color: Color(0xFF757575))),
                    ],
                    if (item.stayDatesText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(item.stayDatesText, style: const TextStyle(fontSize: 12, color: Color(0xFF757575))),
                    ],
                    if (item.roomsSpecsText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(item.roomsSpecsText, style: const TextStyle(fontSize: 11.5, color: Color(0xFF757575))),
                    ],
                    if (statusBadgeText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        statusBadgeText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isCancelled ? const Color(0xFFD32F2F) : const Color(0xFFE65100),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (item.paidText.isNotEmpty || item.bookingIdText.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                if (item.paidText.isNotEmpty)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F8F0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.paidText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                  ),
                if (item.paidText.isNotEmpty && item.bookingIdText.isNotEmpty)
                  const SizedBox(width: 10),
                if (item.bookingIdText.isNotEmpty)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F8F0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.bookingIdText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          Builder(builder: (context) {
            final pendingReq = _pendingRequestsByBookingId[item.bookingId] ??
                _pendingRequestsByBookingId[item.id] ??
                (item.rawJson['pendingPaymentRequest'] is Map
                    ? Map<String, dynamic>.from(
                        item.rawJson['pendingPaymentRequest'] as Map)
                    : null);
            final pendingReqId = (pendingReq?['requestId'] ??
                    pendingReq?['_id'] ??
                    pendingReq?['id'] ??
                    '')
                .toString();
            final rawAmt = pendingReq?['amount'];
            final pendingAmt = (rawAmt is num)
                ? rawAmt.toDouble()
                : (double.tryParse('${rawAmt ?? ''}') ?? 0.0);

            if (pendingReqId.isNotEmpty && pendingAmt > 0) {
              return Column(
                children: [
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final paid = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CustomerCollectAdvanceScreen(
                            bookingId: item.bookingId,
                            requestId: pendingReqId,
                            amount: pendingAmt,
                            propertyName: item.title,
                          ),
                        ),
                      );
                      if (paid == true && mounted) {
                        _fetchTab(_selectedTab, force: true);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3EDF7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF5E42C2)),
                      ),
                      child: Text(
                        'Pay Balance Amount : ₹${pendingAmt.round()}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF5E42C2),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            if (item.balanceText.isNotEmpty) {
              return Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F8F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFC8E6C9)),
                    ),
                    child: Text(
                      item.balanceText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                  ),
                ],
              );
            }
            return const SizedBox.shrink();
          }),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                final changed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StayEventBookingDetailsScreen(
                      bookingId: item.bookingId,
                      initialBooking: item,
                    ),
                  ),
                );
                if (changed == true && mounted) {
                  _fetchTab(_selectedTab, force: true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isCancelled ? const Color(0xFF757575) : const Color(0xFF2E7D32),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                'View Booking',
                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApiRideCard(MyBookingCardItem item, String tabKey) {
    final isPending = tabKey == 'pending' || item.status == 'pending';
    final hasNetworkAvatar = item.driverAvatar.startsWith('http');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEDE7F6), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B3AA8).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: hasNetworkAvatar
                    ? Image.network(
                        item.driverAvatar,
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const CircleAvatar(
                          radius: 29,
                          backgroundColor: Color(0xFFEDE7F6),
                          child: Icon(Icons.person_rounded, color: Color(0xFF5B3AA8)),
                        ),
                      )
                    : Image.asset(
                        'assets/images/image 27.png',
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const CircleAvatar(
                          radius: 29,
                          backgroundColor: Color(0xFFEDE7F6),
                          child: Icon(Icons.person_rounded, color: Color(0xFF5B3AA8)),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.driverName.isNotEmpty ? item.driverName : item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E1B1E),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.vehicleSubtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.vehicleSubtitle,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF757575)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 16),
                        const SizedBox(width: 3),
                        Text(
                          item.driverRating > 0 ? item.driverRating.toStringAsFixed(1) : '0 stars',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1B1E),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isPending)
                const Text(
                  'Pending',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFD32F2F)),
                )
              else
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 20, color: Color(0xFF1E1B1E)),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sharing ride details...')),
                    );
                  },
                ),
            ],
          ),
          if (item.costPerSeatText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.costPerSeatText,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1B1E),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.pickupLocation.isNotEmpty ? item.pickupLocation : 'Pickup',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B1E)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.pickupDateFormatted.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.pickupDateFormatted,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B1E)),
                      ),
                    ],
                    if (item.departureTimeFormatted.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.departureTimeFormatted,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF757575)),
                      ),
                    ],
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 10, left: 6, right: 6),
                child: Text('- - - - - - - -', style: TextStyle(color: Color(0xFFBDBDBD), fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.destinationLocation.isNotEmpty ? item.destinationLocation : 'Destination',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B1E)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                    ),
                    if (item.destinationDateFormatted.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.destinationDateFormatted,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B1E)),
                      ),
                    ],
                    if (item.arrivalTimeFormatted.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.arrivalTimeFormatted,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF757575)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (item.availableSeatsText.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                _buildSeatBox(isOccupied: true),
                const SizedBox(width: 8),
                _buildSeatBox(isOccupied: true),
                const SizedBox(width: 8),
                _buildSeatBox(isOccupied: true),
                const SizedBox(width: 8),
                _buildSeatBox(isOccupied: false),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.availableSeatsText,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF757575)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (item.pinText.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF3EDF7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                item.pinText,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF5B3AA8)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (isPending) ...[
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RideAwaitingConfirmationScreen(
                        bookingId: item.bookingId,
                        session: RideBookingSession(
                          bookingId: item.bookingId,
                          pickup: item.pickupLocation,
                          destination: item.destinationLocation,
                          seatsCount: 1,
                          driver: RideDriver(
                            name: item.driverName,
                            carModel: item.vehicleSubtitle,
                            avatarImage: item.driverAvatar,
                            rating: item.driverRating,
                          ),
                        ),
                      ),
                    ),
                  );
                  if (mounted) _fetchTab(_selectedTab, force: true);
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF5B3AA8)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'View Details',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF5B3AA8)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () {
                  final name = item.driverName.isNotEmpty ? item.driverName : 'Driver';
                  final initials = name.trim().split(' ').map((e) => e[0]).take(2).join().toUpperCase();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RideMessagesScreen(
                        bookingId: item.bookingId,
                        contactName: name,
                        contactInitials: initials,
                        isDriver: false,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 18),
                label: const Text('Message to driver', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B3AA8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  final changed = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RideConfirmedDetailScreen112(
                        bookingId: item.bookingId,
                        bookingData: item.rawJson,
                        state: classifyBookingStatus(item.status),
                      ),
                    ),
                  );
                  if (changed == true && mounted) {
                    _fetchTab(_selectedTab, force: true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B3AA8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text(
                  'View booking',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (item.statusRideConformText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Center(
                child: Text(
                  item.statusRideConformText,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF1E1B1E)),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildSeatBox({required bool isOccupied}) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isOccupied ? const Color(0xFFEDE7F6) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isOccupied ? Colors.transparent : const Color(0xFF4CAF50), width: 1.5),
      ),
      child: Center(
        child: Icon(
          Icons.person_outline_rounded,
          size: 18,
          color: isOccupied ? const Color(0xFF1E1B1E) : Colors.transparent,
        ),
      ),
    );
  }
}
