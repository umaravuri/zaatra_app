import 'stay_json.dart';

/// `GET /api/properties/:id/availability`.
class StayAvailability {
  final String propertyId;
  final String? title;
  final String? headerTitle;
  final Map<String, dynamic> searchCriteria;
  final RecommendedPackage? recommendedPackage;
  final List<StayUnit> units;

  const StayAvailability({
    required this.propertyId,
    this.title,
    this.headerTitle,
    this.searchCriteria = const {},
    this.recommendedPackage,
    this.units = const [],
  });

  factory StayAvailability.fromJson(Map<String, dynamic> j) => StayAvailability(
        propertyId: StayJson.str(j['propertyId']) ?? '',
        title: StayJson.str(j['title']),
        headerTitle: StayJson.str(j['headerTitle']),
        searchCriteria: StayJson.map(j['searchCriteria']),
        recommendedPackage: j['recommendedPackage'] is Map
            ? RecommendedPackage.fromJson(StayJson.map(j['recommendedPackage']))
            : null,
        units: StayJson.maps(j['units']).map(StayUnit.fromJson).toList(),
      );
}

class RecommendedPackage {
  final String? title;
  final String? subtitle;
  final String? summaryText;
  final int? totalRooms;
  final int? nights;
  final List<SelectedUnitLine> selectedUnits;
  final bool? freeCancellation;
  final String? cancellationText;
  final String? paymentText;
  final num? baseTotal;
  final num? taxesAndCharges;
  final num? totalAmount;
  final String? totalPriceText;

  const RecommendedPackage({
    this.title,
    this.subtitle,
    this.summaryText,
    this.totalRooms,
    this.nights,
    this.selectedUnits = const [],
    this.freeCancellation,
    this.cancellationText,
    this.paymentText,
    this.baseTotal,
    this.taxesAndCharges,
    this.totalAmount,
    this.totalPriceText,
  });

  factory RecommendedPackage.fromJson(Map<String, dynamic> j) => RecommendedPackage(
        title: StayJson.str(j['title']),
        subtitle: StayJson.str(j['subtitle']),
        summaryText: StayJson.str(j['summaryText']),
        totalRooms: StayJson.integer(j['totalRooms']),
        nights: StayJson.integer(j['nights']),
        selectedUnits: StayJson.maps(j['selectedUnits']).map(SelectedUnitLine.fromJson).toList(),
        freeCancellation: StayJson.boolean(j['freeCancellation']),
        cancellationText: StayJson.str(j['cancellationText']),
        paymentText: StayJson.str(j['paymentText']),
        baseTotal: StayJson.number(j['baseTotal']),
        taxesAndCharges: StayJson.number(j['taxesAndCharges']),
        totalAmount: StayJson.number(j['totalAmount']),
        totalPriceText: StayJson.str(j['totalPriceText']),
      );
}

/// A unit line in the recommended package, the calculate-stay response, or
/// the booking request: `{unitId, roomsBooked, occupancyGuests}` plus the
/// priced fields the server adds.
class SelectedUnitLine {
  final String unitId;
  final String? unitName;
  final int roomsBooked;
  final int occupancyGuests;
  final num? ratePerNight;
  final num? subtotal;
  final num? taxesAndCharges;
  final num? totalWithTaxes;
  final Map<String, dynamic> beds;
  final String? roomSize;
  final String? roomSizeUnit;
  final Map<String, dynamic> roomAmenities;
  final String? image;

  const SelectedUnitLine({
    required this.unitId,
    this.unitName,
    required this.roomsBooked,
    required this.occupancyGuests,
    this.ratePerNight,
    this.subtotal,
    this.taxesAndCharges,
    this.totalWithTaxes,
    this.beds = const {},
    this.roomSize,
    this.roomSizeUnit,
    this.roomAmenities = const {},
    this.image,
  });

  factory SelectedUnitLine.fromJson(Map<String, dynamic> j) => SelectedUnitLine(
        unitId: StayJson.str(j['unitId']) ?? '',
        unitName: StayJson.str(j['unitName']),
        roomsBooked: StayJson.integer(j['roomsBooked']) ?? 0,
        occupancyGuests: StayJson.integer(j['occupancyGuests']) ?? 0,
        ratePerNight: StayJson.number(j['ratePerNight']),
        subtotal: StayJson.number(j['subtotal']),
        taxesAndCharges: StayJson.number(j['taxesAndCharges']),
        totalWithTaxes: StayJson.number(j['totalWithTaxes']),
        beds: StayJson.map(j['beds']),
        roomSize: StayJson.str(j['roomSize']),
        roomSizeUnit: StayJson.str(j['roomSizeUnit']),
        roomAmenities: StayJson.map(j['roomAmenities']),
        image: StayJson.str(j['image']),
      );

  /// Body entry for calculate-stay / create-stay.
  Map<String, dynamic> toRequestJson() => {
        'unitId': unitId,
        'roomsBooked': roomsBooked,
        'occupancyGuests': occupancyGuests,
      };
}

class StayUnit {
  final String unitId;
  final String? unitType;
  final String roomName;
  final String? bookingAcceptance; // instant | review_request
  final int? totalRooms;
  final int? bookedRooms;
  final int availableRooms;
  final bool isBlocked;
  final int? maxGuests;
  final Map<String, dynamic> beds;
  final String? roomSize;
  final String? roomSizeUnit;
  final bool? isSmokingAllowed;
  final Map<String, dynamic> roomAmenities;
  final Map<String, dynamic> cancellationPolicy;
  final Map<String, dynamic> childRates;
  final List<String> photos;
  final String? image;
  final int? nights;
  final num? nightlyRate;
  final num? nightsTotal;
  final num? taxesAndCharges;
  final num? totalWithTaxes;
  final List<OccupancyPlan> occupancyPlans;

  const StayUnit({
    required this.unitId,
    this.unitType,
    required this.roomName,
    this.bookingAcceptance,
    this.totalRooms,
    this.bookedRooms,
    this.availableRooms = 0,
    this.isBlocked = false,
    this.maxGuests,
    this.beds = const {},
    this.roomSize,
    this.roomSizeUnit,
    this.isSmokingAllowed,
    this.roomAmenities = const {},
    this.cancellationPolicy = const {},
    this.childRates = const {},
    this.photos = const [],
    this.image,
    this.nights,
    this.nightlyRate,
    this.nightsTotal,
    this.taxesAndCharges,
    this.totalWithTaxes,
    this.occupancyPlans = const [],
  });

  factory StayUnit.fromJson(Map<String, dynamic> j) => StayUnit(
        unitId: StayJson.str(j['unitId']) ?? '',
        unitType: StayJson.str(j['unitType']),
        roomName: StayJson.str(j['roomName']) ?? '',
        bookingAcceptance: StayJson.str(j['bookingAcceptance']),
        totalRooms: StayJson.integer(j['totalRooms']),
        bookedRooms: StayJson.integer(j['bookedRooms']),
        availableRooms: StayJson.integer(j['availableRooms']) ?? 0,
        isBlocked: StayJson.boolean(j['isBlocked']) ?? false,
        maxGuests: StayJson.integer(j['maxGuests']),
        beds: StayJson.map(j['beds']),
        roomSize: StayJson.str(j['roomSize']),
        roomSizeUnit: StayJson.str(j['roomSizeUnit']),
        isSmokingAllowed: StayJson.boolean(j['isSmokingAllowed']),
        roomAmenities: StayJson.map(j['roomAmenities']),
        cancellationPolicy: StayJson.map(j['cancellationPolicy']),
        childRates: StayJson.map(j['childRates']),
        photos: StayJson.strings(j['photos']),
        image: StayJson.str(j['image']),
        nights: StayJson.integer(j['nights']),
        nightlyRate: StayJson.number(j['nightlyRate']),
        nightsTotal: StayJson.number(j['nightsTotal']),
        taxesAndCharges: StayJson.number(j['taxesAndCharges']),
        totalWithTaxes: StayJson.number(j['totalWithTaxes']),
        occupancyPlans: StayJson.maps(j['occupancyPlans']).map(OccupancyPlan.fromJson).toList(),
      );

  bool get canBook => !isBlocked && availableRooms > 0;
}

class OccupancyPlan {
  final int guests;
  final String? label;
  final num? nightlyRate;
  final num? nightsTotal;
  final num? taxesAndCharges;
  final num? totalWithTaxes;
  final bool? freeCancellation;
  final String? refundableText;
  final String? paymentModeText;

  const OccupancyPlan({
    required this.guests,
    this.label,
    this.nightlyRate,
    this.nightsTotal,
    this.taxesAndCharges,
    this.totalWithTaxes,
    this.freeCancellation,
    this.refundableText,
    this.paymentModeText,
  });

  factory OccupancyPlan.fromJson(Map<String, dynamic> j) => OccupancyPlan(
        guests: StayJson.integer(j['guests']) ?? 0,
        label: StayJson.str(j['label']),
        nightlyRate: StayJson.number(j['nightlyRate']),
        nightsTotal: StayJson.number(j['nightsTotal']),
        taxesAndCharges: StayJson.number(j['taxesAndCharges']),
        totalWithTaxes: StayJson.number(j['totalWithTaxes']),
        freeCancellation: StayJson.boolean(j['freeCancellation']),
        refundableText: StayJson.str(j['refundableText']),
        paymentModeText: StayJson.str(j['paymentModeText']),
      );
}
