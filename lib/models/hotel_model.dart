import 'package:flutter/material.dart';

class HotelRoom {
  final String id;
  final String title;
  final String priceFormatted;
  final double pricePerNight;
  final String specs;
  final String amenities;
  final String image;
  final IconData icon;

  const HotelRoom({
    required this.id,
    required this.title,
    required this.priceFormatted,
    required this.pricePerNight,
    required this.specs,
    required this.amenities,
    required this.image,
    this.icon = Icons.bedroom_parent_rounded,
  });

  factory HotelRoom.fromJson(Map<String, dynamic> json) {
    return HotelRoom(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? json['name']?.toString() ?? 'Deluxe Room',
      priceFormatted: json['priceFormatted']?.toString() ?? '₹ ${(json['pricePerNight'] ?? 2500)}/-',
      pricePerNight: (json['pricePerNight'] as num?)?.toDouble() ?? (json['price'] as num?)?.toDouble() ?? 2500.0,
      specs: json['specs']?.toString() ?? '2 guests • 1 King bed',
      amenities: json['amenities']?.toString() ?? 'Wi-Fi • AC • TV',
      image: json['image']?.toString() ?? 'assets/images/image 27.png',
      icon: Icons.bedroom_parent_rounded,
    );
  }
}

class HotelSpecs {
  final String guests;
  final String kids;
  final String beds;
  final String baths;

  const HotelSpecs({
    required this.guests,
    required this.kids,
    required this.beds,
    required this.baths,
  });

  factory HotelSpecs.fromJson(Map<String, dynamic> json) {
    return HotelSpecs(
      guests: json['guests']?.toString() ?? '2 Guests',
      kids: json['kids']?.toString() ?? '1 Kid',
      beds: json['beds']?.toString() ?? '1 Bed',
      baths: json['baths']?.toString() ?? '1 Bathroom',
    );
  }
}

class Hotel {
  final String id;
  final String title;
  final String type;
  final String location;
  final String city;
  final String state;
  final double rating;
  final int reviewCount;
  final double basePrice;
  final String image;
  final String description;
  final HotelSpecs specs;
  final List<String> amenities;
  final List<HotelRoom> rooms;
  final String? distanceFormatted;
  final double? distanceKm;

  // Additional metadata for updated customer flow
  final String? _customReviewTag;
  final String? _customDistanceText;
  final List<String>? _customImages;
  final double? _customTaxesAndCharges;
  final double? _customTotalCalculatedPrice;
  final int? _customBedsCount;
  final int? _customLivingRoomsCount;
  final int? _customBedroomsCount;
  final int? _customNightsCount;
  final int? _customGuestsCount;
  final bool? _customFreeCancellation;
  final bool? _customNoPrepayment;
  final bool? _customFreeBreakfast;
  final bool? _customHasSwimmingPool;

  const Hotel({
    required this.id,
    String? title,
    String? name,
    this.type = 'Hotel',
    String? location,
    String? address,
    this.city = '',
    this.state = '',
    this.rating = 4.5,
    int? reviewCount,
    int? totalReviews,
    double? basePrice,
    double? pricePerNight,
    String? image,
    String? imageUrl,
    this.description = '',
    this.specs = const HotelSpecs(guests: '2 Guests', kids: '1 Kid', beds: '1 Bed', baths: '1 Bathroom'),
    this.amenities = const ['Wi-Fi', 'AC', 'TV', 'Parking'],
    this.rooms = const [],
    this.distanceFormatted,
    this.distanceKm,
    String? distanceText,
    String? reviewTag,
    List<String>? images,
    double? taxesAndCharges,
    double? totalCalculatedPrice,
    int? bedsCount,
    int? livingRoomsCount,
    int? bedroomsCount,
    int? nightsCount,
    int? guestsCount,
    bool? freeCancellation,
    bool? noPrepayment,
    bool? freeBreakfast,
    bool? hasSwimmingPool,
  })  : title = title ?? name ?? 'Hotel',
        location = location ?? address ?? '',
        reviewCount = reviewCount ?? totalReviews ?? 100,
        basePrice = basePrice ?? pricePerNight ?? totalCalculatedPrice ?? 3000.0,
        image = image ?? imageUrl ?? 'assets/images/sample_property_1.png',
        _customReviewTag = reviewTag,
        _customDistanceText = distanceText,
        _customImages = images,
        _customTaxesAndCharges = taxesAndCharges,
        _customTotalCalculatedPrice = totalCalculatedPrice,
        _customBedsCount = bedsCount,
        _customLivingRoomsCount = livingRoomsCount,
        _customBedroomsCount = bedroomsCount,
        _customNightsCount = nightsCount,
        _customGuestsCount = guestsCount,
        _customFreeCancellation = freeCancellation,
        _customNoPrepayment = noPrepayment,
        _customFreeBreakfast = freeBreakfast,
        _customHasSwimmingPool = hasSwimmingPool;

  // Compatibility getters for updated customer screens
  String get name => title;
  String get imageUrl => image;
  String get address => location;
  int get totalReviews => reviewCount;
  String get reviewTag => _customReviewTag ?? (rating >= 4.8 ? 'Exceptional' : (rating >= 4.5 ? 'Very good' : 'Good'));
  String get distanceText => _customDistanceText ?? distanceFormatted ?? (distanceKm != null ? '${distanceKm!.toStringAsFixed(1)} Km Away' : '3.5 Km Away');
  List<String> get images => _customImages ?? (image.isNotEmpty ? [image] : const ['assets/images/sample_property_1.png']);
  double get pricePerNight => basePrice;
  double get taxesAndCharges => _customTaxesAndCharges ?? (basePrice * 0.12).roundToDouble();
  double get totalCalculatedPrice => _customTotalCalculatedPrice ?? (basePrice * (nightsCount > 0 ? nightsCount : 4) + taxesAndCharges);
  int get bedsCount => _customBedsCount ?? (int.tryParse(specs.beds.split(' ').first) ?? 4);
  int get livingRoomsCount => _customLivingRoomsCount ?? 1;
  int get bedroomsCount => _customBedroomsCount ?? (int.tryParse(specs.baths.split(' ').first) ?? 4);
  int get nightsCount => _customNightsCount ?? 4;
  int get guestsCount => _customGuestsCount ?? 3;
  bool get freeCancellation => _customFreeCancellation ?? true;
  bool get noPrepayment => _customNoPrepayment ?? true;
  bool get freeBreakfast => _customFreeBreakfast ?? amenities.any((a) => a.toLowerCase().contains('breakfast'));
  bool get hasSwimmingPool => _customHasSwimmingPool ?? amenities.any((a) => a.toLowerCase().contains('pool'));

  factory Hotel.fromJson(Map<String, dynamic> json) {
    // Parse distance fields if provided
    String? formattedDist = json['distanceFormatted']?.toString();
    double? distKm = (json['distanceKm'] as num?)?.toDouble() ??
        (json['distance'] as num?)?.toDouble();

    if (formattedDist == null && distKm != null) {
      if (distKm < 1.0) {
        formattedDist = '${(distKm * 1000).toInt()} m away';
      } else {
        formattedDist = '${distKm.toStringAsFixed(1)} km away';
      }
    }

    // Extract price from varied backend schemas
    final parsedPrice = (json['basePrice'] as num?)?.toDouble() ??
        (json['price'] as num?)?.toDouble() ??
        (json['pricePerNight'] as num?)?.toDouble() ??
        (json['startingPrice'] as num?)?.toDouble() ??
        3000.0;

    return Hotel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? json['propertyId']?.toString() ?? '',
      title: json['title']?.toString() ?? json['name']?.toString() ?? json['propertyName']?.toString() ?? 'Hotel',
      type: json['type']?.toString() ?? json['propertyType']?.toString() ?? 'Hotel',
      location: json['location']?.toString() ?? json['address']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? (json['reviewsCount'] as num?)?.toInt() ?? 100,
      basePrice: parsedPrice,
      image: json['image']?.toString() ?? (json['images'] is List && (json['images'] as List).isNotEmpty ? json['images'][0].toString() : 'assets/images/image 27.png'),
      description: json['description']?.toString() ?? '',
      specs: json['specs'] is Map<String, dynamic>
          ? HotelSpecs.fromJson(json['specs'] as Map<String, dynamic>)
          : const HotelSpecs(guests: '2 Guests', kids: '1 Kid', beds: '1 Bed', baths: '1 Bathroom'),
      amenities: json['amenities'] is List
          ? (json['amenities'] as List).map((e) => e.toString()).toList()
          : const ['Wi-Fi', 'AC', 'TV', 'Parking'],
      rooms: json['rooms'] is List
          ? (json['rooms'] as List).map((r) => HotelRoom.fromJson(r as Map<String, dynamic>)).toList()
          : const [],
      distanceFormatted: formattedDist,
      distanceKm: distKm,
    );
  }
}
