/// Filters and sort for stay search.
///
/// Server-side (query params): [propertyType], [minPrice], [maxPrice],
/// [minRating], [amenities], [freeCancellation], [noPrepayment],
/// [breakfastIncluded], [sortBy]. Client-side fallback: [maxRating] (upper
/// bound when < 5.0) and [facilities] matched against each card's `facilities`.
class StayFilters {
  final String? propertyType; // null = all
  final double minPrice;
  final double maxPrice;
  final double minRating;
  final double maxRating; // 0 or >= 5.0 means no upper bound
  final bool freeCancellation;
  final bool noPrepayment;
  final bool breakfastIncluded;
  final Set<String> facilities;
  final String sortBy; // price_asc | price_desc | rating_desc | distance_asc

  const StayFilters({
    this.propertyType,
    this.minPrice = 0,
    this.maxPrice = 0,
    this.minRating = 0,
    this.maxRating = 0,
    this.freeCancellation = false,
    this.noPrepayment = false,
    this.breakfastIncluded = false,
    this.facilities = const {},
    this.sortBy = 'price_asc',
  });

  bool get hasActiveFilters =>
      propertyType != null ||
      minPrice > 0 ||
      maxPrice > 0 ||
      minRating > 0 ||
      (maxRating > 0 && maxRating < 5) ||
      freeCancellation ||
      noPrepayment ||
      breakfastIncluded ||
      facilities.isNotEmpty;

  /// Query parameters. Values that mean "off" are omitted (the backend
  /// treats 0 / missing as disabled, and only "true" enables a boolean).
  Map<String, String> toQueryParams() => {
        if (propertyType != null) 'propertyType': propertyType!,
        if (minPrice > 0) 'minPrice': minPrice.round().toString(),
        if (maxPrice > 0) 'maxPrice': maxPrice.round().toString(),
        if (minRating > 0) 'minRating': minRating.toString(),
        if (maxRating > 0 && maxRating < 5) 'maxRating': maxRating.toString(),
        if (facilities.isNotEmpty) 'amenities': facilities.join(','),
        if (freeCancellation) 'freeCancellation': 'true',
        if (noPrepayment) 'noPrepayment': 'true',
        if (breakfastIncluded) 'breakfastIncluded': 'true',
        'sortBy': sortBy,
      };

  StayFilters copyWith({String? sortBy}) => StayFilters(
        propertyType: propertyType,
        minPrice: minPrice,
        maxPrice: maxPrice,
        minRating: minRating,
        maxRating: maxRating,
        freeCancellation: freeCancellation,
        noPrepayment: noPrepayment,
        breakfastIncluded: breakfastIncluded,
        facilities: facilities,
        sortBy: sortBy ?? this.sortBy,
      );
}
