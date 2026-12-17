// Figma: 1:2112 (Choose your event venue)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
import 'event_guest_details_screen.dart';

/// Choose Event Venue (Screen 4) backed by `GET /api/properties/events/:id/venues`.
class EventChooseVenueScreen extends StatefulWidget {
  final String propertyId;
  final String propertyName;
  final String propertyImage;
  final String propertyAddress;
  final double rating;
  final int reviewCount;
  final String date;
  final String slotType;
  final String startTime;
  final String endTime;
  final int guests;
  final String eventType;

  const EventChooseVenueScreen({
    super.key,
    required this.propertyId,
    required this.propertyName,
    this.propertyImage = '',
    this.propertyAddress = '',
    this.rating = 0,
    this.reviewCount = 0,
    required this.date,
    required this.slotType,
    required this.startTime,
    required this.endTime,
    required this.guests,
    required this.eventType,
  });

  @override
  State<EventChooseVenueScreen> createState() => _EventChooseVenueScreenState();
}

class _EventChooseVenueScreenState extends State<EventChooseVenueScreen> {
  EventVenuesResponse? _venues;
  bool _loading = true;
  String? _error;
  String? _selectedUnitId;
  bool _decorationIncluded = false;
  bool _djSoundIncluded = false;

  @override
  void initState() {
    super.initState();
    _loadVenues();
  }

  Future<void> _loadVenues() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await EventApiService.getEventVenues(
        widget.propertyId,
        date: widget.date,
        slotType: widget.slotType,
        guests: widget.guests,
      );
      if (!mounted) return;
      setState(() {
        _venues = res;
        _selectedUnitId = res.recommendedHall?.unitId ??
            (res.halls.isNotEmpty ? res.halls.first.unitId : null);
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

  Future<void> _proceedToGuestDetails(EventHallUnit hall) async {
    final token = await AuthService.getToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to continue with your event booking.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventGuestDetailsScreen(
          propertyId: widget.propertyId,
          propertyName: (_venues?.propertyName.isNotEmpty == true)
              ? _venues!.propertyName
              : widget.propertyName,
          propertyImage: hall.photos.isNotEmpty ? hall.photos.first : widget.propertyImage,
          propertyAddress: widget.propertyAddress,
          rating: widget.rating,
          reviewCount: widget.reviewCount,
          unitId: hall.unitId,
          hallName: hall.name,
          eventType: widget.eventType,
          eventDate: widget.date,
          slotType: widget.slotType,
          startTime: widget.startTime,
          endTime: widget.endTime,
          guests: widget.guests,
          decorationIncluded: _decorationIncluded,
          djSoundIncluded: _djSoundIncluded,
          acRoomsCount: hall.acRoomsIncluded,
          deluxeRoomsCount: hall.deluxeRoomsIncluded,
          baseHallRent: hall.baseHallRent,
          taxesAndCharges: hall.taxesAndCharges,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Choose Your Event Venue',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _venues == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error ?? 'Failed to load venues',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        CustomButton(text: 'Retry', onPressed: _loadVenues),
                      ],
                    ),
                  ),
                )
              : _buildContent(_venues!),
    );
  }

  Widget _buildContent(EventVenuesResponse v) {
    final allHalls = v.halls.isNotEmpty
        ? v.halls
        : (v.recommendedHall != null ? [v.recommendedHall!] : <EventHallUnit>[]);
    final selectedHall = allHalls.firstWhere(
      (h) => h.unitId == _selectedUnitId,
      orElse: () => allHalls.first,
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(v.propertyName.isNotEmpty ? v.propertyName : widget.propertyName,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${v.eventDate} • ${v.guests} guests',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              for (final hall in allHalls)
                _hallCard(
                  hall,
                  isRecommended: v.recommendedHall?.unitId == hall.unitId,
                  selected: _selectedUnitId == hall.unitId,
                  onTap: hall.isAvailable
                      ? () => setState(() => _selectedUnitId = hall.unitId)
                      : null,
                ),
              const SizedBox(height: 16),
              const Text('Add-ons',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (v.decorationAddon.available)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Decoration',
                      style: TextStyle(fontSize: 13)),
                  subtitle: Text('+ ₹${v.decorationAddon.fee.toInt()}',
                      style: const TextStyle(fontSize: 12)),
                  value: _decorationIncluded,
                  onChanged: (val) =>
                      setState(() => _decorationIncluded = val),
                ),
              if (v.djSoundAddon.available)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title:
                      const Text('DJ & Sound', style: TextStyle(fontSize: 13)),
                  subtitle: Text('+ ₹${v.djSoundAddon.fee.toInt()}',
                      style: const TextStyle(fontSize: 12)),
                  value: _djSoundIncluded,
                  onChanged: (val) => setState(() => _djSoundIncluded = val),
                ),
            ],
          ),
        ),
        if (allHalls.isNotEmpty)
          Container(
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFEFEDF6))),
            ),
            child: CustomButton(
              text: 'Continue',
              onPressed: () => _proceedToGuestDetails(selectedHall),
            ),
          ),
      ],
    );
  }

  Widget _hallCard(
    EventHallUnit hall, {
    required bool isRecommended,
    required bool selected,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF6F4FC) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFEFEDF6),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hall.photos.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  hall.photos.first,
                  height: 130,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 130,
                    color: const Color(0xFFEEEAF6),
                    child: const Center(
                      child: Icon(Icons.apartment, size: 36, color: AppColors.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(hall.name,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                if (isRecommended)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('Recommended',
                        style: TextStyle(fontSize: 10, color: Colors.white)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${hall.indoorOutdoor} • Seating: ${hall.seatingCapacity} • Floating: ${hall.floatingCapacity}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              'Hall Rent: ₹${hall.baseHallRent.toInt()} • Advance (${hall.advancePercent}%): ₹${hall.advanceAmount.toInt()}',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
