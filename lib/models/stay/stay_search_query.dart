import 'stay_json.dart';

/// What the customer searched for. Carried from the search form through to
/// the booking so no screen has to re-invent dates or guest counts.
class StaySearchQuery {
  final String destination;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int rooms;
  final int adults;
  final int children;
  final bool travellingWithPets;
  final double? lat;
  final double? lng;

  const StaySearchQuery({
    this.destination = '',
    this.checkIn,
    this.checkOut,
    this.rooms = 1,
    this.adults = 2,
    this.children = 0,
    this.travellingWithPets = false,
    this.lat,
    this.lng,
  });

  int? get nights =>
      (checkIn != null && checkOut != null) ? checkOut!.difference(checkIn!).inDays : null;

  /// Shared query parameters for search and availability:
  /// checkIn, checkOut (YYYY-MM-DD), rooms, adults, children.
  Map<String, String> toDateGuestParams() => {
        if (checkIn != null) 'checkIn': StayJson.isoDate(checkIn!),
        if (checkOut != null) 'checkOut': StayJson.isoDate(checkOut!),
        'rooms': '$rooms',
        'adults': '$adults',
        'children': '$children',
      };

  StaySearchQuery copyWith({
    String? destination,
    DateTime? checkIn,
    DateTime? checkOut,
    int? rooms,
    int? adults,
    int? children,
    bool? travellingWithPets,
    double? lat,
    double? lng,
  }) =>
      StaySearchQuery(
        destination: destination ?? this.destination,
        checkIn: checkIn ?? this.checkIn,
        checkOut: checkOut ?? this.checkOut,
        rooms: rooms ?? this.rooms,
        adults: adults ?? this.adults,
        children: children ?? this.children,
        travellingWithPets: travellingWithPets ?? this.travellingWithPets,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
      );
}
