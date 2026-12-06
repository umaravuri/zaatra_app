import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay/stay_filters.dart';
import '../../../widgets/custom_button.dart';

/// Property type labels shown in the UI mapped to the value sent as the
/// `propertyType` query param. The backend value strings are NOT yet
/// confirmed; keep them in this one place.
const Map<String, String> kStayPropertyTypes = {
  'Hotels': 'Hotel',
  'Villas': 'Villa',
  'Houses': 'House',
  'Farm house': 'Farm Stay',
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

  late RangeValues _price;
  String? _type;
  late Set<String> _facilities;
  late double _rating;
  late bool _noPrepayment;
  late bool _freeCancellation;
  late bool _breakfast;

  final List<Map<String, dynamic>> _types = [
    {'title': 'Hotels', 'icon': Icons.apartment_rounded},
    {'title': 'Villas', 'icon': Icons.villa_rounded},
    {'title': 'Houses', 'icon': Icons.home_rounded},
    {'title': 'Farm house', 'icon': Icons.nature_people_rounded},
  ];

  // label -> facility keyword matched client-side against card.facilities
  final Map<String, String> _amenities = const {
    'Free Wi-Fi': 'wifi',
    'Parking': 'parking',
    'Swimming Pool': 'pool',
    'Ac Conditioner': 'ac',
  };
  final List<double> _ratings = const [3, 4, 4.5];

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
    _rating = f.minRating;
    _noPrepayment = f.noPrepayment;
    _freeCancellation = f.freeCancellation;
    _breakfast = f.breakfastIncluded;
  }

  void _apply() {
    Navigator.pop(
      context,
      StayFilters(
        propertyType: _type,
        minPrice: _price.start > _priceMin ? _price.start : 0,
        maxPrice: _price.end < _priceMax ? _price.end : 0,
        minRating: _rating,
        freeCancellation: _freeCancellation,
        noPrepayment: _noPrepayment,
        breakfastIncluded: _breakfast,
        facilities: _facilities,
        sortBy: widget.initial.sortBy,
      ),
    );
  }

  void _reset() => setState(() {
        _price = const RangeValues(_priceMin, _priceMax);
        _type = null;
        _facilities = {};
        _rating = 0;
        _noPrepayment = false;
        _freeCancellation = false;
        _breakfast = false;
      });

  Widget _heading(String t) => Text(
        t,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
      );

  Widget _switch(String title, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
        title: Text(title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        value: value,
        activeColor: AppColors.primary,
        onChanged: onChanged,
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
                        Row(
                          children: List.generate(_types.length, (index) {
                            final type = _types[index];
                            final typeValue = kStayPropertyTypes[type['title']];
                            final isSelected = _type != null && _type == typeValue;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _type = isSelected ? null : typeValue),
                                child: Container(
                                  margin: EdgeInsets.only(right: index < _types.length - 1 ? 10 : 0),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3EDF7),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected ? AppColors.primary : Colors.transparent,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(type['icon'] as IconData, color: AppColors.primary, size: 26),
                                      const SizedBox(height: 8),
                                      Text(
                                        type['title'] as String,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                            fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 28),
                        _heading('Amenities'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 20,
                          runSpacing: 10,
                          children: _amenities.entries.map((e) {
                            return SizedBox(
                              width: (MediaQuery.of(context).size.width - 60) / 2,
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: _facilities.contains(e.value),
                                    activeColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                    onChanged: (val) => setState(() {
                                      if (val ?? false) {
                                        _facilities.add(e.value);
                                      } else {
                                        _facilities.remove(e.value);
                                      }
                                    }),
                                  ),
                                  Expanded(
                                    child: Text(
                                      e.key,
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
                        const SizedBox(height: 14),
                        Row(
                          children: List.generate(_ratings.length, (index) {
                            final isSelected = _rating == _ratings[index];
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _rating = isSelected ? 0 : _ratings[index]),
                                child: Container(
                                  margin: EdgeInsets.only(right: index < _ratings.length - 1 ? 12 : 0),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected ? AppColors.primary : AppColors.border,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Center(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${_ratings[index]}',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.star_rounded, color: Color(0xFFFFB800), size: 18),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 24),
                        _switch('Free Breakfast', _breakfast, (v) => setState(() => _breakfast = v)),
                        _switch('No Prepayment', _noPrepayment, (v) => setState(() => _noPrepayment = v)),
                        _switch('Free Cancellations', _freeCancellation, (v) => setState(() => _freeCancellation = v)),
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
