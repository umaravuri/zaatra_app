// Figma: 1:3593 (Event results)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
import 'event_detail_screen.dart';

/// Event hall search results backed by `GET /api/properties/events/search`.
class EventSearchResultsScreen extends StatefulWidget {
  final String location;
  final String? date;
  final String? eventType;
  final int guests;
  final double? lat;
  final double? lng;

  const EventSearchResultsScreen({
    super.key,
    this.location = '',
    this.date,
    this.eventType,
    this.guests = 300,
    this.lat,
    this.lng,
  });

  @override
  State<EventSearchResultsScreen> createState() =>
      _EventSearchResultsScreenState();
}

class _EventSearchResultsScreenState extends State<EventSearchResultsScreen> {
  List<EventHallSummary> _halls = [];
  bool _loading = true;
  String? _error;
  String _sortBy = 'recommended';
  String? _indoorOutdoor;
  final Set<String> _wishlistedIds = {};

  @override
  void initState() {
    super.initState();
    _fetchHalls();
  }

  Future<void> _fetchHalls() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await EventApiService.searchEvents(
        city: widget.location.isNotEmpty ? widget.location : null,
        date: widget.date,
        eventType: widget.eventType,
        guests: widget.guests,
        sortBy: _sortBy,
        indoorOutdoor: _indoorOutdoor,
        lat: widget.lat,
        lng: widget.lng,
      );
      if (!mounted) return;
      setState(() {
        _halls = res.halls;
        _wishlistedIds
          ..clear()
          ..addAll(res.halls.where((h) => h.isWishlisted).map((h) => h.id));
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

  Future<void> _toggleWishlist(EventHallSummary hall) async {
    final wasWishlisted = _wishlistedIds.contains(hall.id);
    setState(() {
      if (wasWishlisted) {
        _wishlistedIds.remove(hall.id);
      } else {
        _wishlistedIds.add(hall.id);
      }
    });
    try {
      await EventApiService.toggleWishlist(hall.propertyId);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (wasWishlisted) {
          _wishlistedIds.add(hall.id);
        } else {
          _wishlistedIds.remove(hall.id);
        }
      });
    }
  }

  void _showSortSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in const {
              'recommended': 'Recommended',
              'price_asc': 'Price: Low to High',
              'price_desc': 'Price: High to Low',
              'rating': 'Highest Rated',
              'distance': 'Nearest',
            }.entries)
              ListTile(
                title: Text(entry.value),
                trailing: _sortBy == entry.key
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _sortBy = entry.key);
                  _fetchHalls();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Venue Type',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            for (final opt in [null, 'Indoor', 'Outdoor', 'Both'])
              ListTile(
                title: Text(opt ?? 'All'),
                trailing: _indoorOutdoor == opt
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _indoorOutdoor = opt);
                  _fetchHalls();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (widget.date != null && widget.date!.isNotEmpty) widget.date!,
      if (widget.eventType != null && widget.eventType!.isNotEmpty)
        widget.eventType!,
      '${widget.guests} guests',
    ];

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
                      Text(
                          widget.location.isNotEmpty
                              ? widget.location
                              : 'All Cities',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(subtitleParts.join(' • '),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: _fetchHalls,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _showSortSheet,
                    child: const _ToolPill(
                        icon: Icons.swap_vert_rounded, label: 'Sort'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: _showFilterSheet,
                    child: const _ToolPill(
                        icon: Icons.filter_list_rounded, label: 'Filter'),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                    child: _ToolPill(icon: Icons.map_outlined, label: 'Map')),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: AppColors.textSecondary)),
                              const SizedBox(height: 12),
                              CustomButton(
                                  text: 'Retry', onPressed: _fetchHalls),
                            ],
                          ),
                        ),
                      )
                    : _halls.isEmpty
                        ? const Center(
                            child: Text(
                              'No event halls found for your search.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _fetchHalls,
                            child: ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: _halls.length,
                              itemBuilder: (context, i) {
                                final hall = _halls[i];
                                return _HallCard(
                                  hall: hall,
                                  isWishlisted:
                                      _wishlistedIds.contains(hall.id),
                                  onToggleWishlist: () =>
                                      _toggleWishlist(hall),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => EventDetailScreen(
                                        propertyId: hall.propertyId,
                                        date: widget.date,
                                        guests: widget.guests,
                                        eventType: widget.eventType,
                                      ),
                                    ),
                                  ),
                                );
                              },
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
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppColors.textPrimary),
          const SizedBox(width: 6),
          Text(label,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _HallCard extends StatelessWidget {
  final EventHallSummary hall;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  final VoidCallback onTap;

  const _HallCard({
    required this.hall,
    required this.isWishlisted,
    required this.onToggleWishlist,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEFEDF6)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(14)),
              child: Container(
                width: 118,
                height: 150,
                color: const Color(0xFFEEEAF6),
                child: hall.thumbnail.isNotEmpty
                    ? Image.network(
                        hall.thumbnail,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.apartment,
                            size: 36,
                            color: AppColors.primary),
                      )
                    : const Icon(Icons.apartment,
                        size: 36, color: AppColors.primary),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            hall.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                        InkWell(
                          onTap: onToggleWishlist,
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 18,
                            color: isWishlisted
                                ? Colors.red
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${hall.city} • ${hall.distanceKm.toStringAsFixed(1)} km',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.star,
                            size: 14, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 4),
                        Text(
                          '${hall.rating.toStringAsFixed(1)} (${hall.reviewCount})',
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Cap: ${hall.seatingCapacity}',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (hall.freeCancellation)
                      const Text(
                        'Free cancellation',
                        style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF16A34A),
                            fontWeight: FontWeight.w500),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      '₹${hall.basePrice.toInt()}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                    Text(
                      hall.pricingUnit.isNotEmpty
                          ? hall.pricingUnit
                          : '+ ₹${hall.taxesAndCharges.toInt()} taxes',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
