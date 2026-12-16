import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay/property_search_card.dart';
import '../../../../models/stay/stay_filters.dart';
import '../../../../models/stay/stay_search_query.dart';
import '../../../../services/customer_stay_service.dart';
import 'property_detail_screen_62.dart';
import 'stay_filters_screen_43.dart';
import 'stay_ride_search_screen_41.dart';

class StaySearchResultsScreen extends StatefulWidget {
  final StaySearchQuery query;
  final StayFilters initialFilters;

  const StaySearchResultsScreen({
    super.key,
    required this.query,
    this.initialFilters = const StayFilters(),
  });

  @override
  State<StaySearchResultsScreen> createState() => _StaySearchResultsScreenState();
}

class _StaySearchResultsScreenState extends State<StaySearchResultsScreen> {
  static const _sortOptions = <String, String>{
    'price_asc': 'Price: Low to High',
    'price_desc': 'Price: High to Low',
    'rating_desc': 'Top Rated',
    'distance_asc': 'Distance: Nearest First',
  };
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  late StayFilters _filters;
  bool _loading = true;
  String? _error;
  List<PropertySearchCard> _properties = [];
  List<PropertySearchCard> _recommended = [];

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await CustomerStayService.searchProperties(widget.query, filters: _filters);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.ok) {
        _properties = _applyClientFilters(res.data!.properties);
        _recommended = res.data!.recommended;
      } else {
        _error = res.message;
      }
    });
  }

  /// Enforces rating range upper/lower bounds and matches selected facilities
  /// against each card's `facilities` list as a client-side safety net.
  List<PropertySearchCard> _applyClientFilters(List<PropertySearchCard> cards) {
    return cards.where((c) {
      final r = c.rating ?? 0;
      if (_filters.minRating > 1 && r < _filters.minRating) return false;
      if (_filters.maxRating > 0 && _filters.maxRating < 5 && r > _filters.maxRating) {
        return false;
      }
      if (_filters.facilities.isNotEmpty) {
        final have = c.facilities.map((f) => f.toLowerCase()).toList();
        final matchesAll = _filters.facilities.every(
          (want) => have.any((f) => f.contains(want.toLowerCase())),
        );
        if (!matchesAll) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _toggleFavorite(PropertySearchCard card) async {
    final ok = await CustomerStayService.toggleWishlist(card.propertyId);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update your wishlist. Please sign in and try again.')),
      );
      return;
    }
    PropertySearchCard flip(PropertySearchCard c) =>
        c.propertyId == card.propertyId ? c.copyWith(isWishlisted: !c.isWishlisted) : c;
    setState(() {
      _properties = _properties.map(flip).toList();
      _recommended = _recommended.map(flip).toList();
    });
  }

  void _showSortModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Sort Stays By',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  IconButton(icon: const Icon(Icons.close_rounded, size: 20), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 12),
              ..._sortOptions.entries.map((opt) {
                final isSelected = _filters.sortBy == opt.key;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt.value,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    _filters = _filters.copyWith(sortBy: opt.key);
                    _load();
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFilters() async {
    final result = await Navigator.push<StayFilters>(
      context,
      MaterialPageRoute(builder: (_) => StayFiltersScreen(initial: _filters)),
    );
    if (result != null) {
      _filters = result;
      _load();
    }
  }

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StayRideSearchScreen(
          initialDestination: widget.query.destination,
          initialCheckIn: widget.query.checkIn,
          initialCheckOut: widget.query.checkOut,
        ),
      ),
    );
  }

  void _openDetail(PropertySearchCard card) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PropertyDetailScreen(propertyId: card.propertyId, query: widget.query),
      ),
    );
  }

  String _shortDate(DateTime? d) => d == null ? '' : '${d.day} ${_months[d.month - 1]}';

  String _subtitle() {
    final q = widget.query;
    final dates = (q.checkIn != null && q.checkOut != null)
        ? '${_shortDate(q.checkIn)} - ${_shortDate(q.checkOut)} · '
        : '';
    return '${q.adults} ${q.adults == 1 ? 'adult' : 'adults'}, '
        '${q.children} ${q.children == 1 ? 'child' : 'children'}, '
        '${q.rooms} ${q.rooms == 1 ? 'room' : 'rooms'}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.query.destination.isEmpty ? 'All stays' : widget.query.destination,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              _subtitle(),
              style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.85)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded, color: Colors.white, size: 22),
            onPressed: _openSearch,
          ),
        ],
        centerTitle: false,
        backgroundColor: AppColors.primary,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Expanded(child: _buildFilterPill(icon: Icons.swap_vert_rounded, label: 'Sort', onTap: _showSortModal)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildFilterPill(
                      icon: Icons.tune_rounded,
                      label: _filters.hasActiveFilters ? 'Filter •' : 'Filter',
                      onTap: _openFilters,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final empty = _properties.isEmpty;
    final items = <PropertySearchCard>[..._properties];
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      children: [
        if (empty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(Icons.hotel_outlined, size: 54, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                const Text('No Stays Found',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                const Text('Try adjusting your search criteria',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
        for (final c in items) ...[_buildCard(c), const SizedBox(height: 16)],
        if (_recommended.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: 4, bottom: 12),
            child: Text('Recommended for you',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          ),
          for (final c in _recommended) ...[_buildCard(c), const SizedBox(height: 16)],
        ],
      ],
    );
  }

  Widget _buildCard(PropertySearchCard card) {
    final screenWidth = MediaQuery.of(context).size.width;
    final imageWidth = screenWidth < 380 ? 102.0 : 114.0;
    final specs = card.specs.values.map((v) => v?.toString() ?? '').where((v) => v.isNotEmpty).take(3).toList();
    final priceText = card.priceDisplayText ??
        (card.basePrice != null ? '₹${card.basePrice!.round()}' : null);

    return GestureDetector(
      onTap: () => _openDetail(card),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8E8EE)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: imageWidth,
                    height: 190,
                    color: const Color(0xFFF3EDF7),
                    child: (card.image != null && card.image!.isNotEmpty)
                        ? Image.network(
                            card.image!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                                child: Icon(Icons.hotel_rounded, color: AppColors.primary, size: 36)),
                          )
                        : const Center(child: Icon(Icons.hotel_rounded, color: AppColors.primary, size: 36)),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => _toggleFavorite(card),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4)],
                      ),
                      child: Center(
                        child: Icon(
                          card.isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: card.isWishlisted ? const Color(0xFFE91E63) : AppColors.primary,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(card.title,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (card.location != null) ...[
                    const SizedBox(height: 2),
                    Text(card.location!,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                  if (card.rating != null) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 14, color: Color(0xFFFFB800)),
                        const SizedBox(width: 3),
                        Text('${card.rating}',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        if (card.ratingSummaryText != null)
                          Flexible(
                            child: Text(', ${card.ratingSummaryText}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                      ],
                    ),
                  ],
                  if (specs.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(specs.join(' · '),
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      if (card.freeCancellation == true)
                        _buildTag(Icons.check_circle_outline, 'Free cancellation', const Color(0xFF2E7D32)),
                      if (card.servesBreakfast == true)
                        _buildTag(Icons.coffee_outlined, 'Breakfast included', AppColors.textSecondary),
                      for (final b in card.badges.take(2)) _buildTag(Icons.local_offer_outlined, b, AppColors.textSecondary),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (card.priceForNightsText != null)
                    Text(card.priceForNightsText!,
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                  if (priceText != null) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(priceText,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ),
                  ],
                  if (card.distanceText != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 12, color: AppColors.textSecondary),
                        const SizedBox(width: 2),
                        Text(card.distanceText!,
                            style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Flexible(child: Text(text, style: TextStyle(fontSize: 10.5, color: color), overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Widget _buildFilterPill({required IconData icon, required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(color: const Color(0xFFEDE7F6), borderRadius: BorderRadius.circular(22)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}
