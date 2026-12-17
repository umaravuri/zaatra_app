import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/host_property_inventory.dart';
import '../../../models/host_updated_property_draft_model.dart';
import '../../../models/stay_models.dart';
import '../../../services/api_service.dart';
import '../../../services/host_api_service.dart';
import '../../../services/host_listing_service.dart';
import '../../../services/stay_api_service.dart';
import 'host_screen_16_unit_type.dart';
import 'host_screen_8_location_map.dart';
import 'host_screen_17_unit_details.dart';

class HostPropertyPreviewScreen extends StatefulWidget {
  final HostListing listing;

  const HostPropertyPreviewScreen({super.key, required this.listing});

  @override
  State<HostPropertyPreviewScreen> createState() => _HostPropertyPreviewScreenState();
}

class _HostPropertyPreviewScreenState extends State<HostPropertyPreviewScreen> {
  PropertyDetailsModel? _details;
  List<HostUnitSummary> _units = const [];
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _error;
  int _selectedImageIndex = 0;

  bool get _isEvent =>
      (widget.listing.type ?? '').toLowerCase().contains('event') ||
      (widget.listing.type ?? '').toLowerCase().contains('banquet');

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final detailsFuture = StayApiService.getPropertyDetails(widget.listing.id);
      final unitsFuture = HostApiService.getPropertyInventory(widget.listing.id)
          .then<List<HostUnitSummary>>((inv) => inv.units)
          .catchError((_) => <HostUnitSummary>[]);
      final results = await Future.wait<dynamic>([detailsFuture, unitsFuture]);
      if (!mounted) return;
      setState(() {
        _details = results[0] as PropertyDetailsModel;
        _units = results[1] as List<HostUnitSummary>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteProperty() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Property'),
        content: Text('Are you sure you want to delete "${widget.listing.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    final res = await HostApiService.deleteProperty(widget.listing.id);
    if (!mounted) return;
    setState(() => _isDeleting = false);

    if (res['success'] == true) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text((res['message'] ?? 'Failed to delete property').toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/image 31.png',
                width: double.infinity,
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null || _details == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
                          const SizedBox(height: 12),
                          const Text('Failed to load property details'),
                          const SizedBox(height: 8),
                          ElevatedButton(onPressed: _loadDetails, child: const Text('Retry')),
                        ],
                      ),
                    )
                  : _buildBody(_details!),
        ],
      ),
      bottomNavigationBar: _buildBottomActionBar(),
    );
  }

  Widget _buildBody(PropertyDetailsModel d) {
    final photos = d.photos.isNotEmpty ? d.photos : (d.coverImage.isNotEmpty ? [d.coverImage] : <String>[]);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                height: 230,
                width: double.infinity,
                color: const Color(0xFFF3EDF7),
                child: photos.isEmpty
                    ? const Center(child: Icon(Icons.hotel_rounded, size: 64, color: AppColors.primary))
                    : Image.network(
                        photos[_selectedImageIndex.clamp(0, photos.length - 1)],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.hotel_rounded, size: 64, color: AppColors.primary),
                        ),
                      ),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 14,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_back, color: AppColors.textPrimary, size: 20),
                  ),
                ),
              ),
            ],
          ),
          if (photos.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: List.generate(photos.length.clamp(0, 4), (i) {
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedImageIndex = i),
                      child: Container(
                        height: 58,
                        margin: EdgeInsets.only(right: i == photos.length.clamp(0, 4) - 1 ? 0 : 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _selectedImageIndex == i ? AppColors.primary : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(photos[i], fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(d.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBackground,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(d.type, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 18),
                    const SizedBox(width: 4),
                    Text('${d.overallRating} (${d.totalReviews} Reviews) • ${d.ratingLabel}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(d.address, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 16),

                // Conditional Stay vs Event Summary Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEvent ? 'Event Venue Pricing' : 'Stay Pricing Preview',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.priceDisplayText.isNotEmpty
                            ? d.priceDisplayText
                            : '₹${d.basePrice.toStringAsFixed(0)} + ₹${d.taxesAndCharges.toStringAsFixed(0)} Taxes & Charges',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),

                if (_units.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _buildUnitsSection(),
                ],

                if (d.about.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text('About Property', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(d.about, style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.4)),
                ],

                if (d.popularAmenities.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text('Popular Amenities', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: d.popularAmenities
                        .map((a) => Chip(
                              label: Text(a.label, style: const TextStyle(fontSize: 12)),
                              backgroundColor: const Color(0xFFF6F5FA),
                            ))
                        .toList(),
                  ),
                ],

                if (d.faqs.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text('FAQs', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...d.faqs.map((f) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.question, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(f.answer, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          ],
                        ),
                      )),
                ],

                if (d.cancellationPolicy.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text('Policies', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(d.cancellationPolicy, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _resolveUnitThumb(HostUnitSummary u) {
    final thumb = (u.fields['thumbnail'] ?? '').toString().trim();
    final photos = u.fields['photos'];
    final firstPhoto = (photos is List && photos.isNotEmpty) ? photos.first.toString().trim() : '';
    final raw = thumb.isNotEmpty ? thumb : firstPhoto;
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return '${ApiService.serverBaseUrl}${raw.startsWith('/') ? '' : '/'}$raw';
  }

  Widget _buildUnitsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rooms & Units (${_units.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ..._units.map((u) {
          final thumbUrl = _resolveUnitThumb(u);
          final priceText = (u.fields['formattedPrice'] ??
                  (u.fields['price'] != null ? '₹${u.fields['price']}' : ''))
              .toString()
              .trim();
          final acceptance = (u.fields['bookingAcceptance'] ?? '').toString().trim();
          final detailLine = u.details.where((item) => item != priceText).join(' · ');
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 64,
                    height: 64,
                    color: AppColors.primaryBackground,
                    child: thumbUrl.isNotEmpty
                        ? Image.network(
                            thumbUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.bed_rounded,
                              color: AppColors.primary,
                              size: 28,
                            ),
                          )
                        : const Icon(
                            Icons.bed_rounded,
                            color: AppColors.primary,
                            size: 28,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              u.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (priceText.isNotEmpty)
                            Text(
                              priceText,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                        ],
                      ),
                      if (detailLine.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          detailLine,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (acceptance.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBackground,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            acceptance == 'review_request' ? 'Review Request' : 'Instant Booking',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  HostUpdatedPropertyDraft _buildDraftFromDetails() {
    final d = _details;
    if (d == null) {
      return HostUpdatedPropertyDraft(
        propertyId: widget.listing.id,
        propertyName: widget.listing.title,
        propertyType: widget.listing.type ?? '',
      );
    }
    return HostUpdatedPropertyDraft(
      propertyId: widget.listing.id,
      propertyName: d.title,
      propertyType: d.type,
      locationInput: d.address,
      latitude: d.latitude ?? 17.3850,
      longitude: d.longitude ?? 78.4867,
      facilities: d.popularAmenities.map((a) => a.label).toList(),
      allowsChildren: d.allowsChildren,
      allowsPets: d.petPolicyAllowed.isNotEmpty ? d.petPolicyAllowed : 'no',
      petFeeMode: d.petPolicyCharges.isNotEmpty ? d.petPolicyCharges : 'free',
    );
  }

  Widget _buildBottomActionBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _details == null
                        ? null
                        : () async {
                            final draft = _buildDraftFromDetails();
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HostScreen8LocationMap(draft: draft),
                              ),
                            );
                            _loadDetails();
                          },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      final draft = _buildDraftFromDetails();
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HostScreen16UnitType(draft: draft),
                        ),
                      );
                      _loadDetails();
                    },
                    icon: const Icon(Icons.add_home_work_outlined, size: 18),
                    label: const Text('Add Unit'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isDeleting ? null : _deleteProperty,
                    icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                    label: const Text('Delete', style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
