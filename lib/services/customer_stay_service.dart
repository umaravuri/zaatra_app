import 'package:flutter/foundation.dart';
import '../models/stay/promotion.dart';
import '../models/stay/property_details.dart';
import '../models/stay/property_search_card.dart';
import '../models/stay/saved_guest_details.dart';
import '../models/stay/stay_availability.dart';
import '../models/stay/stay_booking_result.dart';
import '../models/stay/stay_booking_session.dart';
import '../models/stay/stay_event_booking_details.dart';
import '../models/stay/stay_filters.dart';
import '../models/stay/stay_json.dart';
import '../models/stay/stay_quote.dart';
import '../models/stay/stay_search_query.dart';
import 'api_service.dart';

/// Result of a stay API call: either [data] or an error [message].
/// The backend returns `{success:false, message}` for validation/business
/// errors and `{message}` for unhandled ones; both surface as [message].
class StayResult<T> {
  final T? data;
  final String? message;
  final int? statusCode;
  const StayResult.ok(T this.data)
      : message = null,
        statusCode = null;
  const StayResult.fail(this.message, {this.statusCode}) : data = null;
  bool get ok => data != null;
}

/// Customer Stay API calls. Auth (Bearer token + identity headers) is
/// attached by [ApiService]; a missing token is fine on the booking
/// endpoints (they use optional auth).
class CustomerStayService {
  static String _msg(Map<String, dynamic> res, String fallback) =>
      res['message']?.toString() ?? fallback;

  static String _query(Map<String, String> params) => params.entries
      .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
      .join('&');

  /// `GET /properties/search`
  static Future<StayResult<PropertySearchResult>> searchProperties(
    StaySearchQuery query, {
    StayFilters filters = const StayFilters(),
  }) async {
    final params = <String, String>{
      if (query.destination.isNotEmpty) 'destination': query.destination,
      ...query.toDateGuestParams(),
      if (query.travellingWithPets) 'travellingWithPets': 'true',
      if (query.lat != null) 'lat': '${query.lat}',
      if (query.lng != null) 'lng': '${query.lng}',
      ...filters.toQueryParams(),
    };
    final res = await ApiService.get('/properties/search?${_query(params)}');
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not load stays.'), statusCode: res['statusCode'] as int?);
    }
    return StayResult.ok(PropertySearchResult.fromJson(res));
  }

  /// `GET /properties/:id` (propertyId or Mongo _id). Only `details` is used.
  static Future<StayResult<PropertyDetails>> getPropertyDetails(String id) async {
    final res = await ApiService.get('/properties/${Uri.encodeComponent(id)}');
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not load this property.'), statusCode: res['statusCode'] as int?);
    }
    final details = res['details'];
    if (details is! Map) {
      return const StayResult.fail('Property details were not returned by the server.');
    }
    try {
      return StayResult.ok(PropertyDetails.fromJson(Map<String, dynamic>.from(details)));
    } catch (e, st) {
      debugPrint('getPropertyDetails parse error: $e\n$st\nkeys: ${details.keys}');
      return StayResult.fail('Could not read this property ($e).');
    }
  }

  /// `GET /properties/:id/availability`
  static Future<StayResult<StayAvailability>> getAvailability(
    String id,
    StaySearchQuery query,
  ) async {
    final res = await ApiService.get(
        '/properties/${Uri.encodeComponent(id)}/availability?${_query(query.toDateGuestParams())}');
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not load rooms.'), statusCode: res['statusCode'] as int?);
    }
    return StayResult.ok(StayAvailability.fromJson(res));
  }

  /// `POST /bookings/calculate-stay`. An invalid coupon still returns 200;
  /// read [StayQuote.couponMessage].
  static Future<StayResult<StayQuote>> calculateStay(StayBookingSession session) async {
    final res = await ApiService.post('/bookings/calculate-stay', session.toCalculateBody());
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not calculate the price.'), statusCode: res['statusCode'] as int?);
    }
    return StayResult.ok(StayQuote.fromResponse(res));
  }

  /// `GET /promotions`, filtered to active coupons for stays.
  static Future<StayResult<List<Promotion>>> getStayCoupons() async {
    final res = await ApiService.get('/promotions');
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not load coupons.'), statusCode: res['statusCode'] as int?);
    }
    final coupons = StayJson.maps(res['coupons']).map(Promotion.fromJson).where((p) => p.isForStays).toList();
    return StayResult.ok(coupons);
  }

  /// `GET /auth/customer/saved-details`. 404 means no matching user.
  static Future<StayResult<SavedGuestDetails>> getSavedDetails() async {
    final res = await ApiService.get('/auth/customer/saved-details');
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not load saved details.'), statusCode: res['statusCode'] as int?);
    }
    final raw = res['savedDetails'];
    if (raw is! Map) {
      return const StayResult.fail('Saved details were not returned by the server.');
    }
    return StayResult.ok(SavedGuestDetails.fromJson(Map<String, dynamic>.from(raw)));
  }

  /// `POST /bookings/stay`, pay at property.
  static Future<StayResult<StayBookingResult>> createStayBooking(StayBookingSession session) async {
    final res = await ApiService.post('/bookings/stay', session.toBookingBody());
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not create the booking.'), statusCode: res['statusCode'] as int?);
    }
    return StayResult.ok(StayBookingResult.fromJson(res));
  }

  /// `POST /properties/wishlist/toggle`. Returns true when the call succeeded.
  static Future<bool> toggleWishlist(String propertyId) async {
    final res = await ApiService.post('/properties/wishlist/toggle', {
      'itemId': propertyId,
      'itemType': 'property',
    });
    return res['success'] == true;
  }

  /// `GET /properties/wishlist`: ids plus the full property items.
  static Future<StayResult<WishlistResult>> getWishlist() async {
    final res = await ApiService.get('/properties/wishlist');
    if (res['success'] != true) {
      return StayResult.fail(_msg(res, 'Could not load your wishlist.'), statusCode: res['statusCode'] as int?);
    }
    final items = StayJson.map(res['items']);
    return StayResult.ok(WishlistResult(
      ids: StayJson.strings(res['wishlistIds']),
      properties: StayJson.maps(items['properties']).map(PropertySearchCard.fromJson).toList(),
    ));
  }

  // =========================================================================
  // STAY NEGOTIATION, REQUEST CHANGE, COUPONS & SUMMARY APIs
  // =========================================================================

  /// Screen 1: `GET /api/bookings/:id/stay-details` (pre-booking SLA / negotiation).
  static Future<Map<String, dynamic>> getStayDetails(String bookingId) async {
    return ApiService.get('/bookings/${Uri.encodeComponent(bookingId.trim())}/stay-details');
  }

  /// Canonical post-booking details for both Stay and Event: `GET /api/bookings/:id/details`.
  static Future<StayResult<StayEventBookingDetails>> getBookingDetails(
    String bookingId,
  ) async {
    final res = await ApiService.get(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/details',
    );
    if (res['success'] != true || res['booking'] is! Map) {
      return StayResult.fail(
        _msg(res, 'Could not load booking details.'),
        statusCode: res['statusCode'] as int?,
      );
    }
    return StayResult.ok(
      StayEventBookingDetails.fromJson(
        Map<String, dynamic>.from(res['booking'] as Map),
      ),
    );
  }

  /// `GET /api/bookings/:bookingId/cancellation-preview` (Stay, Event & Ride).
  static Future<Map<String, dynamic>> getCancellationPreview(String bookingId) async {
    return ApiService.get(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/cancellation-preview',
    );
  }

  /// `POST /api/bookings/:bookingId/cancel` (Stay, Event & Ride).
  static Future<Map<String, dynamic>> cancelBooking(
    String bookingId, {
    String reason = '',
  }) async {
    return ApiService.post(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/cancel',
      {if (reason.trim().isNotEmpty) 'reason': reason.trim()},
    );
  }

  /// Screen 2A: `GET /api/bookings/:id/host-chat`
  static Future<Map<String, dynamic>> getHostChat(String bookingId) async {
    return ApiService.get('/bookings/${Uri.encodeComponent(bookingId.trim())}/host-chat');
  }

  /// Screen 2B: `POST /api/bookings/:id/host-chat/message`
  static Future<Map<String, dynamic>> sendHostChatMessage(
    String bookingId,
    String text, {
    List<dynamic> attachments = const [],
  }) async {
    return ApiService.post(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/host-chat/message',
      {
        'text': text.trim(),
        'attachments': attachments,
      },
    );
  }

  /// Screen 2C: `POST /api/bookings/:id/host-chat/accept-proposal`
  static Future<Map<String, dynamic>> acceptHostProposal(String bookingId) async {
    return ApiService.post(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/host-chat/accept-proposal',
      {},
    );
  }

  /// Screen 3: `POST /api/bookings/:id/request-change`
  static Future<Map<String, dynamic>> requestBookingChange(
    String bookingId,
    Map<String, dynamic> body,
  ) async {
    return ApiService.post(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/request-change',
      body,
    );
  }

  /// Screen 4A: `GET /api/bookings/:id/summary`
  static Future<Map<String, dynamic>> getBookingSummary(String bookingId) async {
    return ApiService.get('/bookings/${Uri.encodeComponent(bookingId.trim())}/summary');
  }

  /// Screen 4B: `GET /api/bookings/coupons`
  static Future<Map<String, dynamic>> getBookingCoupons() async {
    return ApiService.get('/bookings/coupons');
  }

  /// Screen 4C: `POST /api/bookings/:id/apply-coupon`
  static Future<Map<String, dynamic>> applyBookingCoupon(
    String bookingId,
    String couponCode,
  ) async {
    return ApiService.post(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/apply-coupon',
      {'couponCode': couponCode.trim().toUpperCase()},
    );
  }

  /// Screen 4D: `POST /api/bookings/:id/confirm-summary`
  static Future<Map<String, dynamic>> confirmBookingSummary(
    String bookingId, {
    required bool termsAgreed,
  }) async {
    return ApiService.post(
      '/bookings/${Uri.encodeComponent(bookingId.trim())}/confirm-summary',
      {'termsAgreed': termsAgreed},
    );
  }

  /// `GET /properties/:id/units` — returns public units including
  /// `bookingAcceptance` (`"instant"` | `"review_request"`) and `isInstantBooking`.
  static Future<StayResult<List<Map<String, dynamic>>>> getPublicPropertyUnits(
    String propertyId,
  ) async {
    final res = await ApiService.get(
      '/properties/${Uri.encodeComponent(propertyId.trim())}/units',
    );
    if (res['success'] != true) {
      return StayResult.fail(
        _msg(res, 'Could not load property units.'),
        statusCode: res['statusCode'] as int?,
      );
    }
    return StayResult.ok(StayJson.maps(res['units']));
  }
}

class WishlistResult {
  final List<String> ids; // may include non-property ids (e.g. heritage places)
  final List<PropertySearchCard> properties;
  const WishlistResult({this.ids = const [], this.properties = const []});
}
