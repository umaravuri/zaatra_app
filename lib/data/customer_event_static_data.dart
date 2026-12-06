// Static (mock) data for the customer event-hall screens.
// Replace with API models once the backend endpoints are ready.

import 'customer_static_data.dart';

const String kEventHallImage = 'assets/images/event_unit_banquet_sample.png';

const List<String> kEventTypes = [
  'Wedding',
  'Haldy',
  'Birthday',
  "kid Party's",
  'Receptions',
  'corporate events',
  'Any other event',
];

const List<String> kEventCities = [
  'Hyderabad',
  'Warangal',
  'Warangal',
  'Hyderabad',
  'Warangal',
  'Warangal',
];

class EventHall {
  final String name;
  final String city;
  final double rating;
  final int seating;
  final int floating;
  final String facilities;
  final String policy;
  final String extras;
  final String priceFor;
  final String amount;
  final String taxes;
  final String distance;
  final String image;
  const EventHall({
    this.name = 'The Luxury Hall',
    this.city = 'Goa, India',
    this.rating = 4.5,
    this.seating = 1000,
    this.floating = 1500,
    this.facilities = 'Hall, Stages, Lawn, Dining hall.',
    this.policy = 'Free cancellation . 50 % advanced',
    this.extras = 'Free parking , AC .',
    required this.priceFor,
    this.amount = '₹85,120',
    this.taxes = '₹2000',
    this.distance = '3.5 KM Away',
    this.image = kEventHallImage,
  });
}

const List<EventHall> staticEventHalls = [
  EventHall(priceFor: 'Price for 1 Day , 1000 guests.'),
  EventHall(priceFor: 'Price for 1 Event,1500 Guests.'),
  EventHall(priceFor: 'Price for 1 plate,1000 guests'),
];

/// Values carried through the event booking funnel.
class EventBookingDraft {
  final String hallName;
  final String city;
  final String hallType;
  final String event;
  final String date;
  final String time;
  final int guests;
  final String decoration;
  final String dj;
  final int vegPlates;
  final int nonVegPlates;
  final int deluxeRooms;
  final int acRooms;
  final double amount;
  final double taxes;
  const EventBookingDraft({
    this.hallName = 'The Luxury Halls',
    this.city = 'Hyderabad',
    this.hallType = 'Main Hall',
    this.event = 'Wedding',
    this.date = '15 aug 2026 ,Friday',
    this.time = '6 :00 Am to 17 : PM',
    this.guests = 300,
    this.decoration = 'Not intrested',
    this.dj = 'Included',
    this.vegPlates = 300,
    this.nonVegPlates = 500,
    this.deluxeRooms = 4,
    this.acRooms = 2,
    this.amount = 5000,
    this.taxes = 212,
  });

  double get total => amount + taxes;
  String get totalLabel => formatRupees(total);
}

// Rate-plan sample used by the event venue screen (event flow is still static).
class StayRatePlan {
  final String guestsLabel; // e.g. "Price For 1 Adult"
  final String cancellation; // e.g. "Free cancellation before 18 aug 2026"
  final String payment; // e.g. "Pay Online"
  final String refund; // e.g. "Fully refund during free cancellation"
  final String? priceLine; // e.g. "Price For 3 Nights"
  final String? amountLine; // e.g. "Rs. 3,658+₹224 Taxes Charges"
  const StayRatePlan({
    required this.guestsLabel,
    required this.cancellation,
    required this.payment,
    required this.refund,
    this.priceLine,
    this.amountLine,
  });
}

class StayRoomOffer {
  final String title;
  final String view;
  final String bedrooms;
  final String bedType;
  final String size;
  final String image;
  final List<StayRatePlan> plans;
  const StayRoomOffer({
    required this.title,
    this.view = 'Lake View',
    this.bedrooms = '4bedrooms',
    this.bedType = '1 Double Bed',
    this.size = 'Size 1200ms',
    this.image = 'assets/images/image 27.png',
    required this.plans,
  });
}

const List<StayRatePlan> _defaultPlans = [
  StayRatePlan(
    guestsLabel: 'Price For 1 Adult',
    cancellation: 'Free cancellation before 18 aug 2026',
    payment: 'Pay Online',
    refund: 'Fully refund during free cancellation',
    priceLine: 'Price For 3 Nights',
    amountLine: 'Rs. 3,658+₹224 Taxes Charges',
  ),
  StayRatePlan(
    guestsLabel: 'Price For 2 Adult',
    cancellation: 'Free cancellation before 18 aug 2026',
    payment: 'Pay Online',
    refund: 'Fully refund during free cancellation',
  ),
];

const List<StayRoomOffer> staticStayRoomOffers = [
  StayRoomOffer(title: 'Deluxe suite room', plans: _defaultPlans),
  StayRoomOffer(title: 'Deluxe Double room', plans: _defaultPlans),
];
