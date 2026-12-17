import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay/property_details.dart';
import '../../../../models/stay/stay_booking_session.dart';
import '../../../../models/stay/stay_search_query.dart';
import '../../../../services/customer_stay_service.dart';
import 'select_room_screen_54.dart';
import 'stay_host_chat_screen.dart';

class PropertyDetailScreen extends StatefulWidget {
  final String propertyId;
  final StaySearchQuery query;
  final bool initialWishlisted;

  const PropertyDetailScreen({
    super.key,
    required this.propertyId,
    required this.query,
    this.initialWishlisted = false,
  });

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  PropertyDetails? _details;
  bool _loading = true;
  String? _error;
  late bool _isFavorite;
  late StaySearchQuery _query;
  int _selectedImageIndex = 0;
  bool _isDescriptionExpanded = false;
  int _testimonialIndex = 0;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.initialWishlisted;
    _query = widget.query;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await CustomerStayService.getPropertyDetails(widget.propertyId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _details = res.data;
      _error = res.ok ? null : res.message;
    });
  }

  Future<void> _toggleFavorite() async {
    final ok = await CustomerStayService.toggleWishlist(widget.propertyId);
    if (!mounted) return;
    if (ok) {
      setState(() => _isFavorite = !_isFavorite);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update your wishlist. Please sign in and try again.')),
      );
    }
  }

  List<String> get _gallery {
    final d = _details!;
    final list = <String>[
      if (d.coverImage != null) d.coverImage!,
      ...d.photos.where((p) => p != d.coverImage),
    ];
    return list;
  }

  String _fmt(DateTime d) => '${d.day} ${_months[d.month - 1]}, ${_days[d.weekday - 1]}';

  StayBookingSession _session() {
    final d = _details!;
    final r = d.reviewsSummary;
    return StayBookingSession(
      query: _query,
      propertyId: d.propertyId.isNotEmpty ? d.propertyId : widget.propertyId,
      propertyTitle: d.title,
      propertyImage: d.coverImage,
      propertyCity: d.city,
      rating: r?.overallRating,
      reviewsCount: r?.totalReviews,
      checkInTime: d.propertyRules?.checkInFrom,
      checkOutTime: d.propertyRules?.checkOutUntil,
    );
  }

  Future<void> _openGoogleMaps(double? lat, double? lng) async {
    if (lat == null || lng == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openRooms() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SelectRoomScreen(session: _session())),
    );
  }

  void _openHostChat() {
    final d = _details!;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StayHostChatScreen(
          propertyId: d.propertyId,
          propertyTitle: d.title,
          session: _session(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    if (_error != null || _details == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error ?? 'Could not load this property.',
                    textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 12),
                TextButton(onPressed: _load, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }

    final d = _details!;
    final preview = d.stayPreview;
    final r = d.reviewsSummary;
    final location = [d.address, d.city, d.state].where((e) => e != null && e.isNotEmpty).join(', ');

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildGallerySection(d),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(d.title,
                                    style: const TextStyle(
                                        fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                              ),
                              if (d.type != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDE7EE),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(d.type!,
                                      style: const TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFE91E63))),
                                ),
                              ],
                            ],
                          ),
                          if (r?.overallRating != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 18),
                                const SizedBox(width: 4),
                                Text('${r!.overallRating}',
                                    style: const TextStyle(
                                        fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                Text(
                                  [
                                    if (r.totalReviews != null) ' (${r.totalReviews} Reviews)',
                                    if (r.ratingLabel != null) ' · ${r.ratingLabel}',
                                  ].join(),
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ],
                          if (location.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            InkWell(
                              onTap: () => _openGoogleMaps(d.latitude, d.longitude),
                              child: Row(
                                children: [
                                  const Icon(Icons.location_on, size: 15, color: AppColors.primary),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(location,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.primary,
                                          decoration: TextDecoration.underline,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          _buildReservationCard(preview),
                          if (d.about != null) ...[
                            const SizedBox(height: 22),
                            _sectionTitle('About Property'),
                            const SizedBox(height: 8),
                            Text(
                              d.about!,
                              maxLines: _isDescriptionExpanded ? null : 3,
                              overflow: _isDescriptionExpanded ? null : TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.5),
                            ),
                            GestureDetector(
                              onTap: () => setState(() => _isDescriptionExpanded = !_isDescriptionExpanded),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(_isDescriptionExpanded ? 'Show Less' : 'Show More',
                                    style: const TextStyle(
                                        fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                              ),
                            ),
                          ],
                          if (d.popularAmenities.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildAmenitiesSection(d),
                          ],
                          if (r != null && r.categories.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildReviewBarsSection(r),
                          ],
                          if (r != null && r.reviews.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildTestimonialsSection(r),
                          ],
                          const SizedBox(height: 24),
                          _buildFaqSection(d),
                          if (d.latitude != null || location.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildLocationPreview(d, location),
                          ],
                          if (d.cancellationPolicy != null ||
                              d.propertyRules != null ||
                              d.safetySecurity != null) ...[
                            const SizedBox(height: 24),
                            _buildPoliciesSection(d),
                          ],
                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(preview),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) => Text(
        t,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
      );

  Widget _buildBottomBar(StayPreview? preview) {
    final price = preview?.priceDisplayText ??
        (preview?.totalPrice != null ? '₹${preview!.totalPrice!.round()}' : null);
    final nights = _query.nights;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, -4))],
      ),
      child: Row(
        children: [
          if (price != null)
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(price,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ),
                  if (nights != null)
                    Text('Price for $nights ${nights == 1 ? 'Night' : 'Nights'}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
          if (price != null) const SizedBox(width: 20),
          Expanded(
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _openRooms,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                child: const Text('See Availability',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _netImage(String url, {double? iconSize}) => Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Center(child: Icon(Icons.hotel_rounded, size: iconSize ?? 40, color: AppColors.primary)),
      );

  Widget _buildGallerySection(PropertyDetails d) {
    final gallery = _gallery;
    final shown = gallery.take(4).toList();
    final extra = (d.totalPhotosCount ?? gallery.length) - shown.length;
    final selected = gallery.isEmpty ? null : gallery[_selectedImageIndex.clamp(0, gallery.length - 1)];
    return Column(
      children: [
        Stack(
          children: [
            Container(
              height: 240,
              width: double.infinity,
              color: const Color(0xFFF3EDF7),
              child: selected == null
                  ? const Center(child: Icon(Icons.hotel_rounded, size: 64, color: AppColors.primary))
                  : _netImage(selected, iconSize: 64),
            ),
            Positioned(
              top: 14,
              left: 14,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                  child: const Center(child: Icon(Icons.arrow_back, color: AppColors.textPrimary, size: 20)),
                ),
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: GestureDetector(
                onTap: _toggleFavorite,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                  child: Center(
                    child: Icon(
                      _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: _isFavorite ? const Color(0xFFE91E63) : AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (shown.length > 1) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Row(
              children: List.generate(shown.length, (index) {
                final isLast = index == shown.length - 1 && extra > 0;
                final isSelected = _selectedImageIndex == index;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedImageIndex = index),
                    child: Container(
                      height: 64,
                      margin: EdgeInsets.only(right: index == shown.length - 1 ? 0 : 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isSelected ? AppColors.primary : Colors.transparent, width: 2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _netImage(shown[index], iconSize: 20),
                            if (isLast)
                              Container(
                                color: Colors.black.withValues(alpha: 0.48),
                                child: Center(
                                  child: Text('+$extra More',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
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
          ),
        ],
      ],
    );
  }

  Widget _buildReservationCard(StayPreview? preview) {
    final q = _query;
    final checkIn = q.checkIn;
    final checkOut = q.checkOut;
    final priceLine = preview?.priceDisplayText;
    return InkWell(
      onTap: _showEditRequirementsSheet,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F5FD),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8DEF8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month_outlined, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (checkIn != null && checkOut != null) ? '${_fmt(checkIn)}  -  ${_fmt(checkOut)}' : '-',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ),
                const Icon(Icons.edit_outlined, color: AppColors.primary, size: 18),
              ],
            ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, color: Color(0xFFEAE3F7))),
            Row(
              children: [
                const Icon(Icons.people_outline_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  '${q.rooms} ${q.rooms == 1 ? 'Room' : 'Rooms'}, ${q.adults} ${q.adults == 1 ? 'Adult' : 'Adults'}, ${q.children} ${q.children == 1 ? 'Child' : 'Children'}',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
              ],
            ),
            if (priceLine != null) ...[
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, color: Color(0xFFEAE3F7))),
              Text(priceLine,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showEditRequirementsSheet() async {
    DateTime? selectedIn = _query.checkIn;
    DateTime? selectedOut = _query.checkOut;
    final roomsCtrl = TextEditingController(text: _query.rooms.toString());
    final adultsCtrl = TextEditingController(text: _query.adults.toString());
    final childrenCtrl = TextEditingController(text: _query.children.toString());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            final dateLabel = (selectedIn != null && selectedOut != null)
                ? '${_fmt(selectedIn!)}  -  ${_fmt(selectedOut!)}'
                : 'Select Check-in & Check-out';

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Change Requirements',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final picked = await showDateRangePicker(
                        context: ctx,
                        firstDate: today,
                        lastDate: today.add(const Duration(days: 365)),
                        initialDateRange: (selectedIn != null &&
                                selectedOut != null &&
                                !selectedIn!.isBefore(today))
                            ? DateTimeRange(start: selectedIn!, end: selectedOut!)
                            : null,
                      );
                      if (picked != null) {
                        setSheetState(() {
                          selectedIn = picked.start;
                          selectedOut = picked.end;
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFDAD3E8)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_month_outlined, color: AppColors.primary, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              dateLabel,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _numField('Rooms', roomsCtrl)),
                      const SizedBox(width: 12),
                      Expanded(child: _numField('Adults', adultsCtrl)),
                      const SizedBox(width: 12),
                      Expanded(child: _numField('Children', childrenCtrl)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        final rooms = (int.tryParse(roomsCtrl.text.trim()) ?? 1).clamp(1, 50);
                        final adults = (int.tryParse(adultsCtrl.text.trim()) ?? 1).clamp(1, 50);
                        final children = (int.tryParse(childrenCtrl.text.trim()) ?? 0).clamp(0, 50);
                        setState(() {
                          _query = StaySearchQuery(
                            destination: _query.destination,
                            checkIn: selectedIn,
                            checkOut: selectedOut,
                            rooms: rooms,
                            adults: adults,
                            children: children,
                            travellingWithPets: _query.travellingWithPets,
                            lat: _query.lat,
                            lng: _query.lng,
                          );
                        });
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Apply', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _numField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  IconData _amenityIcon(String label) {
    final l = label.toLowerCase();
    if (l.contains('wi')) return Icons.wifi_rounded;
    if (l.contains('tv')) return Icons.tv_rounded;
    if (l.contains('kitchen')) return Icons.soup_kitchen_rounded;
    if (l.contains('park')) return Icons.local_parking_rounded;
    if (l.contains('pool')) return Icons.pool_rounded;
    if (l.contains('wash') || l.contains('laundry')) return Icons.local_laundry_service_rounded;
    if (l.contains('water')) return Icons.hot_tub_rounded;
    if (l.contains('breakfast')) return Icons.free_breakfast_rounded;
    if (l.contains('lunch') || l.contains('dinner') || l.contains('restaurant')) return Icons.restaurant_rounded;
    return Icons.check_circle_outline_rounded;
  }

  Widget _buildAmenitiesSection(PropertyDetails d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Popular Amenities'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: d.popularAmenities.map((a) {
            final note = (a.provisionType != null && a.provisionType != 'Included') ? ' (${a.provisionType})' : '';
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF9FD),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEAE7F2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_amenityIcon(a.label), size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text('${a.label}$note',
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildReviewBarsSection(ReviewsSummary r) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFBFE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEBF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Guests Review',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              if (r.overallRating != null)
                Text('Overall ${r.overallRating} / 5.0',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 14),
          ...r.categories.entries.map((c) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 120,
                      child: Text(c.key,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (c.value / 5.0).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: const Color(0xFFEDE7F6),
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(c.value.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildTestimonialsSection(ReviewsSummary r) {
    final reviews = r.reviews;
    final t = reviews[_testimonialIndex.clamp(0, reviews.length - 1)];
    final stars = (t.rating ?? 0).round().clamp(0, 5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('What Our Guests Say'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E6F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryBackground),
                          child: const Center(child: Icon(Icons.person, color: AppColors.primary, size: 20)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (t.guestName != null)
                                Text(t.guestName!,
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
                              if (t.createdAt != null)
                                Text('${_months[t.createdAt!.month - 1]} ${t.createdAt!.year}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: List.generate(
                      stars,
                      (_) => const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 16),
                    ),
                  ),
                ],
              ),
              if (t.comment != null) ...[
                const SizedBox(height: 12),
                Text('“${t.comment}”',
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary, height: 1.4, fontStyle: FontStyle.italic)),
              ],
              if (reviews.length > 1) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    reviews.length > 8 ? 8 : reviews.length,
                    (dot) => GestureDetector(
                      onTap: () => setState(() => _testimonialIndex = dot),
                      child: Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _testimonialIndex == dot ? AppColors.primary : Colors.grey.shade300,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFaqSection(PropertyDetails d) {
    final faqs = d.faqs
        .map((f) => (
              (f['question'] ?? f['q'] ?? '').toString(),
              (f['answer'] ?? f['a'] ?? '').toString(),
            ))
        .where((f) => f.$2.isNotEmpty)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (faqs.isNotEmpty) ...[
          _sectionTitle('Frequently Asked Questions'),
          const SizedBox(height: 10),
          for (final f in faqs) _buildFaqTile(f.$1, f.$2),
          const SizedBox(height: 16),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F2FD),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5DCF6)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Have A Question?',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    SizedBox(height: 2),
                    Text('Ask the host about property details or request special packages.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _openHostChat,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                child: const Text('Message Host',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFaqTile(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEDEBF2)),
      ),
      child: ExpansionTile(
        title: Text(question,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(answer, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationPreview(PropertyDetails d, String location) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Location'),
        if (location.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(location, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
        const SizedBox(height: 10),
        InkWell(
          onTap: () => _openGoogleMaps(d.latitude, d.longitude),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 140,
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
                  if (d.latitude != null && d.longitude != null)
                    Positioned.fill(
                      child: Image.network(
                        'https://maps.googleapis.com/maps/api/staticmap'
                        '?center=${d.latitude},${d.longitude}'
                        '&zoom=15&size=600x300'
                        '&markers=color:red|${d.latitude},${d.longitude}'
                        '&key=${AppEnv.googleMapsApiKey}',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.map_rounded, size: 42, color: AppColors.primary),
                        ),
                      ),
                    )
                  else
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.map_rounded, size: 42, color: AppColors.primary),
                        SizedBox(height: 6),
                        Text(
                          'Tap to open in Google Maps',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  Positioned(
                    bottom: 10,
                    left: 12,
                    right: 12,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Tap to navigate',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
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

  Widget _buildPoliciesSection(PropertyDetails d) {
    final rules = d.propertyRules;
    final ruleLines = <String>[
      if (rules?.checkInFrom != null) 'Check-in from ${rules!.checkInFrom}',
      if (rules?.checkOutUntil != null) 'Check-out until ${rules!.checkOutUntil}',
      if (rules?.allowsChildren != null) rules!.allowsChildren! ? 'Children allowed' : 'Children not allowed',
      if (rules?.isSmokingAllowed != null) rules!.isSmokingAllowed! ? 'Smoking allowed' : 'Smoking not allowed',
      if (rules?.customRules != null) rules!.customRules!,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Policies & House Rules'),
        const SizedBox(height: 10),
        if (d.cancellationPolicy != null) _buildFaqTile('Cancellation Policy', d.cancellationPolicy!),
        if (ruleLines.isNotEmpty) _buildFaqTile('Property Rules', ruleLines.join('\n')),
        if (d.safetySecurity != null) _buildFaqTile('Safety & Hygiene', d.safetySecurity!),
      ],
    );
  }
}
