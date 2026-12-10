import '../models/event_models.dart';
import 'api_service.dart';

class EventApiService {
  // Screen 1: Search Meta
  static Future<EventSearchMeta> getSearchMeta() async {
    final res = await ApiService.get('/properties/event-search-meta');
    return EventSearchMeta.fromJson(res);
  }

  // Screen 2: Event Hall Listing
  static Future<EventSearchResponse> searchEvents({
    String? city,
    String? date,
    String? eventType,
    int? guests,
    String? sortBy,
    double? minPrice,
    double? maxPrice,
    List<String>? amenities,
    String? indoorOutdoor,
    double? lat,
    double? lng,
    String view = 'list',
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'view': view,
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (city != null && city.isNotEmpty) params['city'] = city;
    if (date != null && date.isNotEmpty) params['date'] = date;
    if (eventType != null && eventType.isNotEmpty) {
      params['eventType'] = eventType;
    }
    if (guests != null && guests > 0) params['guests'] = guests.toString();
    if (sortBy != null && sortBy.isNotEmpty) params['sortBy'] = sortBy;
    if (minPrice != null && minPrice > 0) {
      params['minPrice'] = minPrice.toInt().toString();
    }
    if (maxPrice != null && maxPrice > 0) {
      params['maxPrice'] = maxPrice.toInt().toString();
    }
    if (amenities != null && amenities.isNotEmpty) {
      params['amenities'] = amenities.join(',');
    }
    if (indoorOutdoor != null && indoorOutdoor.isNotEmpty) {
      params['indoorOutdoor'] = indoorOutdoor;
    }
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();

    final query = Uri(queryParameters: params).query;
    final res = await ApiService.get('/properties/events/search?$query');
    return EventSearchResponse.fromJson(res);
  }

  // Screen 2 & 3: Wishlist Toggle
  static Future<bool> toggleWishlist(String propertyId) async {
    final res = await ApiService.post('/properties/wishlist/toggle', {
      'itemId': propertyId,
      'itemType': 'property',
    });
    return res['isWishlisted'] == true || res['wishlisted'] == true;
  }

  // Screen 3: Event Hall Details
  static Future<EventDetailModel> getEventDetails(
    String propertyId, {
    String? date,
    int? guests,
  }) async {
    final params = <String, String>{};
    if (date != null && date.isNotEmpty) params['date'] = date;
    if (guests != null && guests > 0) params['guests'] = guests.toString();
    final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
    final res = await ApiService.get('/properties/events/$propertyId$query');
    return EventDetailModel.fromJson(res);
  }

  // Screen 3: Real-Time Quote Calculator
  static Future<EventQuoteModel> calculateQuote(
    String propertyId,
    Map<String, dynamic> body,
  ) async {
    final res = await ApiService.post(
      '/properties/events/$propertyId/calculate-quote',
      body,
    );
    return EventQuoteModel.fromJson(res);
  }

  // Screen 3: Pre-Booking Inquiry ("Message Host")
  static Future<Map<String, dynamic>> messageHost(
    String propertyId,
    Map<String, dynamic> body,
  ) async {
    return ApiService.post('/properties/$propertyId/message-host', body);
  }

  // Screen 4: Choose Your Event Venue
  static Future<EventVenuesResponse> getEventVenues(
    String propertyId, {
    String? date,
    String? slotType,
    int? guests,
  }) async {
    final params = <String, String>{};
    if (date != null && date.isNotEmpty) params['date'] = date;
    if (slotType != null && slotType.isNotEmpty) params['slotType'] = slotType;
    if (guests != null && guests > 0) params['guests'] = guests.toString();
    final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
    final res = await ApiService.get(
      '/properties/events/$propertyId/venues$query',
    );
    return EventVenuesResponse.fromJson(res);
  }

  // Screen 5: Create Booking Request
  static Future<Map<String, dynamic>> createEventBooking(
    Map<String, dynamic> body,
  ) async {
    return ApiService.post('/bookings/event', body);
  }

  // Screen 6: Booking Details (Pending Host Approval)
  static Future<EventBookingDetailsModel> getBookingDetails(
    String bookingId,
  ) async {
    final res = await ApiService.get('/bookings/event/$bookingId/details');
    return EventBookingDetailsModel.fromJson(res, bookingId);
  }

  // Screen 7: Chat History
  static Future<List<EventChatMessage>> getChatHistory(String bookingId) async {
    final res = await ApiService.get('/bookings/event/$bookingId/chat');
    final raw = res['messages'] as List? ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(EventChatMessage.fromJson)
        .toList();
  }

  // Screen 7: Send Chat Message
  static Future<Map<String, dynamic>> sendChatMessage(
    String bookingId,
    String message,
  ) async {
    return ApiService.post('/bookings/event/$bookingId/chat/message', {
      'message': message,
    });
  }

  // Screen 7: Accept Offer Card
  static Future<Map<String, dynamic>> acceptChatOffer(
    String bookingId, {
    String? offerMessageId,
  }) async {
    return ApiService.post('/bookings/event/$bookingId/chat/accept-offer', {
      if (offerMessageId != null && offerMessageId.isNotEmpty)
        'offerMessageId': offerMessageId,
    });
  }

  // Screen 8: Request Change
  static Future<Map<String, dynamic>> requestChange(
    String bookingId,
    Map<String, dynamic> body,
  ) async {
    return ApiService.post('/bookings/event/$bookingId/request-change', body);
  }

  // Screen 9: List Coupons
  static Future<List<EventCoupon>> getCoupons() async {
    final res = await ApiService.get('/bookings/event/coupons');
    final raw = res['coupons'] as List? ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(EventCoupon.fromJson)
        .toList();
  }

  // Screen 9: Get Summary
  static Future<EventSummaryModel> getBookingSummary(String bookingId) async {
    final res = await ApiService.get('/bookings/event/$bookingId/summary');
    return EventSummaryModel.fromJson(res, bookingId);
  }

  // Screen 9: Apply Coupon
  static Future<Map<String, dynamic>> applyCoupon(
    String bookingId,
    String couponCode,
  ) async {
    return ApiService.post('/bookings/event/$bookingId/apply-coupon', {
      'couponCode': couponCode,
    });
  }

  // Screen 9: Initiate 50% Advance Payment
  static Future<EventPaymentInitResponse> initiatePayment(
    String bookingId,
  ) async {
    final res = await ApiService.post(
      '/bookings/event/$bookingId/initiate-payment',
      {},
    );
    return EventPaymentInitResponse.fromJson(res);
  }

  // Screen 9: Confirm Booking
  static Future<Map<String, dynamic>> confirmBooking(
    String bookingId,
    Map<String, dynamic> body,
  ) async {
    return ApiService.post('/bookings/event/$bookingId/confirm', body);
  }

  // Screen 10: Booking Confirmed
  static Future<EventConfirmationModel> getConfirmation(
    String bookingId,
  ) async {
    final res = await ApiService.get('/bookings/event/$bookingId/confirmation');
    return EventConfirmationModel.fromJson(res);
  }
}
