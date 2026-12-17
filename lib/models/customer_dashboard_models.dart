import '../services/api_service.dart';

String _resolveDashboardImage(dynamic raw) {
  final s = (raw ?? '').toString().trim();
  if (s.isEmpty) return '';
  if (s.startsWith('http://') ||
      s.startsWith('https://') ||
      s.startsWith('assets/')) {
    return s;
  }
  final base = ApiService.serverBaseUrl.replaceAll(RegExp(r'/+$'), '');
  final path = s.startsWith('/') ? s : '/$s';
  return '$base$path';
}

String _firstResolvedImage(Map<String, dynamic> json) {
  for (final key in ['image', 'coverImage', 'thumbnail']) {
    final resolved = _resolveDashboardImage(json[key]);
    if (resolved.isNotEmpty) return resolved;
  }
  for (final listKey in ['images', 'photos']) {
    final list = json[listKey];
    if (list is List) {
      for (final item in list) {
        final raw = item is Map ? (item['url'] ?? item['path'] ?? item['src']) : item;
        final resolved = _resolveDashboardImage(raw);
        if (resolved.isNotEmpty) return resolved;
      }
    }
  }
  return '';
}

class DashboardCardItem {
  final String id;
  final String propertyId;
  final String itemType;
  final String title;
  final String type;
  final String listingPurpose;
  final String city;
  final String state;
  final String location;
  final String image;
  final double pricePerNight;
  final String priceFormatted;
  final double rating;
  final int reviewsCount;
  final String distanceText;
  bool isWishlisted;

  DashboardCardItem({
    required this.id,
    required this.propertyId,
    required this.itemType,
    required this.title,
    required this.type,
    required this.listingPurpose,
    required this.city,
    required this.state,
    required this.location,
    required this.image,
    required this.pricePerNight,
    required this.priceFormatted,
    required this.rating,
    required this.reviewsCount,
    required this.distanceText,
    required this.isWishlisted,
  });

  factory DashboardCardItem.fromJson(Map<String, dynamic> json) {
    final img = _firstResolvedImage(json);
    return DashboardCardItem(
      id: (json['id'] ?? json['_id'] ?? json['propertyId'] ?? '').toString(),
      propertyId: (json['propertyId'] ?? json['heritageId'] ?? json['id'] ?? json['_id'] ?? '').toString(),
      itemType: (json['itemType'] ?? 'property').toString(),
      title: (json['title'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      listingPurpose: (json['listingPurpose'] ?? 'stay').toString(),
      city: (json['city'] ?? '').toString(),
      state: (json['state'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      image: img,
      pricePerNight: (json['pricePerNight'] ?? json['basePrice'] as num?)?.toDouble() ?? 0.0,
      priceFormatted: (json['priceFormatted'] ?? json['priceDisplayText'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
      distanceText: (json['distanceText'] ?? '').toString(),
      isWishlisted: json['isWishlisted'] == true,
    );
  }
}

class DashboardCityItem {
  final String city;
  final String state;
  final String image;

  DashboardCityItem({required this.city, required this.state, required this.image});

  factory DashboardCityItem.fromJson(Map<String, dynamic> json) {
    return DashboardCityItem(
      city: (json['city'] ?? json['name'] ?? '').toString(),
      state: (json['state'] ?? '').toString(),
      image: _resolveDashboardImage(json['image']),
    );
  }
}

class DashboardReviewItem {
  final String reviewerName;
  final String reviewerCity;
  final double rating;
  final String comment;
  final String targetTitle;
  final String targetImage;
  final String targetLocation;

  DashboardReviewItem({
    required this.reviewerName,
    required this.reviewerCity,
    required this.rating,
    required this.comment,
    required this.targetTitle,
    required this.targetImage,
    required this.targetLocation,
  });

  factory DashboardReviewItem.fromJson(Map<String, dynamic> json) {
    return DashboardReviewItem(
      reviewerName: (json['reviewerName'] ?? json['guestName'] ?? 'Guest').toString(),
      reviewerCity: (json['reviewerCity'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      comment: (json['comment'] ?? '').toString(),
      targetTitle: (json['targetTitle'] ?? '').toString(),
      targetImage: _resolveDashboardImage(json['targetImage']),
      targetLocation: (json['targetLocation'] ?? '').toString(),
    );
  }
}

class CustomerDashboardResponse {
  final List<DashboardCardItem> recentSearches;
  final List<DashboardCityItem> recentCities;
  final List<DashboardCardItem> hotels;
  final List<DashboardCardItem> resorts;
  final List<DashboardCardItem> banquetHalls;
  final List<DashboardCardItem> farmStays;
  final List<DashboardCardItem> heritagePlaces;
  final List<DashboardReviewItem> reviews;

  CustomerDashboardResponse({
    required this.recentSearches,
    required this.recentCities,
    required this.hotels,
    required this.resorts,
    required this.banquetHalls,
    required this.farmStays,
    required this.heritagePlaces,
    required this.reviews,
  });

  factory CustomerDashboardResponse.fromJson(Map<String, dynamic> json) {
    List<DashboardCardItem> parseCards(dynamic list) {
      if (list is! List) return [];
      return list
          .whereType<Map>()
          .map((e) => DashboardCardItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    final cities = (json['recentCities'] as List<dynamic>?)
            ?.whereType<Map>()
            .map((e) => DashboardCityItem.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];

    final revs = (json['reviews'] as List<dynamic>?)
            ?.whereType<Map>()
            .map((e) => DashboardReviewItem.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];

    return CustomerDashboardResponse(
      recentSearches: parseCards(json['recentSearches']),
      recentCities: cities,
      hotels: parseCards(json['hotels']),
      resorts: parseCards(json['resorts']),
      banquetHalls: parseCards(json['banquetHalls']),
      farmStays: parseCards(json['farmStays']),
      heritagePlaces: parseCards(json['heritagePlaces']),
      reviews: revs,
    );
  }
}
