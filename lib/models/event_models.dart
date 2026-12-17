// Models for Customer-Side Event Booking Flow (Screens 1–10)
import '../services/api_service.dart';

double _toDouble(dynamic v, [double fallback = 0.0]) {
  if (v == null) return fallback;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? fallback;
}

int _toInt(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

bool _toBool(dynamic v, [bool fallback = false]) {
  if (v == null) return fallback;
  if (v is bool) return v;
  if (v is String) return v.toLowerCase() == 'true';
  return fallback;
}

List<String> _toStringList(dynamic v) {
  if (v is List) return v.map((e) => e.toString()).toList();
  return const [];
}

String _resolveUrl(dynamic v) {
  final raw = (v ?? '').toString().trim();
  if (raw.isEmpty) return '';
  if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
  final base = ApiService.serverBaseUrl.replaceAll(RegExp(r'/+$'), '');
  final path = raw.startsWith('/') ? raw : '/$raw';
  return '$base$path';
}

List<String> _toUrlList(dynamic v) {
  final out = <String>[];
  void addItem(dynamic item) {
    if (item == null) return;
    final raw = item is Map ? (item['url'] ?? item['path'] ?? item['src'] ?? '') : item;
    final resolved = _resolveUrl(raw);
    if (resolved.isNotEmpty && !out.contains(resolved)) {
      out.add(resolved);
    }
  }
  if (v is List) {
    for (final e in v) {
      addItem(e);
    }
  } else if (v is String && v.trim().isNotEmpty) {
    addItem(v);
  }
  return out;
}

List<String> _toAmenitiesList(dynamic v) {
  if (v is! List) return const [];
  final out = <String>[];
  for (final e in v) {
    final text = e is Map
        ? (e['label'] ?? e['facility'] ?? e['name'] ?? '').toString().trim()
        : e.toString().trim();
    if (text.isNotEmpty && !out.contains(text)) {
      out.add(text);
    }
  }
  return out;
}

class EventCoordinates {
  final double lat;
  final double lng;

  const EventCoordinates({required this.lat, required this.lng});

  factory EventCoordinates.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const EventCoordinates(lat: 0, lng: 0);
    return EventCoordinates(
      lat: _toDouble(json['lat'] ?? json['latitude']),
      lng: _toDouble(json['lng'] ?? json['longitude']),
    );
  }
}

// ── Screen 1: Search Meta ──────────────────────────────────────────────────

class EventSearchMeta {
  final List<String> cities;
  final List<String> eventTypes;
  final int maxGuestLimit;

  const EventSearchMeta({
    required this.cities,
    required this.eventTypes,
    required this.maxGuestLimit,
  });

  factory EventSearchMeta.fromJson(Map<String, dynamic> json) {
    return EventSearchMeta(
      cities: _toStringList(json['cities']),
      eventTypes: _toStringList(json['eventTypes']),
      maxGuestLimit: _toInt(json['maxGuestLimit'], 10000),
    );
  }
}

// ── Screen 2: Search Results ───────────────────────────────────────────────

class EventHallSummary {
  final String id;
  final String propertyId;
  final String name;
  final String city;
  final String address;
  final double rating;
  final int reviewCount;
  final int seatingCapacity;
  final int floatingCapacity;
  final List<String> spaces;
  final bool freeCancellation;
  final int advancePercent;
  final List<String> amenitiesPreview;
  final String pricingUnit;
  final double basePrice;
  final double taxesAndCharges;
  final double distanceKm;
  final EventCoordinates coordinates;
  final bool isWishlisted;
  final bool isAvailableOnDate;
  final String thumbnail;

  const EventHallSummary({
    required this.id,
    required this.propertyId,
    required this.name,
    required this.city,
    required this.address,
    required this.rating,
    required this.reviewCount,
    required this.seatingCapacity,
    required this.floatingCapacity,
    required this.spaces,
    required this.freeCancellation,
    required this.advancePercent,
    required this.amenitiesPreview,
    required this.pricingUnit,
    required this.basePrice,
    required this.taxesAndCharges,
    required this.distanceKm,
    required this.coordinates,
    required this.isWishlisted,
    required this.isAvailableOnDate,
    required this.thumbnail,
  });

  factory EventHallSummary.fromJson(Map<String, dynamic> json) {
    return EventHallSummary(
      id: (json['id'] ?? json['propertyId'] ?? '').toString(),
      propertyId: (json['propertyId'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      rating: _toDouble(json['rating']),
      reviewCount: _toInt(json['reviewCount']),
      seatingCapacity: _toInt(json['seatingCapacity']),
      floatingCapacity: _toInt(json['floatingCapacity']),
      spaces: _toStringList(json['spaces']),
      freeCancellation: _toBool(json['freeCancellation']),
      advancePercent: _toInt(json['advancePercent'], 50),
      amenitiesPreview: _toStringList(json['amenitiesPreview']),
      pricingUnit: (json['pricingUnit'] ?? '').toString(),
      basePrice: _toDouble(json['basePrice']),
      taxesAndCharges: _toDouble(json['taxesAndCharges']),
      distanceKm: _toDouble(json['distanceKm']),
      coordinates: EventCoordinates.fromJson(
        json['coordinates'] is Map<String, dynamic>
            ? json['coordinates'] as Map<String, dynamic>
            : null,
      ),
      isWishlisted: _toBool(json['isWishlisted']),
      isAvailableOnDate: _toBool(json['isAvailableOnDate'], true),
      thumbnail: _resolveUrl(json['thumbnail'] ?? json['image']),
    );
  }
}

class EventSearchResponse {
  final String view;
  final int total;
  final int page;
  final int limit;
  final List<EventHallSummary> halls;

  const EventSearchResponse({
    required this.view,
    required this.total,
    required this.page,
    required this.limit,
    required this.halls,
  });

  int get totalPages => limit > 0 ? (total / limit).ceil() : 1;

  factory EventSearchResponse.fromJson(Map<String, dynamic> json) {
    final rawHalls = json['halls'] as List? ?? const [];
    return EventSearchResponse(
      view: (json['view'] ?? 'list').toString(),
      total: _toInt(json['total']),
      page: _toInt(json['page'], 1),
      limit: _toInt(json['limit'], 20),
      halls: rawHalls
          .whereType<Map<String, dynamic>>()
          .map(EventHallSummary.fromJson)
          .toList(),
    );
  }
}

// ── Screen 3: Event Hall Details & Quote ───────────────────────────────────

class EventTimeSlot {
  final int slotIndex;
  final String slotType;
  final String slotName;
  final String startTime;
  final String endTime;
  final String label;
  final bool isAvailable;

  const EventTimeSlot({
    required this.slotIndex,
    required this.slotType,
    required this.slotName,
    required this.startTime,
    required this.endTime,
    required this.label,
    required this.isAvailable,
  });

  /// Normalizes backend/UI slot labels into one of the four backend enum values:
  /// `morning`, `afternoon`, `custom`, or `full_day`.
  static String normalizeSlotType(
    String raw, {
    String slotName = '',
    String startTime = '',
    int slotIndex = 0,
  }) {
    final cleaned = raw.trim().toLowerCase();
    if (cleaned == 'morning' ||
        cleaned == 'afternoon' ||
        cleaned == 'custom' ||
        cleaned == 'full_day') {
      return cleaned;
    }

    final combined = '$cleaned ${slotName.trim().toLowerCase()}';
    if (combined.contains('custom')) return 'custom';
    if (combined.contains('full') || combined.contains('all_day') || combined.contains('all day')) {
      return 'full_day';
    }
    if (combined.contains('morning') || combined.contains('slot 1') || combined.contains('slot_1')) {
      return 'morning';
    }
    if (combined.contains('afternoon') ||
        combined.contains('evening') ||
        combined.contains('night') ||
        combined.contains('slot 2') ||
        combined.contains('slot_2')) {
      return 'afternoon';
    }

    final upperTime = startTime.trim().toUpperCase();
    if (upperTime.contains('AM')) return 'morning';
    if (upperTime.contains('PM')) return 'afternoon';

    return slotIndex <= 1 ? 'morning' : 'afternoon';
  }

  factory EventTimeSlot.fromJson(Map<String, dynamic> json) {
    final slotName = (json['slotName'] ?? '').toString().trim();
    final timeWindow = (json['timeWindow'] ?? json['duration'] ?? '').toString().trim();
    var startTime = (json['startTime'] ?? '').toString().trim();
    var endTime = (json['endTime'] ?? '').toString().trim();
    if (startTime.isEmpty && endTime.isEmpty && timeWindow.contains('-')) {
      final parts = timeWindow.split('-');
      if (parts.length >= 2) {
        startTime = parts[0].trim();
        endTime = parts[1].trim();
      }
    }
    var label = (json['label'] ?? '').toString().trim();
    if (label.isEmpty && timeWindow.isNotEmpty) {
      label = slotName.isNotEmpty ? '$slotName • $timeWindow' : timeWindow;
    }
    final slotIndex = _toInt(json['slotIndex']);
    final normalizedType = normalizeSlotType(
      (json['slotType'] ?? '').toString(),
      slotName: slotName,
      startTime: startTime,
      slotIndex: slotIndex,
    );
    return EventTimeSlot(
      slotIndex: slotIndex,
      slotType: normalizedType,
      slotName: slotName,
      startTime: startTime,
      endTime: endTime,
      label: label,
      isAvailable: _toBool(json['isAvailable'], true),
    );
  }
}

class EventPricingSummary {
  final double hallRent;
  final double vegPlatePrice;
  final int vegPlates;
  final double nonVegPlatePrice;
  final int nonVegPlates;
  final double cateringTotal;
  final bool decorationIncluded;
  final double decorationFee;
  final bool djSoundIncluded;
  final double djSoundFee;
  final int acRoomsCount;
  final int deluxeRoomsCount;
  final double roomsTotal;
  final double subtotal;
  final double taxPercent;
  final double taxesAndCharges;
  final double discountAmount;
  final double grandTotal;
  final int advancePercentage;
  final double advanceAmount;
  final double balanceAtVenueAmount;
  final int guests;
  final String roomInclusionsText;

  const EventPricingSummary({
    required this.hallRent,
    required this.vegPlatePrice,
    required this.vegPlates,
    required this.nonVegPlatePrice,
    required this.nonVegPlates,
    required this.cateringTotal,
    required this.decorationIncluded,
    required this.decorationFee,
    required this.djSoundIncluded,
    required this.djSoundFee,
    required this.acRoomsCount,
    required this.deluxeRoomsCount,
    required this.roomsTotal,
    required this.subtotal,
    required this.taxPercent,
    required this.taxesAndCharges,
    required this.discountAmount,
    required this.grandTotal,
    required this.advancePercentage,
    required this.advanceAmount,
    required this.balanceAtVenueAmount,
    required this.guests,
    required this.roomInclusionsText,
  });

  factory EventPricingSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const EventPricingSummary(
        hallRent: 0,
        vegPlatePrice: 0,
        vegPlates: 0,
        nonVegPlatePrice: 0,
        nonVegPlates: 0,
        cateringTotal: 0,
        decorationIncluded: false,
        decorationFee: 0,
        djSoundIncluded: false,
        djSoundFee: 0,
        acRoomsCount: 0,
        deluxeRoomsCount: 0,
        roomsTotal: 0,
        subtotal: 0,
        taxPercent: 0,
        taxesAndCharges: 0,
        discountAmount: 0,
        grandTotal: 0,
        advancePercentage: 50,
        advanceAmount: 0,
        balanceAtVenueAmount: 0,
        guests: 0,
        roomInclusionsText: '',
      );
    }
    return EventPricingSummary(
      hallRent: _toDouble(json['hallRent']),
      vegPlatePrice: _toDouble(json['vegPlatePrice']),
      vegPlates: _toInt(json['vegPlates']),
      nonVegPlatePrice: _toDouble(json['nonVegPlatePrice']),
      nonVegPlates: _toInt(json['nonVegPlates']),
      cateringTotal: _toDouble(json['cateringTotal']),
      decorationIncluded: _toBool(json['decorationIncluded']),
      decorationFee: _toDouble(json['decorationFee']),
      djSoundIncluded: _toBool(json['djSoundIncluded']),
      djSoundFee: _toDouble(json['djSoundFee']),
      acRoomsCount: _toInt(json['acRoomsCount']),
      deluxeRoomsCount: _toInt(json['deluxeRoomsCount']),
      roomsTotal: _toDouble(json['roomsTotal']),
      subtotal: _toDouble(json['subtotal']),
      taxPercent: _toDouble(json['taxPercent']),
      taxesAndCharges: _toDouble(json['taxesAndCharges']),
      discountAmount: _toDouble(json['discountAmount']),
      grandTotal: _toDouble(json['grandTotal']),
      advancePercentage: _toInt(json['advancePercentage'], 50),
      advanceAmount: _toDouble(json['advanceAmount']),
      balanceAtVenueAmount: _toDouble(json['balanceAtVenueAmount']),
      guests: _toInt(json['guests']),
      roomInclusionsText: (json['roomInclusionsText'] ?? '').toString(),
    );
  }
}

class EventReviewItem {
  final String reviewId;
  final String customerName;
  final String customerAvatar;
  final double rating;
  final String comment;
  final String createdAt;

  const EventReviewItem({
    required this.reviewId,
    required this.customerName,
    required this.customerAvatar,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory EventReviewItem.fromJson(Map<String, dynamic> json) {
    return EventReviewItem(
      reviewId: (json['reviewId'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      customerAvatar: _resolveUrl(json['customerAvatar']),
      rating: _toDouble(json['rating']),
      comment: (json['comment'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class EventReviewsSummary {
  final double overallRating;
  final int totalReviews;
  final Map<String, double> categories;
  final List<EventReviewItem> items;

  const EventReviewsSummary({
    required this.overallRating,
    required this.totalReviews,
    required this.categories,
    required this.items,
  });

  factory EventReviewsSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const EventReviewsSummary(
        overallRating: 0,
        totalReviews: 0,
        categories: {},
        items: [],
      );
    }
    final cats = <String, double>{};
    if (json['categories'] is Map) {
      (json['categories'] as Map).forEach((k, v) {
        cats[k.toString()] = _toDouble(v);
      });
    }
    final rawItems = json['items'] as List? ?? const [];
    return EventReviewsSummary(
      overallRating: _toDouble(json['overallRating']),
      totalReviews: _toInt(json['totalReviews']),
      categories: cats,
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(EventReviewItem.fromJson)
          .toList(),
    );
  }
}

class EventFaqItem {
  final String question;
  final String answer;

  const EventFaqItem({required this.question, required this.answer});

  factory EventFaqItem.fromJson(Map<String, dynamic> json) {
    return EventFaqItem(
      question: (json['question'] ?? '').toString(),
      answer: (json['answer'] ?? '').toString(),
    );
  }
}

class EventDetailModel {
  final String propertyId;
  final String name;
  final String categoryBadge;
  final double rating;
  final int reviewCount;
  final String approximateAddress;
  final String locationNote;
  final EventCoordinates approximateCoordinates;
  final bool isWishlisted;
  final List<String> photos;
  final List<EventTimeSlot> timeSlots;
  final EventPricingSummary pricingSummary;
  final String aboutProperty;
  final List<String> amenities;
  final EventReviewsSummary reviewsSummary;
  final List<EventFaqItem> faqs;
  final Map<String, dynamic> policies;

  const EventDetailModel({
    required this.propertyId,
    required this.name,
    required this.categoryBadge,
    required this.rating,
    required this.reviewCount,
    required this.approximateAddress,
    required this.locationNote,
    required this.approximateCoordinates,
    required this.isWishlisted,
    required this.photos,
    required this.timeSlots,
    required this.pricingSummary,
    required this.aboutProperty,
    required this.amenities,
    required this.reviewsSummary,
    required this.faqs,
    required this.policies,
  });

  factory EventDetailModel.fromJson(Map<String, dynamic> json) {
    final hall = json['hall'] is Map<String, dynamic>
        ? json['hall'] as Map<String, dynamic>
        : json;
    final rawSlots = hall['timeSlots'] as List? ?? const [];
    final rawFaqs = hall['faqs'] as List? ?? const [];
    final galleryMap = hall['gallery'] is Map ? hall['gallery'] as Map : null;
    final resolvedPhotos = <String>[
      ..._toUrlList(hall['photos']),
      ..._toUrlList(hall['images']),
      ..._toUrlList(galleryMap?['photos']),
      ..._toUrlList(hall['coverImage']),
      ..._toUrlList(hall['image']),
      ..._toUrlList(hall['thumbnail']),
    ];
    final uniquePhotos = <String>[];
    for (final p in resolvedPhotos) {
      if (!uniquePhotos.contains(p)) uniquePhotos.add(p);
    }

    final resolvedAmenities = <String>[
      ..._toAmenitiesList(hall['amenities']),
      ..._toAmenitiesList(hall['facilities']),
      ..._toAmenitiesList(hall['popularAmenities']),
      ..._toAmenitiesList(hall['equipmentAmenities']),
    ];
    final uniqueAmenities = <String>[];
    for (final a in resolvedAmenities) {
      if (!uniqueAmenities.contains(a)) uniqueAmenities.add(a);
    }

    final coordsRaw = hall['approximateCoordinates'] ??
        hall['coordinates'] ??
        (hall['location'] is Map ? hall['location'] : null);

    return EventDetailModel(
      propertyId: (hall['propertyId'] ?? json['propertyId'] ?? '').toString(),
      name: (hall['name'] ??
              hall['title'] ??
              json['propertyName'] ??
              json['title'] ??
              '')
          .toString()
          .trim(),
      categoryBadge: (hall['categoryBadge'] ?? hall['type'] ?? '').toString(),
      rating: _toDouble(hall['rating']),
      reviewCount: _toInt(hall['reviewCount'] ?? hall['reviewsCount']),
      approximateAddress: (hall['approximateAddress'] ??
              hall['address'] ??
              (hall['location'] is String ? hall['location'] : null) ??
              hall['city'] ??
              '')
          .toString(),
      locationNote: (hall['locationNote'] ?? '').toString(),
      approximateCoordinates: EventCoordinates.fromJson(
        coordsRaw is Map ? Map<String, dynamic>.from(coordsRaw) : null,
      ),
      isWishlisted: _toBool(hall['isWishlisted']),
      photos: uniquePhotos,
      timeSlots: rawSlots
          .whereType<Map<String, dynamic>>()
          .map(EventTimeSlot.fromJson)
          .toList(),
      pricingSummary: EventPricingSummary.fromJson(
        hall['pricingSummary'] is Map<String, dynamic>
            ? hall['pricingSummary'] as Map<String, dynamic>
            : null,
      ),
      aboutProperty: (hall['aboutProperty'] ??
              hall['description'] ??
              hall['about'] ??
              '')
          .toString()
          .trim(),
      amenities: uniqueAmenities,
      reviewsSummary: EventReviewsSummary.fromJson(
        hall['reviewsSummary'] is Map<String, dynamic>
            ? hall['reviewsSummary'] as Map<String, dynamic>
            : null,
      ),
      faqs: rawFaqs
          .whereType<Map<String, dynamic>>()
          .map(EventFaqItem.fromJson)
          .toList(),
      policies: hall['policies'] is Map<String, dynamic>
          ? hall['policies'] as Map<String, dynamic>
          : const {},
    );
  }
}

class EventQuoteModel {
  final bool slotAvailable;
  final double hallRent;
  final double cateringTotal;
  final double taxesAndCharges;
  final double grandTotal;
  final int advancePercentage;
  final double advanceAmount;
  final double balanceAtVenueAmount;

  const EventQuoteModel({
    required this.slotAvailable,
    required this.hallRent,
    required this.cateringTotal,
    required this.taxesAndCharges,
    required this.grandTotal,
    required this.advancePercentage,
    required this.advanceAmount,
    required this.balanceAtVenueAmount,
  });

  factory EventQuoteModel.fromJson(Map<String, dynamic> json) {
    return EventQuoteModel(
      slotAvailable: _toBool(json['slotAvailable'], true),
      hallRent: _toDouble(json['hallRent']),
      cateringTotal: _toDouble(json['cateringTotal']),
      taxesAndCharges: _toDouble(json['taxesAndCharges']),
      grandTotal: _toDouble(json['grandTotal']),
      advancePercentage: _toInt(json['advancePercentage'], 50),
      advanceAmount: _toDouble(json['advanceAmount']),
      balanceAtVenueAmount: _toDouble(json['balanceAtVenueAmount']),
    );
  }
}

// ── Screen 4: Choose Your Event Venue ──────────────────────────────────────

class EventRatePlan {
  final String eventCombo;
  final double guestPay;
  final double advancePay;

  const EventRatePlan({
    required this.eventCombo,
    required this.guestPay,
    required this.advancePay,
  });

  factory EventRatePlan.fromJson(Map<String, dynamic> json) {
    return EventRatePlan(
      eventCombo: (json['eventCombo'] ?? '').toString(),
      guestPay: _toDouble(json['guestPay']),
      advancePay: _toDouble(json['advancePay']),
    );
  }
}

class EventHallUnit {
  final String unitId;
  final String name;
  final String indoorOutdoor;
  final int seatingCapacity;
  final int floatingCapacity;
  final Map<String, dynamic> dimensions;
  final List<String> features;
  final int acRoomsIncluded;
  final int deluxeRoomsIncluded;
  final String cancellationPolicy;
  final int advancePercent;
  final double baseHallRent;
  final double taxesAndCharges;
  final double advanceAmount;
  final List<EventRatePlan> ratePlans;
  final List<String> photos;
  final bool isAvailable;

  const EventHallUnit({
    required this.unitId,
    required this.name,
    required this.indoorOutdoor,
    required this.seatingCapacity,
    required this.floatingCapacity,
    required this.dimensions,
    required this.features,
    required this.acRoomsIncluded,
    required this.deluxeRoomsIncluded,
    required this.cancellationPolicy,
    required this.advancePercent,
    required this.baseHallRent,
    required this.taxesAndCharges,
    required this.advanceAmount,
    required this.ratePlans,
    required this.photos,
    required this.isAvailable,
  });

  factory EventHallUnit.fromJson(Map<String, dynamic> json) {
    final rooms = json['roomsIncluded'] is Map<String, dynamic>
        ? json['roomsIncluded'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawPlans = json['ratePlans'] as List? ?? const [];
    return EventHallUnit(
      unitId: (json['unitId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      indoorOutdoor: (json['indoorOutdoor'] ?? '').toString(),
      seatingCapacity: _toInt(json['seatingCapacity']),
      floatingCapacity: _toInt(json['floatingCapacity']),
      dimensions: json['dimensions'] is Map<String, dynamic>
          ? json['dimensions'] as Map<String, dynamic>
          : const {},
      features: _toStringList(json['features']),
      acRoomsIncluded: _toInt(rooms['acRooms']),
      deluxeRoomsIncluded: _toInt(rooms['deluxeRooms']),
      cancellationPolicy: (json['cancellationPolicy'] ?? '').toString(),
      advancePercent: _toInt(json['advancePercent'], 50),
      baseHallRent: _toDouble(json['baseHallRent']),
      taxesAndCharges: _toDouble(json['taxesAndCharges']),
      advanceAmount: _toDouble(json['advanceAmount']),
      ratePlans: rawPlans
          .whereType<Map<String, dynamic>>()
          .map(EventRatePlan.fromJson)
          .toList(),
      photos: _toUrlList(json['photos']),
      isAvailable: _toBool(json['isAvailable'], true),
    );
  }
}

class EventAddonInfo {
  final bool available;
  final double fee;
  final String policy;

  const EventAddonInfo({
    required this.available,
    required this.fee,
    required this.policy,
  });

  factory EventAddonInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const EventAddonInfo(available: false, fee: 0, policy: '');
    }
    return EventAddonInfo(
      available: _toBool(json['available']),
      fee: _toDouble(json['fee']),
      policy: (json['policy'] ?? '').toString(),
    );
  }
}

class EventVenuesResponse {
  final String propertyId;
  final String propertyName;
  final String eventDate;
  final String slotType;
  final int guests;
  final EventHallUnit? recommendedHall;
  final List<EventHallUnit> halls;
  final EventAddonInfo decorationAddon;
  final EventAddonInfo djSoundAddon;

  const EventVenuesResponse({
    required this.propertyId,
    required this.propertyName,
    required this.eventDate,
    required this.slotType,
    required this.guests,
    required this.recommendedHall,
    required this.halls,
    required this.decorationAddon,
    required this.djSoundAddon,
  });

  factory EventVenuesResponse.fromJson(Map<String, dynamic> json) {
    final rawHalls = json['halls'] as List? ?? const [];
    final addons = json['addons'] is Map<String, dynamic>
        ? json['addons'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return EventVenuesResponse(
      propertyId: (json['propertyId'] ?? '').toString(),
      propertyName: (json['propertyName'] ?? json['title'] ?? json['name'] ?? '')
          .toString()
          .trim(),
      eventDate: (json['eventDate'] ?? '').toString(),
      slotType: (json['slotType'] ?? '').toString(),
      guests: _toInt(json['guests']),
      recommendedHall: json['recommendedHall'] is Map<String, dynamic>
          ? EventHallUnit.fromJson(
              json['recommendedHall'] as Map<String, dynamic>,
            )
          : null,
      halls: rawHalls
          .whereType<Map<String, dynamic>>()
          .map(EventHallUnit.fromJson)
          .toList(),
      decorationAddon: EventAddonInfo.fromJson(
        addons['decoration'] is Map<String, dynamic>
            ? addons['decoration'] as Map<String, dynamic>
            : null,
      ),
      djSoundAddon: EventAddonInfo.fromJson(
        addons['djSound'] is Map<String, dynamic>
            ? addons['djSound'] as Map<String, dynamic>
            : null,
      ),
    );
  }
}

// ── Screen 6: Booking Details (Pending Host Approval) ──────────────────────

class EventBookingDetailsModel {
  final String bookingId;
  final String approvalStatus;
  final String negotiationStatus;
  final String statusBannerMessage;
  final Map<String, dynamic> property;
  final Map<String, dynamic> eventSummary;
  final double amount;
  final double taxesAndCharges;
  final int advancePercentage;
  final double advanceAmount;
  final double balanceAtVenueAmount;
  final bool canAcceptAndPay;
  final String conversationId;

  const EventBookingDetailsModel({
    required this.bookingId,
    required this.approvalStatus,
    required this.negotiationStatus,
    required this.statusBannerMessage,
    required this.property,
    required this.eventSummary,
    required this.amount,
    required this.taxesAndCharges,
    required this.advancePercentage,
    required this.advanceAmount,
    required this.balanceAtVenueAmount,
    required this.canAcceptAndPay,
    required this.conversationId,
  });

  factory EventBookingDetailsModel.fromJson(
    Map<String, dynamic> json,
    String fallbackBookingId,
  ) {
    return EventBookingDetailsModel(
      bookingId: (json['bookingId'] ?? fallbackBookingId).toString(),
      approvalStatus: (json['approvalStatus'] ?? 'pending_host_approval')
          .toString(),
      negotiationStatus: (json['negotiationStatus'] ?? '').toString(),
      statusBannerMessage: (json['statusBannerMessage'] ?? '').toString(),
      property: json['property'] is Map<String, dynamic>
          ? json['property'] as Map<String, dynamic>
          : const {},
      eventSummary: json['eventSummary'] is Map<String, dynamic>
          ? json['eventSummary'] as Map<String, dynamic>
          : const {},
      amount: _toDouble(json['amount']),
      taxesAndCharges: _toDouble(json['taxesAndCharges']),
      advancePercentage: _toInt(json['advancePercentage'], 50),
      advanceAmount: _toDouble(json['advanceAmount']),
      balanceAtVenueAmount: _toDouble(json['balanceAtVenueAmount']),
      canAcceptAndPay: _toBool(json['canAcceptAndPay']),
      conversationId: (json['conversationId'] ?? '').toString(),
    );
  }
}

// ── Screen 7: Chat & Offer Card ────────────────────────────────────────────

class EventChatMessage {
  final String messageId;
  final String sender;
  final String senderName;
  final String text;
  final String messageType; // 'text' | 'proposal_card' | 'change_request'
  final Map<String, dynamic>? proposalData;
  final String timestamp;
  final String formattedTime;

  const EventChatMessage({
    required this.messageId,
    required this.sender,
    required this.senderName,
    required this.text,
    required this.messageType,
    required this.proposalData,
    required this.timestamp,
    required this.formattedTime,
  });

  factory EventChatMessage.fromJson(Map<String, dynamic> json) {
    return EventChatMessage(
      messageId: (json['messageId'] ?? '').toString(),
      sender: (json['sender'] ?? '').toString(),
      senderName: (json['senderName'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      messageType: (json['messageType'] ?? 'text').toString(),
      proposalData: json['proposalData'] is Map<String, dynamic>
          ? json['proposalData'] as Map<String, dynamic>
          : null,
      timestamp: (json['timestamp'] ?? '').toString(),
      formattedTime: (json['formattedTime'] ?? '').toString(),
    );
  }
}

// ── Screen 9: Coupons, Summary & Payment ───────────────────────────────────

class EventCoupon {
  final String code;
  final String title;
  final String description;
  final String type; // 'percent' | 'flat'
  final double discount;
  final double minBookingAmount;
  final double maxDiscountAmount;
  final String ends;

  const EventCoupon({
    required this.code,
    required this.title,
    required this.description,
    required this.type,
    required this.discount,
    required this.minBookingAmount,
    required this.maxDiscountAmount,
    required this.ends,
  });

  factory EventCoupon.fromJson(Map<String, dynamic> json) {
    return EventCoupon(
      code: (json['code'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      type: (json['type'] ?? 'flat').toString(),
      discount: _toDouble(json['discount']),
      minBookingAmount: _toDouble(json['minBookingAmount']),
      maxDiscountAmount: _toDouble(json['maxDiscountAmount']),
      ends: (json['ends'] ?? '').toString(),
    );
  }
}

class EventSummaryModel {
  final String bookingId;
  final Map<String, dynamic> property;
  final Map<String, dynamic> eventSummary;
  final double subtotal;
  final double taxesAndCharges;
  final String couponCode;
  final double discountAmount;
  final double grandTotal;
  final int payNowPercentage;
  final double payNowAmount;
  final double payAtVenueAmount;
  final bool termsAgreed;

  const EventSummaryModel({
    required this.bookingId,
    required this.property,
    required this.eventSummary,
    required this.subtotal,
    required this.taxesAndCharges,
    required this.couponCode,
    required this.discountAmount,
    required this.grandTotal,
    required this.payNowPercentage,
    required this.payNowAmount,
    required this.payAtVenueAmount,
    required this.termsAgreed,
  });

  factory EventSummaryModel.fromJson(
    Map<String, dynamic> json,
    String fallbackBookingId,
  ) {
    final pricing = json['pricing'] is Map<String, dynamic>
        ? json['pricing'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return EventSummaryModel(
      bookingId: (json['bookingId'] ?? fallbackBookingId).toString(),
      property: json['property'] is Map<String, dynamic>
          ? json['property'] as Map<String, dynamic>
          : const {},
      eventSummary: json['eventSummary'] is Map<String, dynamic>
          ? json['eventSummary'] as Map<String, dynamic>
          : const {},
      subtotal: _toDouble(pricing['subtotal']),
      taxesAndCharges: _toDouble(pricing['taxesAndCharges']),
      couponCode: (pricing['couponCode'] ?? '').toString(),
      discountAmount: _toDouble(pricing['discountAmount']),
      grandTotal: _toDouble(pricing['grandTotal']),
      payNowPercentage: _toInt(pricing['payNowPercentage'], 50),
      payNowAmount: _toDouble(pricing['payNowAmount']),
      payAtVenueAmount: _toDouble(pricing['payAtVenueAmount']),
      termsAgreed: _toBool(json['termsAgreed']),
    );
  }
}

class EventPaymentInitResponse {
  final String bookingId;
  final double advanceAmount;
  final double balanceAtVenueAmount;
  final String razorpayOrderId;
  final int amountPaise;
  final String currency;
  final String key;
  final String name;
  final String description;
  final bool isMock;

  const EventPaymentInitResponse({
    required this.bookingId,
    required this.advanceAmount,
    required this.balanceAtVenueAmount,
    required this.razorpayOrderId,
    required this.amountPaise,
    required this.currency,
    required this.key,
    required this.name,
    required this.description,
    required this.isMock,
  });

  factory EventPaymentInitResponse.fromJson(Map<String, dynamic> json) {
    final order = json['order'] is Map<String, dynamic>
        ? json['order'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return EventPaymentInitResponse(
      bookingId: (json['bookingId'] ?? '').toString(),
      advanceAmount: _toDouble(json['advanceAmount']),
      balanceAtVenueAmount: _toDouble(json['balanceAtVenueAmount']),
      razorpayOrderId: (order['razorpayOrderId'] ?? '').toString(),
      amountPaise: _toInt(order['amount']),
      currency: (order['currency'] ?? 'INR').toString(),
      key: (order['key'] ?? '').toString(),
      name: (order['name'] ?? 'Zaatra Stays & Rides').toString(),
      description: (order['description'] ?? 'Event Booking Advance').toString(),
      isMock: _toBool(order['mock']),
    );
  }
}

// ── Screen 10: Booking Confirmed ───────────────────────────────────────────

class EventConfirmationModel {
  final String bookingId;
  final String confirmId;
  final String status;
  final String venueName;
  final String hallName;
  final String exactAddress;
  final EventCoordinates coordinates;
  final String eventDate;
  final String timeWindow;
  final int guestCount;
  final int advancePercentage;
  final double paidAdvanceAmount;
  final double balanceDueAtVenue;
  final String balanceDueDate;

  const EventConfirmationModel({
    required this.bookingId,
    required this.confirmId,
    required this.status,
    required this.venueName,
    required this.hallName,
    required this.exactAddress,
    required this.coordinates,
    required this.eventDate,
    required this.timeWindow,
    required this.guestCount,
    required this.advancePercentage,
    required this.paidAdvanceAmount,
    required this.balanceDueAtVenue,
    required this.balanceDueDate,
  });

  factory EventConfirmationModel.fromJson(Map<String, dynamic> json) {
    return EventConfirmationModel(
      bookingId: (json['bookingId'] ?? '').toString(),
      confirmId: (json['confirmId'] ?? json['bookingId'] ?? '').toString(),
      status: (json['status'] ?? 'confirmed').toString(),
      venueName: (json['venueName'] ?? '').toString(),
      hallName: (json['hallName'] ?? '').toString(),
      exactAddress: (json['exactAddress'] ?? '').toString(),
      coordinates: EventCoordinates.fromJson(
        json['coordinates'] is Map<String, dynamic>
            ? json['coordinates'] as Map<String, dynamic>
            : null,
      ),
      eventDate: (json['eventDate'] ?? '').toString(),
      timeWindow: (json['timeWindow'] ?? '').toString(),
      guestCount: _toInt(json['guestCount']),
      advancePercentage: _toInt(json['advancePercentage'], 50),
      paidAdvanceAmount: _toDouble(json['paidAdvanceAmount']),
      balanceDueAtVenue: _toDouble(json['balanceDueAtVenue']),
      balanceDueDate: (json['balanceDueDate'] ?? '').toString(),
    );
  }
}
