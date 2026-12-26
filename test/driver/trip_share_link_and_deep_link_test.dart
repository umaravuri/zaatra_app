import 'package:flutter_test/flutter_test.dart';
import 'package:zaatra_app/services/deep_link_service.dart';
import 'package:zaatra_app/services/trip_card_share.dart';
import 'package:zaatra_app/services/trip_stage.dart';

void main() {
  group('TripCardShare.urlFor', () {
    test('returns link for before_ride and during_ride stages', () {
      expect(
        TripCardShare.urlFor('RD-1001', stage: TripStage.beforeRide),
        'https://zaatra.app/track/RD-1001',
      );
      expect(
        TripCardShare.urlFor('RD-1001', stage: TripStage.duringRide),
        'https://zaatra.app/track/RD-1001',
      );
      expect(
        TripCardShare.urlFor('RD-1001', stage: 'upcoming'),
        'https://zaatra.app/track/RD-1001',
      );
      expect(
        TripCardShare.urlFor('RD-1001', stage: 'ongoing'),
        'https://zaatra.app/track/RD-1001',
      );
      expect(
        TripCardShare.urlFor('RD-1001'),
        'https://zaatra.app/track/RD-1001',
      );
    });

    test('returns empty string for completed/summary stages', () {
      expect(TripCardShare.urlFor('RD-1001', stage: TripStage.summary), '');
      expect(TripCardShare.urlFor('RD-1001', stage: 'completed'), '');
      expect(TripCardShare.urlFor('RD-1001', stage: 'finished'), '');
      expect(TripCardShare.urlFor('RD-1001', stage: 'DONE'), '');
    });

    test('returns empty string for missing or placeholder ride IDs', () {
      expect(TripCardShare.urlFor('', stage: TripStage.beforeRide), '');
      expect(TripCardShare.urlFor(null, stage: TripStage.duringRide), '');
      expect(TripCardShare.urlFor('--', stage: TripStage.beforeRide), '');
      expect(
        TripCardShare.urlFor('RIDE-20124568', stage: TripStage.beforeRide),
        '',
      );
    });
  });

  group('TripCardShare.buildText', () {
    test('omits Link when url is empty and includes it when present', () {
      final status = TripCardShare.statusForStage(TripStage.summary);
      final data = TripCardShare.buildData(
        driverName: 'Ravi',
        rideId: 'RD-1001',
        statusLabel: status.label,
        statusColor: status.color,
      );

      final textWithoutLink = TripCardShare.buildText(data, '');
      expect(textWithoutLink.contains('Link:'), isFalse);

      final textWithLink =
          TripCardShare.buildText(data, 'https://zaatra.app/track/RD-1001');
      expect(
        textWithLink.contains('Link: https://zaatra.app/track/RD-1001'),
        isTrue,
      );
    });
  });

  group('DeepLinkService.parseRideId', () {
    test('parses valid zaatra.app track URIs', () {
      expect(
        DeepLinkService.parseRideId(
          Uri.parse('https://zaatra.app/track/RD-2076'),
        ),
        'RD-2076',
      );
      expect(
        DeepLinkService.parseRideId(
          Uri.parse('https://www.zaatra.app/track/ride%2042'),
        ),
        'ride 42',
      );
      expect(
        DeepLinkService.parseRideId(
          Uri.parse('http://zaatra.app/track/abc123?ref=wa'),
        ),
        'abc123',
      );
    });

    test('rejects invalid hosts, paths, schemes, and placeholders', () {
      expect(DeepLinkService.parseRideId(null), isNull);
      expect(
        DeepLinkService.parseRideId(Uri.parse('https://evil.com/track/RD-1')),
        isNull,
      );
      expect(
        DeepLinkService.parseRideId(Uri.parse('https://zaatra.app/stay/123')),
        isNull,
      );
      expect(
        DeepLinkService.parseRideId(Uri.parse('https://zaatra.app/track/')),
        isNull,
      );
      expect(
        DeepLinkService.parseRideId(
          Uri.parse('https://zaatra.app/track/RIDE-20124568'),
        ),
        isNull,
      );
      expect(
        DeepLinkService.parseRideId(Uri.parse('zaatra://track/RD-1')),
        isNull,
      );
    });
  });
}
