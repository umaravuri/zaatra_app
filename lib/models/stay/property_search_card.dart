import 'stay_json.dart';

/// One card of `properties[]` / `recommendedProperties[]` from
/// `GET /api/properties/search`. Fields are exactly those documented by the
/// backend; missing values stay null.
class PropertySearchCard {
  final String? mongoId;
  final String propertyId;
  final String title;
  final String? type;
  final String? location;
  final String? city;
  final String? state;
  final String? country;
  final double? latitude;
  final double? longitude;
  final String? image;
  final List<String> photos;
  final double? rating;
  final int? reviewsCount;
  final String? ratingLabel;
  final String? ratingSummaryText;
  final Map<String, dynamic> specs;
  final List<String> badges;
  final List<String> facilities;
  final bool? servesBreakfast;
  final bool? freeCancellation;
  final Map<String, dynamic> petPolicy;
  final int? nights;
  final int? rooms;
  final int? guests;
  final String? priceForNightsText;
  final num? basePrice;
  final num? taxesAndCharges;
  final num? totalPrice;
  final String? priceDisplayText;
  final double? distanceKm;
  final String? distanceText;
  final int? totalAvailableRooms;
  final bool? isAvailable;
  final bool isWishlisted;

  const PropertySearchCard({
    this.mongoId,
    required this.propertyId,
    required this.title,
    this.type,
    this.location,
    this.city,
    this.state,
    this.country,
    this.latitude,
    this.longitude,
    this.image,
    this.photos = const [],
    this.rating,
    this.reviewsCount,
    this.ratingLabel,
    this.ratingSummaryText,
    this.specs = const {},
    this.badges = const [],
    this.facilities = const [],
    this.servesBreakfast,
    this.freeCancellation,
    this.petPolicy = const {},
    this.nights,
    this.rooms,
    this.guests,
    this.priceForNightsText,
    this.basePrice,
    this.taxesAndCharges,
    this.totalPrice,
    this.priceDisplayText,
    this.distanceKm,
    this.distanceText,
    this.totalAvailableRooms,
    this.isAvailable,
    this.isWishlisted = false,
  });

  factory PropertySearchCard.fromJson(Map<String, dynamic> j) {
    return PropertySearchCard(
      mongoId: StayJson.str(j['_id']),
      propertyId: StayJson.str(j['propertyId']) ?? StayJson.str(j['_id']) ?? '',
      title: StayJson.str(j['title']) ?? '',
      type: StayJson.str(j['type']),
      location: StayJson.str(j['location']),
      city: StayJson.str(j['city']),
      state: StayJson.str(j['state']),
      country: StayJson.str(j['country']),
      latitude: StayJson.decimal(j['latitude']),
      longitude: StayJson.decimal(j['longitude']),
      image: StayJson.str(j['image']),
      photos: StayJson.strings(j['photos']),
      rating: StayJson.decimal(j['rating']),
      reviewsCount: StayJson.integer(j['reviewsCount']),
      ratingLabel: StayJson.str(j['ratingLabel']),
      ratingSummaryText: StayJson.str(j['ratingSummaryText']),
      specs: StayJson.map(j['specs']),
      badges: StayJson.strings(j['badges']),
      facilities: StayJson.strings(j['facilities']),
      servesBreakfast: StayJson.boolean(j['servesBreakfast']),
      freeCancellation: StayJson.boolean(j['freeCancellation']),
      petPolicy: StayJson.map(j['petPolicy']),
      nights: StayJson.integer(j['nights']),
      rooms: StayJson.integer(j['rooms']),
      guests: StayJson.integer(j['guests']),
      priceForNightsText: StayJson.str(j['priceForNightsText']),
      basePrice: StayJson.number(j['basePrice']),
      taxesAndCharges: StayJson.number(j['taxesAndCharges']),
      totalPrice: StayJson.number(j['totalPrice']),
      priceDisplayText: StayJson.str(j['priceDisplayText']),
      distanceKm: StayJson.decimal(j['distanceKm']),
      distanceText: StayJson.str(j['distanceText']),
      totalAvailableRooms: StayJson.integer(j['totalAvailableRooms']),
      isAvailable: StayJson.boolean(j['isAvailable']),
      isWishlisted: StayJson.boolean(j['isWishlisted']) ?? false,
    );
  }

  PropertySearchCard copyWith({bool? isWishlisted}) => PropertySearchCard(
        mongoId: mongoId,
        propertyId: propertyId,
        title: title,
        type: type,
        location: location,
        city: city,
        state: state,
        country: country,
        latitude: latitude,
        longitude: longitude,
        image: image,
        photos: photos,
        rating: rating,
        reviewsCount: reviewsCount,
        ratingLabel: ratingLabel,
        ratingSummaryText: ratingSummaryText,
        specs: specs,
        badges: badges,
        facilities: facilities,
        servesBreakfast: servesBreakfast,
        freeCancellation: freeCancellation,
        petPolicy: petPolicy,
        nights: nights,
        rooms: rooms,
        guests: guests,
        priceForNightsText: priceForNightsText,
        basePrice: basePrice,
        taxesAndCharges: taxesAndCharges,
        totalPrice: totalPrice,
        priceDisplayText: priceDisplayText,
        distanceKm: distanceKm,
        distanceText: distanceText,
        totalAvailableRooms: totalAvailableRooms,
        isAvailable: isAvailable,
        isWishlisted: isWishlisted ?? this.isWishlisted,
      );
}

/// Full result of `GET /api/properties/search`.
class PropertySearchResult {
  final Map<String, dynamic> searchCriteria;
  final int? count;
  final List<PropertySearchCard> properties;
  final List<PropertySearchCard> recommended;

  const PropertySearchResult({
    this.searchCriteria = const {},
    this.count,
    this.properties = const [],
    this.recommended = const [],
  });

  factory PropertySearchResult.fromJson(Map<String, dynamic> j) {
    List<PropertySearchCard> cards(dynamic v) =>
        StayJson.maps(v).map(PropertySearchCard.fromJson).toList();
    return PropertySearchResult(
      searchCriteria: StayJson.map(j['searchCriteria']),
      count: StayJson.integer(j['count']),
      properties: cards(j['properties']),
      recommended: cards(j['recommendedProperties']),
    );
  }
}
