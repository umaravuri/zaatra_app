// Figma: 1:5383 (All), 1:5534 (Stays), 1:5280 (Events halls), 1:5593 (Rider)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay/property_search_card.dart';
import '../../../../models/stay/stay_search_query.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../widgets/customer_booking_widgets.dart';
import '../customer-stay/property_detail_screen_62.dart';

/// "My Wishlist". Stays only for now: loaded from `GET /properties/wishlist`;
/// the heart removes a property through `POST /properties/wishlist/toggle`.
class MyWishlistScreen extends StatefulWidget {
  const MyWishlistScreen({super.key});

  @override
  State<MyWishlistScreen> createState() => _MyWishlistScreenState();
}

class _MyWishlistScreenState extends State<MyWishlistScreen> {
  bool _loading = true;
  String? _error;
  List<PropertySearchCard> _items = [];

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
    final res = await CustomerStayService.getWishlist();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.ok) {
        _items = res.data!.properties;
      } else {
        _error = res.message;
      }
    });
  }

  Future<void> _remove(PropertySearchCard card) async {
    final ok = await CustomerStayService.toggleWishlist(card.propertyId);
    if (!mounted) return;
    if (ok) {
      setState(() => _items = _items.where((c) => c.propertyId != card.propertyId).toList());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update your wishlist. Please try again.')),
      );
    }
  }

  void _open(PropertySearchCard card) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PropertyDetailScreen(
          propertyId: card.propertyId,
          query: StaySearchQuery(destination: card.city ?? ''),
          initialWishlisted: true,
        ),
      ),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(8, MediaQuery.of(context).padding.top + 8, 8, 24),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Row(children: [
              IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                onPressed: () => Navigator.maybePop(context),
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: 48),
                  child: Text('My Wishlist',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ),
          Expanded(child: _buildBody()),
        ],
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
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(child: Text('Nothing saved yet', style: TextStyle(color: AppColors.textSecondary)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [for (final c in _items) _placeCard(c)],
      ),
    );
  }

  Widget _placeCard(PropertySearchCard c) {
    final rating = c.rating != null
        ? ' ${c.reviewsCount != null ? ' (${c.reviewsCount} reviews)' : ''}'
        : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9E6F3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(children: [
            if (c.image != null)
              BookingImage(path: c.image!, width: double.infinity, height: 156, radius: 8)
            else
              Container(
                height: 156,
                width: double.infinity,
                decoration: BoxDecoration(color: const Color(0xFFF3EDF7), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.hotel_rounded, color: AppColors.primary, size: 40),
              ),
            Positioned(
              top: 8,
              right: 10,
              child: GestureDetector(
                onTap: () => _remove(c),
                child: const Icon(Icons.favorite, color: Colors.white, size: 22),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.title,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: Text(c.location ?? c.city ?? '',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ),
                  if (c.type != null)
                    Text(c.type!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ]),
                if (rating != null) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    const Icon(Icons.star_rounded, size: 13, color: Color(0xFFE8590C)),
                    Text(rating, style: const TextStyle(fontSize: 11)),
                  ]),
                ],
                if (c.priceDisplayText != null || c.basePrice != null) ...[
                  const SizedBox(height: 6),
                  Text(c.priceDisplayText ?? '₹${c.basePrice!.round()}', style: const TextStyle(fontSize: 12)),
                ],
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _open(c),
                  child: Container(
                    height: 40,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                    child: const Text('View & Details', style: TextStyle(color: Colors.white, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
