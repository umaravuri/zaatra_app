import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/models/customer_booking_model.dart';
import 'package:zaatra_app/services/ride_price_helper.dart';

void main() {
  group('RidePriceHelper.formatDriverMyRidePrice', () {
    test('uses wholeCarPrice formatted as /ride for door-to-door rides', () {
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'rideType': 'door_to_door',
          'wholeCarPrice': 3400,
          'price': 850,
          'priceFormatted': '₹850/seat',
        }),
        '₹3400/ride',
      );
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'isWholeCarOnly': true,
          'pricingType': 'whole_vehicle',
          'price': 2800,
        }),
        '₹2800/ride',
      );
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'rideType': 'door_to_door',
          'pricing': {'totalPrice': 3000},
        }),
        '₹3000/ride',
      );
    });

    test('rewrites /seat to /ride when door-to-door lacks explicit ride total', () {
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'rideType': 'door_to_door',
          'priceFormatted': '₹2500/seat',
        }),
        '₹2500/ride',
      );
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'rideType': 'door_to_door',
          'priceFormatted': '₹2500 per seat',
        }),
        '₹2500/ride',
      );
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'rideType': 'door_to_door',
          'priceFormatted': '₹2500',
        }),
        '₹2500/ride',
      );
    });

    test('formats shared rides with /seat', () {
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'rideType': 'shared_ride',
          'price': 850,
          'priceFormatted': '₹850/seat',
        }),
        '₹850/seat',
      );
      expect(
        RidePriceHelper.formatDriverMyRidePrice({
          'rideType': 'shared_ride',
          'price': 650,
        }),
        '₹650/seat',
      );
      expect(RidePriceHelper.formatDriverMyRidePrice({}), '--');
    });
  });

  group('RidePriceHelper.costLabelForBooking', () {
    CustomerBookingItem makeBooking({
      bool isWholeCar = false,
      String rideBookingCategory = '',
      Map<String, dynamic> rawJson = const {},
      Map<String, dynamic> driverPreferences = const {},
    }) {
      return CustomerBookingItem(
        id: '1',
        bookingId: 'BK-1',
        category: 'Ride',
        type: 'RIDE BOOKING',
        title: 'Test Ride',
        subtitle: '',
        price: '₹2000',
        status: 'active',
        icon: Icons.directions_car,
        statusColor: Colors.green,
        isWholeCar: isWholeCar,
        rideBookingCategory: rideBookingCategory,
        rawJson: rawJson,
        driverPreferences: driverPreferences,
      );
    }

    test('returns Cost Per Ride for door-to-door / whole-car bookings', () {
      expect(
        RidePriceHelper.costLabelForBooking(makeBooking(isWholeCar: true)),
        'Cost Per Ride',
      );
      expect(
        RidePriceHelper.costLabelForBooking(
          makeBooking(rideBookingCategory: 'door_to_door'),
        ),
        'Cost Per Ride',
      );
      expect(
        RidePriceHelper.costLabelForBooking(
          makeBooking(rawJson: {'rideType': 'door_to_door'}),
        ),
        'Cost Per Ride',
      );
      expect(
        RidePriceHelper.costLabelForBooking(
          makeBooking(driverPreferences: {'acceptDoorToDoor': true}),
        ),
        'Cost Per Ride',
      );
    });

    test('returns Cost Per Seat for shared ride bookings', () {
      expect(
        RidePriceHelper.costLabelForBooking(
          makeBooking(rideBookingCategory: 'shared_ride'),
        ),
        'Cost Per Seat',
      );
      expect(
        RidePriceHelper.costLabelForBooking(makeBooking()),
        'Cost Per Seat',
      );
    });
  });
}
