import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay_models.dart';
import '../../../../services/stay_api_service.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'stay_guest_details_screen.dart';

class SelectRoomScreen extends StatefulWidget {
  final String propertyId;
  final String propertyTitle;
  final String propertyAddress;
  final String checkInIso;
  final String checkOutIso;
  final int roomsCount;
  final int adultsCount;
  final int childrenCount;
  final bool hasPets;

  const SelectRoomScreen({
    super.key,
    required this.propertyId,
    this.propertyTitle = '',
    this.propertyAddress = '',
    this.checkInIso = '',
    this.checkOutIso = '',
    this.roomsCount = 1,
    this.adultsCount = 2,
    this.childrenCount = 0,
    this.hasPets = false,
  });

  @override
  State<SelectRoomScreen> createState() => _SelectRoomScreenState();
}

class _SelectRoomScreenState extends State<SelectRoomScreen> {
  PropertyAvailabilityResponse? _availability;
  bool _isLoading = true;
  String? _error;

  int _selectedUnitIndex = 0;
  int _selectedPlanIndex = 0;
  int _roomsBooked = 1;

  @override
  void initState() {
    super.initState();
    _roomsBooked = widget.roomsCount > 0 ? widget.roomsCount : 1;
    _loadAvailability();
  }

  Future<void> _loadAvailability() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await StayApiService.getPropertyAvailability(
        widget.propertyId,
        checkIn: widget.checkInIso,
        checkOut: widget.checkOutIso,
        rooms: widget.roomsCount,
        adults: widget.adultsCount,
        children: widget.childrenCount,
      );
      if (!mounted) return;
      setState(() {
        _availability = res;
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: CustomerAppBar(title: 'Choose Stay', subtitle: widget.propertyTitle),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _availability == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: CustomerAppBar(title: 'Choose Stay', subtitle: widget.propertyTitle),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
              const SizedBox(height: 12),
              const Text('Failed to load room availability'),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: _loadAvailability, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final avail = _availability!;
    final units = avail.units.where((u) => !u.isBlocked && u.availableRooms > 0).toList();
    if (units.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: CustomerAppBar(title: 'Choose Stay', subtitle: avail.title),
        body: const Center(child: Text('No rooms available for the selected dates.')),
      );
    }

    if (_selectedUnitIndex >= units.length) _selectedUnitIndex = 0;
    final selectedUnit = units[_selectedUnitIndex];
    final plans = selectedUnit.occupancyPlans;
    if (_selectedPlanIndex >= plans.length) _selectedPlanIndex = 0;
    final selectedPlan = plans.isNotEmpty ? plans[_selectedPlanIndex] : null;

    final nightlyRate = selectedPlan?.nightlyRate ?? selectedUnit.nightlyRate;
    final totalWithTaxes = (selectedPlan?.totalWithTaxes ?? selectedUnit.totalWithTaxes) * _roomsBooked;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomerAppBar(
        title: avail.headerTitle.isNotEmpty ? avail.headerTitle : 'Choose Stay',
        subtitle: avail.title,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (avail.recommendedPackage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          avail.recommendedPackage!.title,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                        if (avail.recommendedPackage!.summaryText.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(avail.recommendedPackage!.summaryText, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                        if (avail.recommendedPackage!.totalPriceText.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(avail.recommendedPackage!.totalPriceText, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (plans.isNotEmpty) ...[
                  const Text(
                    'Select Occupancy Plan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(plans.length, (i) {
                      final p = plans[i];
                      final isSelected = _selectedPlanIndex == i;
                      return ChoiceChip(
                        label: Text(p.label),
                        selected: isSelected,
                        onSelected: (_) => setState(() => _selectedPlanIndex = i),
                        selectedColor: AppColors.primaryBackground,
                        labelStyle: TextStyle(
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                ],

                ...List.generate(units.length, (index) {
                  final unit = units[index];
                  final isSelected = _selectedUnitIndex == index;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedUnitIndex = index;
                        _selectedPlanIndex = 0;
                        if (_roomsBooked > unit.availableRooms) {
                          _roomsBooked = unit.availableRooms;
                        }
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.border,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  unit.roomName,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: unit.bookingAcceptance == 'instant'
                                      ? const Color(0xFFE8F5E9)
                                      : const Color(0xFFFFF3E0),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  unit.bookingAcceptance == 'instant' ? 'Instant' : 'Request',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: unit.bookingAcceptance == 'instant'
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFFE65100),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Max ${unit.maxGuests} guests • ${unit.availableRooms} available${unit.roomSize.isNotEmpty ? ' • ${unit.roomSize} ${unit.roomSizeUnit}' : ''}',
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                          if (unit.amenities.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: unit.amenities.take(5).map((a) => Chip(
                                label: Text(a, style: const TextStyle(fontSize: 11)),
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                              )).toList(),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '₹${unit.nightlyRate.toStringAsFixed(0)} / night',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                              if (isSelected)
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline),
                                      onPressed: _roomsBooked > 1
                                          ? () => setState(() => _roomsBooked--)
                                          : null,
                                    ),
                                    Text('$_roomsBooked', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline),
                                      onPressed: _roomsBooked < unit.availableRooms
                                          ? () => setState(() => _roomsBooked++)
                                          : null,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '₹${totalWithTaxes.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    Text(
                      '$_roomsBooked room(s) • ${selectedUnit.nights} night(s) incl. taxes',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final selectedUnits = [
                        {
                          'unitId': selectedUnit.unitId,
                          'roomsBooked': _roomsBooked,
                          'occupancyGuests': selectedPlan?.guests ?? selectedUnit.maxGuests,
                        }
                      ];
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StayGuestDetailsScreen(
                            propertyId: widget.propertyId,
                            propertyTitle: avail.title,
                            propertyAddress: widget.propertyAddress,
                            checkInIso: widget.checkInIso,
                            checkOutIso: widget.checkOutIso,
                            roomsCount: _roomsBooked,
                            adultsCount: widget.adultsCount,
                            childrenCount: widget.childrenCount,
                            hasPets: widget.hasPets,
                            selectedUnits: selectedUnits,
                            roomTitle: selectedUnit.roomName,
                            pricePerNight: nightlyRate,
                            ratePlan: selectedPlan?.label ?? 'Standard Rate',
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Continue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
