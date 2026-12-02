import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:zaatra_app/views/screens/host_updated/host_updated.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaatra_app/services/host_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({'authToken': 'fixture'});
    HostApiService.useStaticData = false;
  });
  test('uses the stay quote contract and returns server earnings', () async {
    final inputs = {
      'basePrice': 5000,
      'currency': 'INR',
      'maxGuests': 2,
      'couponCode': ''
    };
    final quote = await http.runWithClient(
        () => HostApiService.calculateStayPricing(inputs),
        () => MockClient((req) async {
              expect(req.url.path,
                  '/api/hosts/properties/units/calculate-pricing');
              expect(jsonDecode(req.body), inputs);
              return http.Response(
                  jsonEncode({
                    'calculation': {
                      'commissionPercent': 19,
                      'netEarnings': 4050,
                      'nonRefundablePrice': 4500,
                      'ratePlanByOccupancy': []
                    }
                  }),
                  200);
            }));
    expect(quote['netEarnings'], 4050);
  });
  test('uploads room bytes with the photos field and checks the returned count',
      () async {
    final file =
        XFile.fromData(Uint8List.fromList([1, 2, 3]), path: 'room.jpg', name: 'room.jpg');
    for (final paths in [
      <String>['/uploads/room.jpg'],
      <String>[]
    ]) {
      await http.runWithClient(() async {
        final upload = HostApiService.uploadStayPhotos([file]);
        if (paths.isEmpty) {
          await expectLater(upload, throwsStateError);
        } else {
          expect(await upload, paths);
        }
      },
          () => MockClient((req) async {
                expect(
                    req.url.path, '/api/hosts/properties/units/upload-photos');
                expect(req.headers['Authorization'], 'Bearer fixture');
                expect(latin1.decode(req.bodyBytes),
                    contains('name="photos"; filename="room.jpg"'));
                return http.Response(jsonEncode({'photos': paths}), 200);
              }));
    }
  });
  testWidgets('late pricing cannot overwrite the active coupon or room payload',
      (tester) async {
    final pending = <Completer<Map<String, dynamic>>>[];
    await tester.pumpWidget(MaterialApp(
        home: HostScreen17UnitDetails(
      draft: const HostUpdatedPropertyDraft(propertyId: 'P'),
      currentUnit: const {'unitType': 'Double', 'pricePerNight': '1500'},
      saveRoomDetails: (id, fields) async => id == 'P' && fields['roomsCount'] == 1,
          loadQuote: (inputs) {
        final result = Completer<Map<String, dynamic>>();
        pending.add(result);
        return result.future;
      },
    )));
    await tester.pump(const Duration(milliseconds: 400));
    final coupon = tester
        .widgetList<TextField>(find.byType(TextField))
        .firstWhere(
            (field) => field.decoration?.labelText == 'Coupon code (optional)');
    coupon.onChanged!('TEST');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    Map<String, dynamic> quote(int net) => {
          'commissionPercent': 15,
          'netEarnings': net,
          'nonRefundablePrice': 1050,
          'ratePlanByOccupancy': []
        };
    pending.last.complete(quote(1350));
    await tester.pump();
    pending.first.complete(quote(1100));
    await tester.pump();
    expect(find.text('Your earnings: 1350'), findsOneWidget);
    expect(find.text('Your earnings: 1100'), findsNothing);
    final next = find.text('Next');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    final payload = tester
        .widget<HostScreen18UploadPhotos>(find.byType(HostScreen18UploadPhotos))
        .unitData!;
    expect(payload['propertyId'], 'P');
    expect(payload['pricing'],
        {'basePrice': 1500, 'currency': 'INR', 'couponCode': 'TEST'});
    expect(
        payload.keys,
        containsAll([
          'unitType',
          'roomName',
          'roomsCount',
          'bookingAcceptance',
          'beds',
          'roomSize',
          'roomSizeUnit',
          'isSmokingAllowed',
          'bathroomDetails',
          'parking',
          'roomAmenities',
          'timings',
          'cancellationPolicy',
          'childRates',
          'nonRefundableRatePlan',
          'propertyRules',
          'safetySecurity'
        ]));
  });
  testWidgets('double tap and an ambiguous result never create a second room',
      (tester) async {
    var attempts = 0;
    final completion = Completer<String>();
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                      child: const Text('Open room'),
                      onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => HostScreen18UploadPhotos(
                                      draft: const HostUpdatedPropertyDraft(
                                          propertyId: 'P'),
                                      unitData: const {
                                        'propertyId': 'P',
                                        'listingPurpose': 'stay'
                                      },
                                      createUnit: (body) {
                                        attempts++;
                                        expect(body['photos'], isEmpty);
                                        return completion.future;
                                      },
                                    )),
                          )),
                ))));
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save room'));
    await tester.tap(find.text('Save room'));
    expect(attempts, 1);
    completion.completeError(const UnconfirmedStayCreation());
    await tester.pump();
    await tester.tap(find.text('Check saved units'));
    await tester.pumpAndSettle();
    expect(find.text('Open room'), findsOneWidget);
    expect(attempts, 1);
  });

  testWidgets('a confirmed save returns the server unit ID and draft price', (tester) async {
    HostUpdatedPropertyDraft? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(child: const Text('Open room'), onPressed: () async {
        result = await Navigator.push<HostUpdatedPropertyDraft>(context, MaterialPageRoute(
          builder: (_) => HostScreen18UploadPhotos(
            draft: const HostUpdatedPropertyDraft(propertyId:'P'),
            unitData: const {'propertyId':'P','listingPurpose':'stay'},
            draftSummary: const {'basePrice':1500},
            createUnit: (_) async => 'UNIT-1',
          )));
      }),
    ))));
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save room'));
    await tester.pumpAndSettle();
    expect(result!.units.single['unitId'], 'UNIT-1');
    expect(result!.units.single['basePrice'], 1500);
  });

  for (final status in [201, 400, 503, 408]) {
    test('create sends once and distinguishes status $status', () async {
      var calls = 0;
      final body = {
        'propertyId': 'P',
        'listingPurpose': 'stay',
        'photos': ['/uploads/room.jpg']
      };
      await http.runWithClient(() async {
        final result = HostApiService.createStayUnit(body);
        if (status == 201) {
          expect(await result, 'U');
        } else {
          await expectLater(
              result,
              status == 400
                  ? throwsStateError
                  : throwsA(isA<UnconfirmedStayCreation>()));
        }
      },
          () => MockClient((req) async {
                calls++;
                expect(req.method, 'POST');
                expect(req.url.path, '/api/hosts/properties/units');
                expect(jsonDecode(req.body), body);
                return http.Response('{"unit":{"unitId":"U"}}', status);
              }));
      expect(calls, 1);
    });
  }
  test('cannot submit without host identity', () async {
    SharedPreferences.setMockInitialValues({});
    await expectLater(
        HostApiService.createStayUnit({'propertyId': 'P'}), throwsStateError);
  });
}
