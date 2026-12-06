import 'stay_availability.dart';
import 'stay_json.dart';
import 'stay_quote.dart';
import 'stay_search_query.dart';

/// Guest information entered on "Fill your detail".
class StayGuestInput {
  final String firstName; // sent as customerName
  final String lastName;
  final String email;
  final String phone;
  final String pincode;
  final String city;
  final String country;
  final String purpose; // leisure | business | events
  final bool saveForFutureBooking;

  const StayGuestInput({
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.pincode = '',
    this.city = '',
    this.country = '',
    this.purpose = 'leisure',
    this.saveForFutureBooking = false,
  });
}

/// State carried through the stay booking funnel:
/// search -> property -> room selection -> guest details -> summary.
class StayBookingSession {
  final StaySearchQuery query;
  final String propertyId;
  final String propertyTitle;
  final String? propertyImage;
  final String? propertyCity;
  final double? rating;
  final int? reviewsCount;
  final String? checkInTime; // from property rules (checkInFrom)
  final String? checkOutTime; // from property rules (checkOutUntil)

  /// Units chosen on the room-selection screen.
  final List<SelectedUnitLine> selectedUnits;
  final StayGuestInput guest;
  final String couponCode;
  final StayQuote? quote;

  const StayBookingSession({
    required this.query,
    required this.propertyId,
    required this.propertyTitle,
    this.propertyImage,
    this.propertyCity,
    this.rating,
    this.reviewsCount,
    this.checkInTime,
    this.checkOutTime,
    this.selectedUnits = const [],
    this.guest = const StayGuestInput(),
    this.couponCode = '',
    this.quote,
  });

  StayBookingSession copyWith({
    List<SelectedUnitLine>? selectedUnits,
    StayGuestInput? guest,
    String? couponCode,
    StayQuote? quote,
    StaySearchQuery? query,
  }) =>
      StayBookingSession(
        query: query ?? this.query,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        propertyImage: propertyImage,
        propertyCity: propertyCity,
        rating: rating,
        reviewsCount: reviewsCount,
        checkInTime: checkInTime,
        checkOutTime: checkOutTime,
        selectedUnits: selectedUnits ?? this.selectedUnits,
        guest: guest ?? this.guest,
        couponCode: couponCode ?? this.couponCode,
        quote: quote ?? this.quote,
      );

  int get totalRooms => selectedUnits.fold(0, (a, u) => a + u.roomsBooked);

  /// Body for `POST /bookings/calculate-stay`.
  Map<String, dynamic> toCalculateBody() => {
        'propertyId': propertyId,
        'selectedUnits': selectedUnits.map((u) => u.toRequestJson()).toList(),
        if (query.checkIn != null) 'checkIn': StayJson.isoDate(query.checkIn!),
        if (query.checkOut != null) 'checkOut': StayJson.isoDate(query.checkOut!),
        'adults': query.adults,
        'children': query.children,
        if (couponCode.isNotEmpty) 'couponCode': couponCode,
      };

  /// Body for `POST /bookings/stay`, pay at property. Passing `selectedUnits`
  /// makes the server compute 0% advance, so no advance fields are sent.
  Map<String, dynamic> toBookingBody() => {
        'propertyId': propertyId,
        'selectedUnits': selectedUnits.map((u) => u.toRequestJson()).toList(),
        if (query.checkIn != null) 'checkIn': StayJson.isoDate(query.checkIn!),
        if (query.checkOut != null) 'checkOut': StayJson.isoDate(query.checkOut!),
        'rooms': totalRooms,
        'adults': query.adults,
        'children': query.children,
        'travellingWithPets': query.travellingWithPets,
        if (checkInTime != null) 'checkInTime': checkInTime,
        if (checkOutTime != null) 'checkOutTime': checkOutTime,
        if (couponCode.isNotEmpty) 'couponCode': couponCode,
        'paymentMethod': 'PAY_AT_PROPERTY',
        'customerName': guest.firstName,
        if (guest.lastName.isNotEmpty) 'lastName': guest.lastName,
        'customerPhone': guest.phone,
        if (guest.email.isNotEmpty) 'customerEmail': guest.email,
        if (guest.pincode.isNotEmpty) 'pincode': guest.pincode,
        if (guest.city.isNotEmpty) 'city': guest.city,
        if (guest.country.isNotEmpty) 'country': guest.country,
        'purpose': guest.purpose,
        'saveForFutureBooking': guest.saveForFutureBooking,
      };
}
