import 'dart:convert';
import 'package:zaatra_app/models/host_event_unit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaatra_app/services/host_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'authToken': 'fixture'}));
  final inputs = {
    'currency': 'INR',
    'eventHallRent': 10000,
    'vegPlates': 20,
    'nonVegPlates': 0,
    'perPlateVeg': 100,
    'perPlateNonVeg': 0,
    'couponCode': ''
  };
  test('event quote uses the canonical authenticated route and server plans',
      () async {
    final quote = await http.runWithClient(
        () => HostApiService.calculateEventPricing(inputs),
        () => MockClient((request) async {
              expect(request.method, 'POST');
              expect(request.url.path,
                  '/api/hosts/properties/units/calculate-event-pricing');
              expect(request.headers['Authorization'], 'Bearer fixture');
              expect(jsonDecode(request.body), inputs);
              return http.Response(
                  jsonEncode({
                    'calculation': {
                      'commissionPercent': 15,
                      'netEarnings': 10200,
                      'standardRatePlans': [
                        {'eventCombo': 'Wedding', 'guestPay': 12000}
                      ]
                    }
                  }),
                  200);
            }));
    expect(quote['netEarnings'], 10200);
  });
  test('create uses canonical event fields and server unit ID', () async {
    final payload = const HostEventUnitDraft('P', {
      'unitName': 'Hall A',
      'venueType': 'Banquet Hall',
      'basePrice': '4500',
      'hallCount': 1,
      'eventsOffered': {
        'wedding': ['Reception']
      },
      'eventPricing': {'netEarnings': 3300},
      'ratePlans': [],
      'hallDimensions': {'length': '40 ft'},
      'hallCapacity': '180',
      'decorationPolicy': {'option': 'Inside decorators only'},
      'photos': ['/uploads/hall.jpg'],
    }).toRequest();
    expect(payload['unitName'], 'Hall A');
    expect(payload['eventPricing']['eventHallRent'], 4500);
    expect(payload['eventPricing']['netEarnings'], 3300);
    expect(payload['decorationPolicy']['policyType'],
        'Inside decorators only');
    expect(payload['venueDetails']['hallDimensions']['length'], 40);
    expect(payload['venueDetails']['floatingCapacity'], 180);
    final id = await http.runWithClient(
        () => HostApiService.createEventUnit(payload),
        () => MockClient((r) async {
              expect(r.url.path, '/api/hosts/properties/units/event');
              expect(jsonDecode(r.body)['listingPurpose'], 'event');
              return http.Response('{"unit":{"unitId":"E-1"}}', 201);
            }));
    expect(id, 'E-1');
  });
  test('malformed event plans fail without local earnings', () async {
    await http.runWithClient(() async {
      await expectLater(
          HostApiService.calculateEventPricing(inputs), throwsStateError);
    },
        () => MockClient((_) async => http.Response(
            '{"calculation":{"commissionPercent":15,"netEarnings":100,"standardRatePlans":[{}]}}',
            200)));
  });
}
