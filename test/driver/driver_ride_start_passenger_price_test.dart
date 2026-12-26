import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_ride_start_details_screen_88.dart';

void main() {
  group('DriverRideStartDetailsScreen.extractPassengerPrice', () {
    test('extracts and cleanly formats numeric and string prices', () {
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'price': 850}), '850');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'price': 850.0}), '850');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'price': 850.5}), '850.50');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'priceFormatted': '₹ 1,200'}), '1200');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'totalAmount': '640.00'}), '640');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'fareAmount': 450}), '450');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'paidAmount': 900}), '900');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'bookingAmount': 700}), '700');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'pricing': {'totalPrice': 1500}}), '1500');
    });

    test('returns empty string when missing, empty, or zero', () {
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({}), '');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'price': 0}), '');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'price': ''}), '');
      expect(DriverRideStartDetailsScreen.extractPassengerPrice({'fare': '0.00'}), '');
    });
  });
}
