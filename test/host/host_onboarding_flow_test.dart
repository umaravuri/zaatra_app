import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaatra_app/models/host_property_inventory.dart';
import 'package:zaatra_app/models/host_updated_property_draft_model.dart';
import 'package:zaatra_app/services/auth_service.dart';
import 'package:zaatra_app/services/host_api_service.dart';
import 'package:zaatra_app/services/host_registration_service.dart';
import 'package:zaatra_app/views/screens/host_updated/host_screen_8_location_map.dart';
import 'package:zaatra_app/views/screens/host_updated/host_screen_15_property_hub.dart';
import 'package:zaatra_app/views/screens/host_updated/host_screen_16_unit_type.dart';
import 'package:zaatra_app/views/screens/host_updated/host_screen_20_invoicing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HostApiService.useStaticData = false;
    HostApiService.clearMetadataCache();
    HostRegistrationService.verifiedNewHostPhone = null;
  });

  test('new unregistered host without verified phone is rejected', () async {
    final res = await HostApiService.saveWizardStep(
      step: 1,
      payload: {'category': 'Hotel'},
      hostPhone: '+919876543210',
    );
    expect(res['success'], false);
    expect(res['offlineDraft'], isNull);
  });

  test('new verified host creates property at step 1, propagates propertyId, and runs step 2 stay/event pricing', () async {
    HostRegistrationService.verifiedNewHostPhone = '+919876543210';
    final calls = <String>[];

    await http.runWithClient(() async {
      final step1 = await HostApiService.saveWizardStep(
        step: 1,
        payload: {'category': 'Hotel'},
      );
      expect(step1['success'], true);
      expect(step1['propertyId'], 'PROP-10293');

      final step2 = await HostApiService.saveWizardStep(
        step: 2,
        propertyId: step1['propertyId'],
        payload: {'category': 'Hotel', 'listingScope': 'MULTIPLE_UNITS'},
      );
      expect(step2['success'], true);

      final stayQuote = await HostApiService.calculateStayPricing({
        'basePrice': 4500,
        'currency': 'INR',
        'couponCode': '',
        'maxGuests': 3,
      });
      expect(stayQuote['netEarnings'], 3375);

      final eventQuote = await HostApiService.calculateEventPricing({
        'eventHallRent': 200000,
        'perPlateVeg': 800,
        'perPlateNonVeg': 1500,
        'vegPlates': 100,
        'nonVegPlates': 50,
        'couponCode': '',
        'currency': 'INR',
      });
      expect(eventQuote['netEarnings'], 284000);

      final unitId = await HostApiService.createStayUnit({
        'propertyId': 'PROP-10293',
        'listingPurpose': 'stay',
        'unitType': 'Double',
      });
      expect(unitId, 'U-1');

      final eventUnitId = await HostApiService.createEventUnit({
        'propertyId': 'PROP-10293',
        'listingPurpose': 'event',
        'roomName': 'Grand Hall',
      });
      expect(eventUnitId, 'U-2');
    }, () => MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          expect(request.headers.containsKey('Authorization'), false);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['hostPhone'], '+919876543210');

          if (request.url.path.endsWith('/wizard/step')) {
            if (body['step'] == 1) {
              expect(body.containsKey('propertyId'), false);
              expect(body.containsKey('listingScope'), false);
              return http.Response(
                jsonEncode({'success': true, 'propertyId': 'PROP-10293'}),
                200,
              );
            }
            expect(body['propertyId'], 'PROP-10293');
            return http.Response(jsonEncode({'success': true, 'propertyId': 'PROP-10293'}), 200);
          }

          if (request.url.path.endsWith('/calculate-pricing')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'calculation': {
                  'commissionPercent': 20,
                  'netEarnings': 3375,
                  'nonRefundablePrice': 4050,
                  'ratePlanByOccupancy': [
                    {'guests': 3, 'price': 4500}
                  ],
                },
              }),
              200,
            );
          }

          if (request.url.path.endsWith('/calculate-event-pricing')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'calculation': {
                  'commissionPercent': 15,
                  'netEarnings': 284000,
                  'standardRatePlans': [
                    {'eventCombo': 'Wedding', 'guestPay': 200000}
                  ],
                },
              }),
              200,
            );
          }

          if (request.url.path.endsWith('/units')) {
            return http.Response(jsonEncode({'success': true, 'unit': {'unitId': 'U-1'}}), 200);
          }

          if (request.url.path.endsWith('/units/event')) {
            return http.Response(jsonEncode({'success': true, 'unit': {'unitId': 'U-2'}}), 200);
          }

          return http.Response('{"success":false}', 404);
        }));

    expect(calls, [
      'POST /api/hosts/properties/wizard/step',
      'POST /api/hosts/properties/wizard/step',
      'POST /api/hosts/properties/units/calculate-pricing',
      'POST /api/hosts/properties/units/calculate-event-pricing',
      'POST /api/hosts/properties/units',
      'POST /api/hosts/properties/units/event',
    ]);
  });

  test('empty propertyId on initial save is treated as a failure', () async {
    HostRegistrationService.verifiedNewHostPhone = '+919876543210';
    await http.runWithClient(() async {
      final res = await HostApiService.saveWizardStep(
        step: 1,
        payload: {'category': 'Villa'},
      );
      expect(res['success'], false);
      expect(res['message'], contains('propertyId'));
    }, () => MockClient((_) async => http.Response('{"success":true}', 200)));
  });

  test('existing registered host creates additional property with JWT and resumes draft via hasDraft', () async {
    await SharedPreferences.getInstance().then((p) => p.setString('authToken', 'jwt-host-1'));

    await http.runWithClient(() async {
      final step1 = await HostApiService.saveWizardStep(
        step: 1,
        payload: {'category': 'Resort'},
      );
      expect(step1['success'], true);
      expect(step1['propertyId'], 'PROP-200');

      final draftOk = await HostApiService.getActiveDraft();
      expect(draftOk['success'], true);
      expect(draftOk['hasDraft'], true);
      expect(draftOk['draft']['propertyId'], 'PROP-200');
    }, () => MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer jwt-host-1');
          if (request.url.path.endsWith('/wizard/step')) {
            return http.Response('{"success":true,"propertyId":"PROP-200"}', 200);
          }
          if (request.url.path.endsWith('/wizard/draft')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'hasDraft': true,
                'draft': {'propertyId': 'PROP-200', 'onboardingStep': 5, 'type': 'Resort'},
              }),
              200,
            );
          }
          return http.Response('{"success":false}', 404);
        }));
  });

  test('failed draft retrieval is distinguished from no draft', () async {
    await SharedPreferences.getInstance().then((p) => p.setString('authToken', 'jwt-host-1'));
    await http.runWithClient(() async {
      final failed = await HostApiService.getActiveDraft();
      expect(failed['success'], false);
    }, () => MockClient((_) async => http.Response('{"message":"Server error"}', 500)));

    await http.runWithClient(() async {
      final none = await HostApiService.getActiveDraft();
      expect(none['success'], true);
      expect(none['hasDraft'], false);
    }, () => MockClient((_) async => http.Response('{"success":true,"hasDraft":false}', 200)));
  });

  test('property photo upload rejects empty selection and attaches server paths at step 14', () async {
    HostRegistrationService.verifiedNewHostPhone = '+919876543210';
    final emptyRes = await HostApiService.uploadPropertyPhotos(files: [], propertyId: 'PROP-10293');
    expect(emptyRes['success'], false);

    final file = http.MultipartFile.fromBytes('photos', [1, 2, 3], filename: 'prop.jpg');
    await http.runWithClient(() async {
      final up = await HostApiService.uploadPropertyPhotos(files: [file], propertyId: 'PROP-10293');
      expect(up['success'], true);
      expect(up['photos'], ['/uploads/properties/prop-1.jpg']);

      final step14 = await HostApiService.saveWizardStep(
        step: 14,
        propertyId: 'PROP-10293',
        payload: {'images': up['photos']},
      );
      expect(step14['success'], true);
    }, () => MockClient((request) async {
          if (request.url.path.endsWith('/upload-photos')) {
            return http.Response(
              jsonEncode({'success': true, 'photos': ['/uploads/properties/prop-1.jpg']}),
              200,
            );
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['step'], 14);
          expect(body['images'], ['/uploads/properties/prop-1.jpg']);
          return http.Response('{"success":true,"propertyId":"PROP-10293"}', 200);
        }));
  });

  test('ambiguous initial property creation reconciles existing draft instead of duplicating', () async {
    HostRegistrationService.verifiedNewHostPhone = '+919876543210';
    await http.runWithClient(() async {
      final res = await HostApiService.saveWizardStep(
        step: 1,
        payload: {'category': 'Hotel'},
      );
      expect(res['success'], true);
      expect(res['reconciled'], true);
      expect(res['propertyId'], 'PROP-RECONCILED');
    }, () => MockClient((request) async {
          if (request.url.path.endsWith('/wizard/step')) {
            throw TimeoutException('Simulated timeout');
          }
          if (request.url.path.endsWith('/wizard/draft')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'hasDraft': true,
                'draft': {'propertyId': 'PROP-RECONCILED', 'type': 'Hotel'},
              }),
              200,
            );
          }
          return http.Response('{"success":false}', 404);
        }));
  });

  test('logout clears verifiedNewHostPhone, authToken, and metadata cache', () async {
    await SharedPreferences.getInstance().then((p) => p.setString('authToken', 'old-token'));
    HostRegistrationService.verifiedNewHostPhone = '+919876543210';

    await http.runWithClient(() async {
      await AuthService.logout();
    }, () => MockClient((_) async => http.Response('{"success":true}', 200)));

    expect(HostRegistrationService.verifiedNewHostPhone, isNull);
    expect(await AuthService.getToken(), isNull);
  });

  test('HostUpdatedPropertyDraft does not default listingScope before selection', () {
    const fresh = HostUpdatedPropertyDraft();
    expect(fresh.listingScope, '');
    expect(fresh.copyWith(listingCountMode: 'single').listingScope, 'SINGLE_UNIT');
    expect(fresh.copyWith(listingCountMode: 'multiple').listingScope, 'MULTIPLE_UNITS');
  });

  test('pre-JWT getActiveDraft omits stale user headers and rejects mismatched phone draft', () async {
    SharedPreferences.setMockInitialValues({
      'userId': 'OLD-USER-99',
      'driverId': 'D-OLD-99',
      'currentPhone': '+911111111111',
    });
    HostRegistrationService.verifiedNewHostPhone = '+919876543210';

    await http.runWithClient(() async {
      final res = await HostApiService.getActiveDraft(hostPhone: '+919876543210');
      expect(res['success'], true);
      expect(res['hasDraft'], false);
    }, () => MockClient((request) async {
          expect(request.headers.containsKey('Authorization'), false);
          expect(request.headers.containsKey('x-user-id'), false);
          expect(request.headers.containsKey('x-driver-id'), false);
          expect(request.headers.containsKey('x-phone'), false);
          expect(request.url.queryParameters['phone'], '+919876543210');
          expect(request.url.queryParameters['hostPhone'], '+919876543210');
          return http.Response(
            jsonEncode({
              'success': true,
              'hasDraft': true,
              'draft': {
                'propertyId': 'PROP-OLD',
                'title': 'blue eyes hotel',
                'hostPhone': '+911111111111',
              },
            }),
            200,
          );
        }));
  });

  HostPropertyInventory buildInventory({required String propertyId, required int unitsCount}) {
    return HostPropertyInventory.fromJson({
      'propertyId': propertyId,
      'propertyName': 'Blue Eyes Hotel',
      'unitsCount': unitsCount,
      'milestones': {
        'step1': {'title': 'Property details', 'isCompleted': true},
        'step2': {
          'title': 'Units',
          'isCompleted': unitsCount > 0,
          'units': List.generate(
            unitsCount,
            (i) => {
              'unitId': 'UNIT-${i + 1}',
              'unitName': 'Deluxe Room ${i + 1}',
              'unitKind': 'stay',
              'pricePerNight': 2500,
              'maxGuests': 2,
              'roomCount': 1,
            },
          ),
        },
        'step3': {'title': 'Verification & Invoicing', 'isCompleted': false},
      },
    }, propertyId);
  }

  testWidgets('Property Hub with 1+ units navigates to Step 3 (Invoicing), not Add Unit', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final draft = HostUpdatedPropertyDraft(
      propertyId: 'PROP-150',
      propertyName: 'Blue Eyes Hotel',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HostScreen15PropertyHub(
          draft: draft,
          loadInventory: (id) async => buildInventory(propertyId: id, unitsCount: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Complete & Publish Listing'));
    await tester.pumpAndSettle();

    expect(find.byType(HostScreen20Invoicing), findsOneWidget);
    expect(find.byType(HostScreen16UnitType), findsNothing);

    Navigator.of(tester.element(find.byType(HostScreen20Invoicing))).pop();
    await tester.pumpAndSettle();

    final addDetailsFinder = find.text('Add Details');
    await tester.ensureVisible(addDetailsFinder);
    await tester.tap(addDetailsFinder);
    await tester.pumpAndSettle();

    expect(find.byType(HostScreen20Invoicing), findsOneWidget);
    expect(find.byType(HostScreen16UnitType), findsNothing);
  });

  testWidgets('Property Hub with 0 units blocks Step 3 and prompts host to add a unit', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final draft = HostUpdatedPropertyDraft(
      propertyId: 'PROP-151',
      propertyName: 'Empty Hotel',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HostScreen15PropertyHub(
          draft: draft,
          loadInventory: (id) async => buildInventory(propertyId: id, unitsCount: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Complete & Publish Listing'));
    await tester.pumpAndSettle();

    expect(find.byType(HostScreen15PropertyHub), findsOneWidget);
    expect(find.byType(HostScreen20Invoicing), findsNothing);
    expect(find.byType(HostScreen16UnitType), findsNothing);
    expect(find.text('Please add at least one unit before proceeding to Step 3.'), findsOneWidget);
  });

  test('enterDashboard activates Host session with formatted phone mismatch and _id user field', () async {
    HostRegistrationService.verifiedNewHostPhone = '+91 9876543210';
    final draft = HostUpdatedPropertyDraft(
      propertyId: 'PROP-200',
      hostPhone: '9876543210',
    );

    await http.runWithClient(
      () => HostRegistrationService.enterDashboard(draft),
      () => MockClient((request) async {
        expect(request.url.path, '/api/auth/mobile/select-role');
        return http.Response(
          jsonEncode({
            'success': true,
            'canLogin': true,
            'token': 'host-jwt-200',
            'user': {'_id': 42, 'name': 'New Host'},
          }),
          200,
        );
      }),
    );

    expect(await AuthService.getToken(), 'host-jwt-200');
    expect(HostRegistrationService.verifiedNewHostPhone, isNull);
  });

  test('enterDashboard uses completionResponse token directly when present', () async {
    HostRegistrationService.verifiedNewHostPhone = '9876543210';
    final draft = HostUpdatedPropertyDraft(
      propertyId: 'PROP-201',
      hostPhone: '9876543210',
    );

    await HostRegistrationService.enterDashboard(
      draft,
      completionResponse: {
        'success': true,
        'token': 'completion-jwt-201',
        'user': {'id': 'USER-201'},
      },
    );

    expect(await AuthService.getToken(), 'completion-jwt-201');
    expect(HostRegistrationService.verifiedNewHostPhone, isNull);
  });

  testWidgets('HostScreen8LocationMap shows Where is your property, read-only India, and 6-digit postal code', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final draft = HostUpdatedPropertyDraft(propertyId: 'PROP-LOC-1');

    await tester.pumpWidget(
      MaterialApp(
        home: HostScreen8LocationMap(draft: draft),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Where is your property?'), findsOneWidget);
    expect(find.text('What is your property?'), findsNothing);
    expect(find.text('India'), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsNothing);

    final postalField = find.widgetWithText(TextField, 'Enter 6-digit postal code');
    await tester.ensureVisible(postalField);
    await tester.enterText(postalField, '50ab003399');
    await tester.pump();

    final tf = tester.widget<TextField>(postalField);
    expect(tf.controller?.text, '500033');
  });
}
