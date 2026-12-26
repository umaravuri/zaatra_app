import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/views/screens/driver/driver-main/driver_route_preview_screen_32.dart';

void main() {
  group('DriverRoutePreviewScreen helpers', () {
    test('shortCity extracts first segment', () {
      expect(
        DriverRoutePreviewScreen.shortCity('Hyderabad, Telangana, India'),
        'Hyderabad',
      );
      expect(DriverRoutePreviewScreen.shortCity('Vijayawada'), 'Vijayawada');
    });

    test('estimateArrivalTime handles 12h and 24h formats', () {
      expect(
        DriverRoutePreviewScreen.estimateArrivalTime('06:00 AM', 4 * 3600 + 30 * 60),
        '10:30 AM',
      );
      expect(
        DriverRoutePreviewScreen.estimateArrivalTime('11:00 PM', 2 * 3600),
        '01:00 AM',
      );
      expect(
        DriverRoutePreviewScreen.estimateArrivalTime('14 : 15', 90 * 60),
        '15:45',
      );
      expect(DriverRoutePreviewScreen.estimateArrivalTime('', 3600), '');
      expect(DriverRoutePreviewScreen.estimateArrivalTime('06:00 AM', 0), '');
    });

    test('segmentDelta returns positive deltas only', () {
      expect(DriverRoutePreviewScreen.segmentDelta(0, 400), 400);
      expect(DriverRoutePreviewScreen.segmentDelta(400, 850), 450);
      expect(DriverRoutePreviewScreen.segmentDelta(500, 400), isNull);
      expect(DriverRoutePreviewScreen.segmentDelta(400, 400), isNull);
      expect(DriverRoutePreviewScreen.segmentDelta(null, 400), isNull);
      expect(DriverRoutePreviewScreen.segmentDelta(400, null), isNull);
    });

    test('parsePrice and formatPrice clean inputs cleanly', () {
      expect(DriverRoutePreviewScreen.parsePrice('₹ 850'), 850);
      expect(DriverRoutePreviewScreen.parsePrice('0'), isNull);
      expect(DriverRoutePreviewScreen.parsePrice(''), isNull);
      expect(DriverRoutePreviewScreen.formatPrice(450.0), '450');
    });
  });
}
