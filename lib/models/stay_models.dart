class StaySearchCriteria {
  final String destination;
  final String checkIn;
  final String checkOut;
  final int nights;
  final int rooms;
  final int adults;
  final int children;
  final bool travellingWithPets;
  final String summaryText;

  StaySearchCriteria({
    required this.destination,
    required this.checkIn,
    required this.checkOut,
    required this.nights,
    required this.rooms,
    required this.adults,
    required this.children,
    required this.travellingWithPets,
    required this.summaryText,
  });

  factory StaySearchCriteria.fromJson(Map<String, dynamic> json) {
    return StaySearchCriteria(
      destination: (json['destination'] ?? '').toString(),
      checkIn: (json['checkIn'] ?? '').toString(),
      checkOut: (json['checkOut'] ?? '').toString(),
      nights: (json['nights'] as num?)?.toInt() ?? 1,
      rooms: (json['rooms'] as num?)?.toInt() ?? 1,
      adults: (json['adults'] as num?)?.toInt() ?? 2,
      children: (json['children'] as num?)?.toInt() ?? 0,
      travellingWithPets: json['travellingWithPets'] == true,
      summaryText: (json['summaryText'] ?? '').toString(),
    );
  }
}

class StayPropertyCard {
  final String id;
  final String propertyId;
  final String title;
  final String type;
  final String location;
  final String city;
  final String country;
  final double? latitude;
  final double? longitude;
  final String image;
  final List<String> photos;
  final double rating;
  final int reviewsCount;
  final String ratingLabel;
  final String ratingSummaryText;
  final List<String> badges;
  final int nights;
  final int rooms;
  final int guests;
  final String priceForNightsText;
  final double basePrice;
  final double taxesAndCharges;
  final double totalPrice;
  final String priceDisplayText;
  final double? distanceKm;
  final String distanceText;
  final int totalAvailableRooms;
  final bool isAvailable;
  bool isWishlisted;

  StayPropertyCard({
    required this.id,
    required this.propertyId,
    required this.title,
    required this.type,
    required this.location,
    required this.city,
    required this.country,
    this.latitude,
    this.longitude,
    required this.image,
    required this.photos,
    required this.rating,
    required this.reviewsCount,
    required this.ratingLabel,
    required this.ratingSummaryText,
    required this.badges,
    required this.nights,
    required this.rooms,
    required this.guests,
    required this.priceForNightsText,
    required this.basePrice,
    required this.taxesAndCharges,
    required this.totalPrice,
    required this.priceDisplayText,
    this.distanceKm,
    required this.distanceText,
    required this.totalAvailableRooms,
    required this.isAvailable,
    required this.isWishlisted,
  });

  factory StayPropertyCard.fromJson(Map<String, dynamic> json) {
    final photosList = (json['photos'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    final img = (json['image'] ?? (photosList.isNotEmpty ? photosList.first : '')).toString();
    return StayPropertyCard(
      id: (json['_id'] ?? json['propertyId'] ?? '').toString(),
      propertyId: (json['propertyId'] ?? json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      country: (json['country'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      image: img,
      photos: photosList,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
      ratingLabel: (json['ratingLabel'] ?? '').toString(),
      ratingSummaryText: (json['ratingSummaryText'] ?? '').toString(),
      badges: (json['badges'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      nights: (json['nights'] as num?)?.toInt() ?? 1,
      rooms: (json['rooms'] as num?)?.toInt() ?? 1,
      guests: (json['guests'] as num?)?.toInt() ?? 1,
      priceForNightsText: (json['priceForNightsText'] ?? '').toString(),
      basePrice: (json['basePrice'] as num?)?.toDouble() ?? 0.0,
      taxesAndCharges: (json['taxesAndCharges'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      priceDisplayText: (json['priceDisplayText'] ?? '').toString(),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      distanceText: (json['distanceText'] ?? '').toString(),
      totalAvailableRooms: (json['totalAvailableRooms'] as num?)?.toInt() ?? 0,
      isAvailable: json['isAvailable'] != false,
      isWishlisted: json['isWishlisted'] == true,
    );
  }
}

class StaySearchResponse {
  final StaySearchCriteria? searchCriteria;
  final int count;
  final List<StayPropertyCard> properties;
  final List<StayPropertyCard> recommendedProperties;

  StaySearchResponse({
    this.searchCriteria,
    required this.count,
    required this.properties,
    required this.recommendedProperties,
  });

  factory StaySearchResponse.fromJson(Map<String, dynamic> json) {
    final props = (json['properties'] as List<dynamic>?)
            ?.map((e) => StayPropertyCard.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        [];
    final recs = (json['recommendedProperties'] as List<dynamic>?)
            ?.map((e) => StayPropertyCard.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        [];
    return StaySearchResponse(
      searchCriteria: json['searchCriteria'] is Map
          ? StaySearchCriteria.fromJson(Map<String, dynamic>.from(json['searchCriteria'] as Map))
          : null,
      count: (json['count'] as num?)?.toInt() ?? props.length,
      properties: props,
      recommendedProperties: recs,
    );
  }
}

class PropertyAmenity {
  final String label;
  final String provisionType;
  final double extraCharge;

  PropertyAmenity({
    required this.label,
    required this.provisionType,
    required this.extraCharge,
  });

  factory PropertyAmenity.fromJson(Map<String, dynamic> json) {
    return PropertyAmenity(
      label: (json['label'] ?? '').toString(),
      provisionType: (json['provisionType'] ?? 'Included').toString(),
      extraCharge: (json['extraCharge'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PropertyReview {
  final String guestName;
  final double rating;
  final String comment;
  final String createdAt;

  PropertyReview({
    required this.guestName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory PropertyReview.fromJson(Map<String, dynamic> json) {
    return PropertyReview(
      guestName: (json['guestName'] ?? 'Guest').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      comment: (json['comment'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class PropertyFaq {
  final String question;
  final String answer;

  PropertyFaq({required this.question, required this.answer});

  factory PropertyFaq.fromJson(Map<String, dynamic> json) {
    return PropertyFaq(
      question: (json['question'] ?? '').toString(),
      answer: (json['answer'] ?? '').toString(),
    );
  }
}

class PropertyDetailsModel {
  final String propertyId;
  final String title;
  final String type;
  final String address;
  final String coverImage;
  final List<String> photos;
  final int totalPhotosCount;
  final int nights;
  final double basePrice;
  final double taxesAndCharges;
  final double totalPrice;
  final String priceDisplayText;
  final String about;
  final List<PropertyAmenity> popularAmenities;
  final double overallRating;
  final int totalReviews;
  final String ratingLabel;
  final Map<String, double> ratingCategories;
  final List<PropertyReview> reviews;
  final List<PropertyFaq> faqs;
  final double? latitude;
  final double? longitude;
  final String approximateNote;
  final String cancellationPolicy;
  final String checkInFrom;
  final String checkOutUntil;
  final bool allowsChildren;
  final String petPolicyAllowed;
  final String petPolicyCharges;
  final double petFeeAmount;
  final bool isSmokingAllowed;
  final String safetySecurity;

  PropertyDetailsModel({
    required this.propertyId,
    required this.title,
    required this.type,
    required this.address,
    required this.coverImage,
    required this.photos,
    required this.totalPhotosCount,
    required this.nights,
    required this.basePrice,
    required this.taxesAndCharges,
    required this.totalPrice,
    required this.priceDisplayText,
    required this.about,
    required this.popularAmenities,
    required this.overallRating,
    required this.totalReviews,
    required this.ratingLabel,
    required this.ratingCategories,
    required this.reviews,
    required this.faqs,
    this.latitude,
    this.longitude,
    required this.approximateNote,
    required this.cancellationPolicy,
    required this.checkInFrom,
    required this.checkOutUntil,
    required this.allowsChildren,
    required this.petPolicyAllowed,
    required this.petPolicyCharges,
    required this.petFeeAmount,
    required this.isSmokingAllowed,
    required this.safetySecurity,
  });

  factory PropertyDetailsModel.fromJson(Map<String, dynamic> details) {
    final gallery = details['gallery'] is Map ? Map<String, dynamic>.from(details['gallery'] as Map) : <String, dynamic>{};
    final photos = (gallery['photos'] as List<dynamic>?)?.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() ?? [];
    final cover = (gallery['coverImage'] ?? (photos.isNotEmpty ? photos.first : '')).toString();
    final stayPreview = details['stayPreview'] is Map ? Map<String, dynamic>.from(details['stayPreview'] as Map) : <String, dynamic>{};
    final reviewsSummary = details['reviewsSummary'] is Map ? Map<String, dynamic>.from(details['reviewsSummary'] as Map) : <String, dynamic>{};
    final rawCats = reviewsSummary['categories'] is Map ? Map<String, dynamic>.from(reviewsSummary['categories'] as Map) : <String, dynamic>{};
    final cats = <String, double>{};
    rawCats.forEach((k, v) {
      if (v is num) cats[k] = v.toDouble();
    });
    final loc = details['location'] is Map ? Map<String, dynamic>.from(details['location'] as Map) : <String, dynamic>{};
    final policies = details['policies'] is Map ? Map<String, dynamic>.from(details['policies'] as Map) : <String, dynamic>{};
    final rules = policies['propertyRules'] is Map ? Map<String, dynamic>.from(policies['propertyRules'] as Map) : <String, dynamic>{};
    final pet = rules['petPolicy'] is Map ? Map<String, dynamic>.from(rules['petPolicy'] as Map) : <String, dynamic>{};

    return PropertyDetailsModel(
      propertyId: (details['propertyId'] ?? '').toString(),
      title: (details['title'] ?? '').toString(),
      type: (details['type'] ?? '').toString(),
      address: (details['address'] ?? '').toString(),
      coverImage: cover,
      photos: photos,
      totalPhotosCount: (gallery['totalPhotosCount'] as num?)?.toInt() ?? photos.length,
      nights: (stayPreview['nights'] as num?)?.toInt() ?? 1,
      basePrice: (stayPreview['basePrice'] as num?)?.toDouble() ?? 0.0,
      taxesAndCharges: (stayPreview['taxesAndCharges'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (stayPreview['totalPrice'] as num?)?.toDouble() ?? 0.0,
      priceDisplayText: (stayPreview['priceDisplayText'] ?? '').toString(),
      about: (details['about'] ?? '').toString(),
      popularAmenities: (details['popularAmenities'] as List<dynamic>?)
              ?.map((e) => PropertyAmenity.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
      overallRating: (reviewsSummary['overallRating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: (reviewsSummary['totalReviews'] as num?)?.toInt() ?? 0,
      ratingLabel: (reviewsSummary['ratingLabel'] ?? '').toString(),
      ratingCategories: cats,
      reviews: (reviewsSummary['reviews'] as List<dynamic>?)
              ?.map((e) => PropertyReview.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
      faqs: (details['faqs'] as List<dynamic>?)
              ?.map((e) => PropertyFaq.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
      latitude: (loc['latitude'] as num?)?.toDouble(),
      longitude: (loc['longitude'] as num?)?.toDouble(),
      approximateNote: (loc['approximateNote'] ?? '').toString(),
      cancellationPolicy: (policies['cancellationPolicy'] ?? '').toString(),
      checkInFrom: (rules['checkInFrom'] ?? details['checkInTime'] ?? '').toString(),
      checkOutUntil: (rules['checkOutUntil'] ?? details['checkOutTime'] ?? '').toString(),
      allowsChildren: rules['allowsChildren'] != false,
      petPolicyAllowed: (pet['allowed'] ?? '').toString(),
      petPolicyCharges: (pet['charges'] ?? '').toString(),
      petFeeAmount: (pet['feeAmount'] as num?)?.toDouble() ?? 0.0,
      isSmokingAllowed: rules['isSmokingAllowed'] == true,
      safetySecurity: (policies['safetySecurity'] ?? '').toString(),
    );
  }
}

class OccupancyPlan {
  final int guests;
  final String label;
  final double nightlyRate;
  final double nightsTotal;
  final double taxesAndCharges;
  final double totalWithTaxes;
  final bool freeCancellation;
  final String refundableText;
  final String paymentModeText;

  OccupancyPlan({
    required this.guests,
    required this.label,
    required this.nightlyRate,
    required this.nightsTotal,
    required this.taxesAndCharges,
    required this.totalWithTaxes,
    required this.freeCancellation,
    required this.refundableText,
    required this.paymentModeText,
  });

  factory OccupancyPlan.fromJson(Map<String, dynamic> json) {
    return OccupancyPlan(
      guests: (json['guests'] as num?)?.toInt() ?? 1,
      label: (json['label'] ?? '').toString(),
      nightlyRate: (json['nightlyRate'] as num?)?.toDouble() ?? 0.0,
      nightsTotal: (json['nightsTotal'] as num?)?.toDouble() ?? 0.0,
      taxesAndCharges: (json['taxesAndCharges'] as num?)?.toDouble() ?? 0.0,
      totalWithTaxes: (json['totalWithTaxes'] as num?)?.toDouble() ?? 0.0,
      freeCancellation: json['freeCancellation'] == true,
      refundableText: (json['refundableText'] ?? '').toString(),
      paymentModeText: (json['paymentModeText'] ?? '').toString(),
    );
  }
}

class AvailabilityUnit {
  final String unitId;
  final String unitType;
  final String roomName;
  final String bookingAcceptance;
  final int totalRooms;
  final int bookedRooms;
  final int availableRooms;
  final bool isBlocked;
  final int maxGuests;
  final String roomSize;
  final String roomSizeUnit;
  final bool isSmokingAllowed;
  final List<String> amenities;
  final List<String> photos;
  final String image;
  final String cancellationPolicy;
  final int nights;
  final double nightlyRate;
  final double nightsTotal;
  final double taxesAndCharges;
  final double totalWithTaxes;
  final List<OccupancyPlan> occupancyPlans;

  AvailabilityUnit({
    required this.unitId,
    required this.unitType,
    required this.roomName,
    required this.bookingAcceptance,
    required this.totalRooms,
    required this.bookedRooms,
    required this.availableRooms,
    required this.isBlocked,
    required this.maxGuests,
    required this.roomSize,
    required this.roomSizeUnit,
    required this.isSmokingAllowed,
    required this.amenities,
    required this.photos,
    required this.image,
    required this.cancellationPolicy,
    required this.nights,
    required this.nightlyRate,
    required this.nightsTotal,
    required this.taxesAndCharges,
    required this.totalWithTaxes,
    required this.occupancyPlans,
  });

  factory AvailabilityUnit.fromJson(Map<String, dynamic> json) {
    final ra = json['roomAmenities'] is Map ? Map<String, dynamic>.from(json['roomAmenities'] as Map) : <String, dynamic>{};
    final allAmenities = <String>[
      ...(ra['general'] as List<dynamic>? ?? []).map((e) => e.toString()),
      ...(ra['outdoorViews'] as List<dynamic>? ?? []).map((e) => e.toString()),
      ...(ra['foodDrink'] as List<dynamic>? ?? []).map((e) => e.toString()),
    ];
    final photosList = (json['photos'] as List<dynamic>?)?.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() ?? [];
    final img = (json['image'] ?? (photosList.isNotEmpty ? photosList.first : '')).toString();
    return AvailabilityUnit(
      unitId: (json['unitId'] ?? '').toString(),
      unitType: (json['unitType'] ?? '').toString(),
      roomName: (json['roomName'] ?? json['unitType'] ?? '').toString(),
      bookingAcceptance: (json['bookingAcceptance'] ?? 'instant').toString(),
      totalRooms: (json['totalRooms'] as num?)?.toInt() ?? 0,
      bookedRooms: (json['bookedRooms'] as num?)?.toInt() ?? 0,
      availableRooms: (json['availableRooms'] as num?)?.toInt() ?? 0,
      isBlocked: json['isBlocked'] == true,
      maxGuests: (json['maxGuests'] as num?)?.toInt() ?? 2,
      roomSize: (json['roomSize'] ?? '').toString(),
      roomSizeUnit: (json['roomSizeUnit'] ?? '').toString(),
      isSmokingAllowed: json['isSmokingAllowed'] == true,
      amenities: allAmenities,
      photos: photosList,
      image: img,
      cancellationPolicy: (json['cancellationPolicy'] ?? '').toString(),
      nights: (json['nights'] as num?)?.toInt() ?? 1,
      nightlyRate: (json['nightlyRate'] as num?)?.toDouble() ?? 0.0,
      nightsTotal: (json['nightsTotal'] as num?)?.toDouble() ?? 0.0,
      taxesAndCharges: (json['taxesAndCharges'] as num?)?.toDouble() ?? 0.0,
      totalWithTaxes: (json['totalWithTaxes'] as num?)?.toDouble() ?? 0.0,
      occupancyPlans: (json['occupancyPlans'] as List<dynamic>?)
              ?.map((e) => OccupancyPlan.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
    );
  }
}

class RecommendedPackage {
  final String title;
  final String subtitle;
  final String summaryText;
  final int totalRooms;
  final int nights;
  final List<Map<String, dynamic>> selectedUnits;
  final bool freeCancellation;
  final String cancellationText;
  final String paymentText;
  final double baseTotal;
  final double taxesAndCharges;
  final double totalAmount;
  final String totalPriceText;

  RecommendedPackage({
    required this.title,
    required this.subtitle,
    required this.summaryText,
    required this.totalRooms,
    required this.nights,
    required this.selectedUnits,
    required this.freeCancellation,
    required this.cancellationText,
    required this.paymentText,
    required this.baseTotal,
    required this.taxesAndCharges,
    required this.totalAmount,
    required this.totalPriceText,
  });

  factory RecommendedPackage.fromJson(Map<String, dynamic> json) {
    return RecommendedPackage(
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      summaryText: (json['summaryText'] ?? '').toString(),
      totalRooms: (json['totalRooms'] as num?)?.toInt() ?? 1,
      nights: (json['nights'] as num?)?.toInt() ?? 1,
      selectedUnits: (json['selectedUnits'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
      freeCancellation: json['freeCancellation'] == true,
      cancellationText: (json['cancellationText'] ?? '').toString(),
      paymentText: (json['paymentText'] ?? '').toString(),
      baseTotal: (json['baseTotal'] as num?)?.toDouble() ?? 0.0,
      taxesAndCharges: (json['taxesAndCharges'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      totalPriceText: (json['totalPriceText'] ?? '').toString(),
    );
  }
}

class PropertyAvailabilityResponse {
  final String propertyId;
  final String title;
  final String headerTitle;
  final RecommendedPackage? recommendedPackage;
  final List<AvailabilityUnit> units;

  PropertyAvailabilityResponse({
    required this.propertyId,
    required this.title,
    required this.headerTitle,
    this.recommendedPackage,
    required this.units,
  });

  factory PropertyAvailabilityResponse.fromJson(Map<String, dynamic> json) {
    return PropertyAvailabilityResponse(
      propertyId: (json['propertyId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      headerTitle: (json['headerTitle'] ?? '').toString(),
      recommendedPackage: json['recommendedPackage'] is Map
          ? RecommendedPackage.fromJson(Map<String, dynamic>.from(json['recommendedPackage'] as Map))
          : null,
      units: (json['units'] as List<dynamic>?)
              ?.map((e) => AvailabilityUnit.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
    );
  }
}

class StayCalculationResult {
  final int nights;
  final int rooms;
  final double roomPriceTotal;
  final double taxPercent;
  final double taxAmount;
  final double taxesAndCharges;
  final double subtotal;
  final double discountAmount;
  final double totalAmount;
  final double advancePercentage;
  final double advanceAmount;
  final double remainingAmount;
  final String? couponMessage;

  StayCalculationResult({
    required this.nights,
    required this.rooms,
    required this.roomPriceTotal,
    required this.taxPercent,
    required this.taxAmount,
    required this.taxesAndCharges,
    required this.subtotal,
    required this.discountAmount,
    required this.totalAmount,
    required this.advancePercentage,
    required this.advanceAmount,
    required this.remainingAmount,
    this.couponMessage,
  });

  factory StayCalculationResult.fromJson(Map<String, dynamic> json) {
    return StayCalculationResult(
      nights: (json['nights'] as num?)?.toInt() ?? 1,
      rooms: (json['rooms'] as num?)?.toInt() ?? 1,
      roomPriceTotal: (json['roomPriceTotal'] as num?)?.toDouble() ?? 0.0,
      taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (json['taxAmount'] as num?)?.toDouble() ?? 0.0,
      taxesAndCharges: (json['taxesAndCharges'] as num?)?.toDouble() ?? 0.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      advancePercentage: (json['advancePercentage'] as num?)?.toDouble() ?? 0.0,
      advanceAmount: (json['advanceAmount'] as num?)?.toDouble() ?? 0.0,
      remainingAmount: (json['remainingAmount'] as num?)?.toDouble() ?? 0.0,
      couponMessage: json['couponMessage']?.toString(),
    );
  }
}

class SavedGuestDetails {
  final String fullName;
  final String lastName;
  final String email;
  final String phone;
  final String pincode;
  final String city;
  final String country;

  SavedGuestDetails({
    required this.fullName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.pincode,
    required this.city,
    required this.country,
  });

  factory SavedGuestDetails.fromJson(Map<String, dynamic> json) {
    return SavedGuestDetails(
      fullName: (json['fullName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      pincode: (json['pincode'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      country: (json['country'] ?? 'India').toString(),
    );
  }
}

class StayBookingResult {
  final String bookingId;
  final String confirmId;
  final String status;
  final String bookingApprovalStatus;
  final String checkInOtp;
  final double totalAmount;
  final double advanceAmount;
  final double remainingAmount;
  final double taxAmount;
  final String message;

  StayBookingResult({
    required this.bookingId,
    required this.confirmId,
    required this.status,
    required this.bookingApprovalStatus,
    required this.checkInOtp,
    required this.totalAmount,
    required this.advanceAmount,
    required this.remainingAmount,
    required this.taxAmount,
    required this.message,
  });

  factory StayBookingResult.fromJson(Map<String, dynamic> json) {
    final booking = json['booking'] is Map ? Map<String, dynamic>.from(json['booking'] as Map) : json;
    return StayBookingResult(
      bookingId: (booking['bookingId'] ?? json['bookingId'] ?? '').toString(),
      confirmId: (booking['confirmId'] ?? '').toString(),
      status: (booking['status'] ?? 'confirmed').toString(),
      bookingApprovalStatus: (booking['bookingApprovalStatus'] ?? 'approved').toString(),
      checkInOtp: (booking['checkInOtp'] ?? booking['boardingPin'] ?? '').toString(),
      totalAmount: (booking['totalAmount'] ?? booking['amount'] as num?)?.toDouble() ?? 0.0,
      advanceAmount: (booking['advanceAmount'] as num?)?.toDouble() ?? 0.0,
      remainingAmount: (booking['remainingAmount'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (booking['taxAmount'] as num?)?.toDouble() ?? 0.0,
      message: (json['message'] ?? 'Booking Confirmed!').toString(),
    );
  }
}
