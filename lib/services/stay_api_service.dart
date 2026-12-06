import '../models/stay_models.dart';
import 'api_service.dart';

class StayApiService {
  static Future<StaySearchResponse> searchProperties({
    required String destination,
    required String checkIn,
    required String checkOut,
    int rooms = 1,
    int adults = 2,
    int children = 0,
    bool pets = false,
    String? sortBy,
    String? propertyType,
    bool? freeCancellation,
    bool? noPrepayment,
    bool? breakfastIncluded,
    double? minRating,
    double? minPrice,
    double? maxPrice,
    double? lat,
    double? lng,
  }) async {
    final params = <String, String>{
      'destination': destination,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'rooms': rooms.toString(),
      'adults': adults.toString(),
      'children': children.toString(),
      'pets': pets.toString(),
    };
    if (sortBy != null && sortBy.isNotEmpty) params['sortBy'] = sortBy;
    if (propertyType != null && propertyType.isNotEmpty && propertyType.toLowerCase() != 'all') {
      params['propertyType'] = propertyType;
    }
    if (freeCancellation == true) params['freeCancellation'] = 'true';
    if (noPrepayment == true) params['noPrepayment'] = 'true';
    if (breakfastIncluded == true) params['breakfastIncluded'] = 'true';
    if (minRating != null && minRating > 0) params['minRating'] = minRating.toString();
    if (minPrice != null && minPrice > 0) params['minPrice'] = minPrice.toString();
    if (maxPrice != null && maxPrice > 0) params['maxPrice'] = maxPrice.toString();
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();

    final query = Uri(queryParameters: params).query;
    final res = await ApiService.get('/properties/search?$query');
    return StaySearchResponse.fromJson(res);
  }

  static Future<bool> toggleWishlist(String propertyId) async {
    final res = await ApiService.post('/properties/wishlist/toggle', {
      'itemId': propertyId,
      'itemType': 'property',
    });
    return res['isWishlisted'] == true || res['wishlisted'] == true;
  }

  static Future<PropertyDetailsModel> getPropertyDetails(
    String propertyId, {
    String? checkIn,
    String? checkOut,
    int? rooms,
    int? adults,
    int? children,
  }) async {
    final params = <String, String>{};
    if (checkIn != null && checkIn.isNotEmpty) params['checkIn'] = checkIn;
    if (checkOut != null && checkOut.isNotEmpty) params['checkOut'] = checkOut;
    if (rooms != null) params['rooms'] = rooms.toString();
    if (adults != null) params['adults'] = adults.toString();
    if (children != null) params['children'] = children.toString();

    final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
    final res = await ApiService.get('/properties/$propertyId$query');
    final details = res['details'] is Map
        ? Map<String, dynamic>.from(res['details'] as Map)
        : Map<String, dynamic>.from(res);
    return PropertyDetailsModel.fromJson(details);
  }

  static Future<Map<String, dynamic>> messageHost(
    String propertyId, {
    required String message,
    required String customerName,
    required String customerPhone,
  }) async {
    return await ApiService.post('/properties/$propertyId/message-host', {
      'message': message,
      'customerName': customerName,
      'customerPhone': customerPhone,
    });
  }

  static Future<PropertyAvailabilityResponse> getPropertyAvailability(
    String propertyId, {
    required String checkIn,
    required String checkOut,
    int rooms = 1,
    int adults = 2,
    int children = 0,
  }) async {
    final query = Uri(queryParameters: {
      'checkIn': checkIn,
      'checkOut': checkOut,
      'rooms': rooms.toString(),
      'adults': adults.toString(),
      'children': children.toString(),
    }).query;
    final res = await ApiService.get('/properties/$propertyId/availability?$query');
    return PropertyAvailabilityResponse.fromJson(res);
  }

  static Future<StayCalculationResult> calculateStay({
    required String propertyId,
    required String checkIn,
    required String checkOut,
    required List<Map<String, dynamic>> selectedUnits,
    String couponCode = '',
  }) async {
    final res = await ApiService.post('/bookings/calculate-stay', {
      'propertyId': propertyId,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'selectedUnits': selectedUnits,
      'couponCode': couponCode,
    });
    final calc = res['calculation'] is Map
        ? Map<String, dynamic>.from(res['calculation'] as Map)
        : Map<String, dynamic>.from(res);
    return StayCalculationResult.fromJson(calc);
  }

  static Future<SavedGuestDetails?> getSavedGuestDetails() async {
    try {
      final res = await ApiService.get('/auth/customer/saved-details');
      if (res['savedDetails'] is Map) {
        return SavedGuestDetails.fromJson(Map<String, dynamic>.from(res['savedDetails'] as Map));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<StayBookingResult> createStayBooking({
    required String propertyId,
    required String checkIn,
    required String checkOut,
    required int adults,
    required int children,
    required int rooms,
    required bool travellingWithPets,
    required List<Map<String, dynamic>> selectedUnits,
    required String fullName,
    required String lastName,
    required String email,
    required String phone,
    required String pincode,
    required String city,
    required String country,
    required String purpose,
    required bool saveForFutureBooking,
    required String paymentMethod,
    String? checkInTime,
    String? couponCode,
  }) async {
    final body = <String, dynamic>{
      'propertyId': propertyId,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'adults': adults,
      'children': children,
      'rooms': rooms,
      'travellingWithPets': travellingWithPets,
      'selectedUnits': selectedUnits,
      'fullName': fullName,
      'lastName': lastName,
      'email': email,
      'phone': phone,
      'pincode': pincode,
      'city': city,
      'country': country,
      'purpose': purpose,
      'saveForFutureBooking': saveForFutureBooking,
      'paymentMethod': paymentMethod,
    };
    if (checkInTime != null && checkInTime.isNotEmpty) body['checkInTime'] = checkInTime;
    if (couponCode != null && couponCode.isNotEmpty) body['couponCode'] = couponCode;

    final res = await ApiService.post('/bookings/stay', body);
    return StayBookingResult.fromJson(res);
  }
}
