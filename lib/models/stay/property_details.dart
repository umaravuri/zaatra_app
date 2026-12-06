import 'stay_json.dart';

/// `details` object of `GET /api/properties/:id`. The raw `property` document
/// is ignored, as the backend recommends.
class PropertyDetails {
  final String propertyId;
  final String title;
  final String? type;
  final String? address;
  final String? city;
  final String? state;
  final String? country;
  final String? coverImage;
  final List<String> photos;
  final int? totalPhotosCount;
  final StayPreview? stayPreview;
  final String? about;
  final List<PopularAmenity> popularAmenities;
  final ReviewsSummary? reviewsSummary;
  final List<Map<String, dynamic>> faqs;
  final double? latitude;
  final double? longitude;
  final String? approximateNote;
  final String? cancellationPolicy;
  final PropertyRules? propertyRules;
  final String? safetySecurity;

  const PropertyDetails({
    required this.propertyId,
    required this.title,
    this.type,
    this.address,
    this.city,
    this.state,
    this.country,
    this.coverImage,
    this.photos = const [],
    this.totalPhotosCount,
    this.stayPreview,
    this.about,
    this.popularAmenities = const [],
    this.reviewsSummary,
    this.faqs = const [],
    this.latitude,
    this.longitude,
    this.approximateNote,
    this.cancellationPolicy,
    this.propertyRules,
    this.safetySecurity,
  });

  factory PropertyDetails.fromJson(Map<String, dynamic> j) {
    final gallery = StayJson.map(j['gallery']);
    final location = StayJson.map(j['location']);
    final policies = StayJson.map(j['policies']);
    return PropertyDetails(
      propertyId: StayJson.str(j['propertyId']) ?? '',
      title: StayJson.str(j['title']) ?? '',
      type: StayJson.str(j['type']),
      address: StayJson.str(j['address']),
      city: StayJson.str(j['city']),
      state: StayJson.str(j['state']),
      country: StayJson.str(j['country']),
      coverImage: StayJson.str(gallery['coverImage']),
      photos: StayJson.strings(gallery['photos']),
      totalPhotosCount: StayJson.integer(gallery['totalPhotosCount']),
      stayPreview: j['stayPreview'] is Map ? StayPreview.fromJson(StayJson.map(j['stayPreview'])) : null,
      about: StayJson.str(j['about']),
      popularAmenities:
          StayJson.maps(j['popularAmenities']).map(PopularAmenity.fromJson).toList(),
      reviewsSummary:
          j['reviewsSummary'] is Map ? ReviewsSummary.fromJson(StayJson.map(j['reviewsSummary'])) : null,
      faqs: StayJson.maps(j['faqs']),
      latitude: StayJson.decimal(location['latitude']),
      longitude: StayJson.decimal(location['longitude']),
      approximateNote: StayJson.str(location['approximateNote']),
      cancellationPolicy: StayJson.str(policies['cancellationPolicy']),
      propertyRules: policies['propertyRules'] is Map
          ? PropertyRules.fromJson(StayJson.map(policies['propertyRules']))
          : null,
      safetySecurity: StayJson.str(policies['safetySecurity']),
    );
  }
}

class StayPreview {
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int? nights;
  final int? rooms;
  final int? adults;
  final int? children;
  final num? basePrice;
  final num? taxesAndCharges;
  final num? totalPrice;
  final String? priceDisplayText;

  const StayPreview({
    this.checkIn,
    this.checkOut,
    this.nights,
    this.rooms,
    this.adults,
    this.children,
    this.basePrice,
    this.taxesAndCharges,
    this.totalPrice,
    this.priceDisplayText,
  });

  factory StayPreview.fromJson(Map<String, dynamic> j) => StayPreview(
        checkIn: StayJson.date(j['checkIn']),
        checkOut: StayJson.date(j['checkOut']),
        nights: StayJson.integer(j['nights']),
        rooms: StayJson.integer(j['rooms']),
        adults: StayJson.integer(j['adults']),
        children: StayJson.integer(j['children']),
        basePrice: StayJson.number(j['basePrice']),
        taxesAndCharges: StayJson.number(j['taxesAndCharges']),
        totalPrice: StayJson.number(j['totalPrice']),
        priceDisplayText: StayJson.str(j['priceDisplayText']),
      );
}

class PopularAmenity {
  final String label;
  final String? provisionType; // Included | Extra Charge | On Request
  final num? extraCharge;

  const PopularAmenity({required this.label, this.provisionType, this.extraCharge});

  factory PopularAmenity.fromJson(Map<String, dynamic> j) => PopularAmenity(
        label: StayJson.str(j['label']) ?? '',
        provisionType: StayJson.str(j['provisionType']),
        extraCharge: StayJson.number(j['extraCharge']),
      );
}

class ReviewsSummary {
  final double? overallRating;
  final int? totalReviews;
  final String? ratingLabel;
  final Map<String, double> categories;
  final List<GuestReview> reviews;

  const ReviewsSummary({
    this.overallRating,
    this.totalReviews,
    this.ratingLabel,
    this.categories = const {},
    this.reviews = const [],
  });

  factory ReviewsSummary.fromJson(Map<String, dynamic> j) {
    final cats = <String, double>{};
    StayJson.map(j['categories']).forEach((k, v) {
      final d = StayJson.decimal(v);
      if (d != null) cats[k] = d;
    });
    return ReviewsSummary(
      overallRating: StayJson.decimal(j['overallRating']),
      totalReviews: StayJson.integer(j['totalReviews']),
      ratingLabel: StayJson.str(j['ratingLabel']),
      categories: cats,
      reviews: StayJson.maps(j['reviews']).map(GuestReview.fromJson).toList(),
    );
  }
}

class GuestReview {
  final String? id;
  final String? guestName;
  final String? guestAvatar;
  final double? rating;
  final String? comment;
  final DateTime? createdAt;

  const GuestReview({
    this.id,
    this.guestName,
    this.guestAvatar,
    this.rating,
    this.comment,
    this.createdAt,
  });

  factory GuestReview.fromJson(Map<String, dynamic> j) => GuestReview(
        id: StayJson.str(j['id']),
        guestName: StayJson.str(j['guestName']),
        guestAvatar: StayJson.str(j['guestAvatar']),
        rating: StayJson.decimal(j['rating']),
        comment: StayJson.str(j['comment']),
        createdAt: StayJson.date(j['createdAt']),
      );
}

class PropertyRules {
  final String? checkInFrom;
  final String? checkOutUntil;
  final bool? allowsChildren;
  final Map<String, dynamic> petPolicy;
  final bool? isSmokingAllowed;
  final String? customRules;

  const PropertyRules({
    this.checkInFrom,
    this.checkOutUntil,
    this.allowsChildren,
    this.petPolicy = const {},
    this.isSmokingAllowed,
    this.customRules,
  });

  factory PropertyRules.fromJson(Map<String, dynamic> j) => PropertyRules(
        checkInFrom: StayJson.str(j['checkInFrom']),
        checkOutUntil: StayJson.str(j['checkOutUntil']),
        allowsChildren: StayJson.boolean(j['allowsChildren']),
        petPolicy: StayJson.map(j['petPolicy']),
        isSmokingAllowed: StayJson.boolean(j['isSmokingAllowed']),
        customRules: StayJson.str(j['customRules']),
      );
}
