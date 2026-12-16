import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay/stay_filters.dart';
import '../../../../services/host_api_service.dart';
import '../../../widgets/custom_button.dart';

/// Property type labels shown in the UI mapped to the value sent as the
/// `propertyType` query param.
const Map<String, String> kStayPropertyTypes = {
  'Hotels': 'Hotel',
  'Villas': 'Villa',
  'Flats': 'Flats',
  'Rooms': 'Room',
  'Apartments': 'Apartments',
  'Farm Stay': 'Farm stay',
  'Resorts': 'Resort',
  'Guest Houses': 'Guest house',
};

class StayFiltersScreen extends StatefulWidget {
  final StayFilters initial;
  const StayFiltersScreen({Key? key, this.initial = const StayFilters()}) : super(key: key);

  @override
  State<StayFiltersScreen> createState() => _StayFiltersScreenState();
}

class _StayFiltersScreenState extends State<StayFiltersScreen> {
  static const double _priceMin = 0;
  static const double _priceMax = 20000;
  static const double _ratingMin = 1.0;
  static const double _ratingMax = 5.0;

  static const List<String> _fallbackAmenities = [
    'Free Wi-Fi',
    'Parking',
    'Swimming Pool',
    'AC',
  ];

  late RangeValues _price;
  String? _type;
  late Set<String> _facilities;
  late RangeValues _ratingRange;

  List<String> _amenitiesList = List<String>.from(_fallbackAmenities);
  bool _loadingAmenities = true;

  final List<Map<String, dynamic>> _types = const [
    {'title': 'Hotels', 'icon': Icons.apartment_rounded},
    {'title': 'Villas', 'icon': Icons.villa_rounded},
    {'title': 'Flats', 'icon': Icons.grid_view_rounded},
    {'title': 'Rooms', 'icon': Icons.bed_rounded},
    {'title': 'Apartments', 'icon': Icons.location_city_rounded},
    {'title': 'Farm Stay', 'icon': Icons.cottage_rounded},
    {'title': 'Resorts', 'icon': Icons.beach_access_rounded},
    {'title': 'Guest Houses', 'icon': Icons.home_work_rounded},
  ];

  @override
  void initState() {
    super.initState();
    final f = widget.initial;
    _price = RangeValues(
      f.minPrice.clamp(_priceMin, _priceMax).toDouble(),
      f.maxPrice > 0 ? f.maxPrice.clamp(_priceMin, _priceMax).toDouble() : _priceMax,
    );
    _type = f.propertyType;
    _facilities = {...f.facilities};
    final startRating = f.minRating >= _ratingMin ? f.minRating.clamp(_ratingMin, _ratingMax).toDouble() : _ratingMin;
    final endRating =
        (f.maxRating > 0 && f.maxRating <= _ratingMax) ? f.maxRating.clamp(startRating, _ratingMax).toDouble() : _ratingMax;
    _ratingRange = RangeValues(startRating, endRating);
    _loadAmenities();
  }

  Future<void> _loadAmenities() async {
    final res = await HostApiService.getPropertyFacilities(listingPurpose: 'stay');
    if (!mounted) return;
    final raw = res['facilities'];
    if (res['success'] == true && raw is List && raw.isNotEmpty) {
      final labels = raw
          .map((item) => item is Map ? (item['label'] ?? item['name'] ?? '').toString().trim() : item.toString().trim())
          .where((label) => label.isNotEmpty)
          .toSet()
          .toList();
      if (labels.isNotEmpty) {
        setState(() {
          _amenitiesList = labels;
          _loadingAmenities = false;
        });
        return;
      }
    }
    setState(() => _loadingAmenities = false);
  }

  void _apply() {
    Navigator.pop(
      context,
      StayFilters(
        propertyType: _type,
        minPrice: _price.start > _priceMin ? _price.start : 0,
        maxPrice: _price.end < _priceMax ? _price.end : 0,
        minRating: _ratingRange.start > _ratingMin ? _ratingRange.start : 0,
        maxRating: _ratingRange.end < _ratingMax ? _ratingRange.end : 0,
        facilities: _facilities,
        sortBy: widget.initial.sortBy,
      ),
    );
  }

  void _reset() => setState(() {
        _price = const RangeValues(_priceMin, _priceMax);
        _type = null;
        _facilities = {};
        _ratingRange = const RangeValues(_ratingMin, _ratingMax);
      });

  Widget _heading(String t) => Text(
        t,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Filters',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _reset,
            child: const Text('Reset', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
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
            Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _heading('Price Range'),
                        const SizedBox(height: 12),
                        SliderTheme(
                          data: SliderThemeData(
                            activeTrackColor: AppColors.primary,
                            inactiveTrackColor: const Color(0xFFE8DEF8),
                            thumbColor: AppColors.primary,
                            overlayColor: AppColors.primary.withValues(alpha: 0.1),
                          ),
                          child: RangeSlider(
                            values: _price,
                            min: _priceMin,
                            max: _priceMax,
                            divisions: 40,
                            onChanged: (val) => setState(() => _price = val),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('₹ ${_price.start.round()}',
                                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                            Text(
                              _price.end >= _priceMax ? '₹ ${_priceMax.round()}+' : '₹ ${_price.end.round()}',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        _heading('Property Type'),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _types.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final type = _types[index];
                              final typeValue = kStayPropertyTypes[type['title']];
                              final isSelected = _type != null && _type == typeValue;
                              return GestureDetector(
                                onTap: () => setState(() => _type = isSelected ? null : typeValue),
                                child: Container(
                                  width: 92,
                                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3EDF7),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected ? AppColors.primary : Colors.transparent,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(type['icon'] as IconData, color: AppColors.primary, size: 26),
                                      const SizedBox(height: 8),
                                      Text(
                                        type['title'] as String,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 28),
                        _heading('Amenities'),
                        const SizedBox(height: 12),
                        if (_loadingAmenities)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          )
                        else
                          Wrap(
                            spacing: 20,
                            runSpacing: 6,
                            children: _amenitiesList.map((label) {
                              return SizedBox(
                                width: (MediaQuery.of(context).size.width - 60) / 2,
                                child: Row(
                                  children: [
                                    Checkbox(
                                      value: _facilities.contains(label),
                                      activeColor: AppColors.primary,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                      onChanged: (val) => setState(() {
                                        if (val ?? false) {
                                          _facilities.add(label);
                                        } else {
                                          _facilities.remove(label);
                                        }
                                      }),
                                    ),
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: const TextStyle(
                                            fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        const SizedBox(height: 28),
                        _heading('Ratings'),
                        const SizedBox(height: 8),
                        SliderTheme(
                          data: SliderThemeData(
                            activeTrackColor: AppColors.primary,
                            inactiveTrackColor: const Color(0xFFE8DEF8),
                            thumbColor: AppColors.primary,
                            overlayColor: AppColors.primary.withValues(alpha: 0.1),
                          ),
                          child: RangeSlider(
                            values: _ratingRange,
                            min: _ratingMin,
                            max: _ratingMax,
                            divisions: 8,
                            onChanged: (val) => setState(() => _ratingRange = val),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _ratingRange.start.toStringAsFixed(1),
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 16),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _ratingRange.end.toStringAsFixed(1),
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 16),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: CustomButton(
                    text: 'Apply Filters',
                    onPressed: _apply,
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
