import 'dart:async';
import 'dart:convert';
import 'package:zaatra_app/views/screens/host_updated/host_listing_editor.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zaatra_app/views/screens/host_updated/host_listing_details.dart';
import 'package:zaatra_app/views/screens/host_updated/host_listings_screen.dart';
import 'package:zaatra_app/views/screens/host_updated/host_screen_16_unit_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaatra_app/services/host_listing_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'authToken': 'fixture'}));

  testWidgets('pending listings show admin verification with no publish action',
      (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          home: HostListingsScreen(onAdd: () async {})));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pending Admin Verification'), findsOneWidget);
      await tester.tap(find.text('Pending property'));
      await tester.pumpAndSettle();
      expect(find.text('Publish listing'), findsNothing);
    }, () => MockClient((request) async {
      if (request.url.path == '/api/hosts/properties') {
        return http.Response(
            '{"properties":[{"propertyId":"P","title":"Pending property","status":"pending"}]}',
            200);
      }
      return http.Response('{"property":{"propertyId":"P","status":"pending","units":[]}}', 200);
    }));
  });

  test('reads the host list and prevents Host publication',
      () async {
    final calls = <String>[];
    await http.runWithClient(() async {
      final listings = await HostListingService.load();
      expect(listings[0].city, isNull);
      await expectLater(
          HostListingService.publish(listings.first), throwsStateError);
      await expectLater(
          HostListingService.publish(listings.last), throwsStateError);
    },
        () => MockClient((request) async {
              calls.add('${request.method} ${request.url.path}');
              expect(request.headers['Authorization'], 'Bearer fixture');
              if (request.method == 'GET') {
                return http.Response(
                    jsonEncode({
                      'properties': [
                        {'propertyId': 'A', 'status': 'listed'},
                        {'propertyId': 'B', 'status': 'pending'}
                      ]
                    }),
                    200);
              }
              expect(jsonDecode(request.body), {'propertyId': 'B'});
              return http.Response(
                  '{"success":true,"property":{"propertyId":"B","status":"listed"}}',
                  200);
            }));
    expect(calls, ['GET /api/hosts/properties']);
  });

  test('pause and reactivate send only status and reject draft transitions',
      () async {
    for (final state in {'listed': 'inactive', 'inactive': 'listed'}.entries) {
      final listing =
          HostListing.fromJson({'propertyId': 'B', 'status': state.key});
      await http.runWithClient(
          () => HostListingService.changeAvailability(listing),
          () => MockClient((request) async {
                expect(request.method, 'PATCH');
                expect(request.url.path, '/api/properties/B/status');
                expect(jsonDecode(request.body), {'status': state.value});
                return http.Response(
                    jsonEncode({
                      'property': {'propertyId': 'B', 'status': state.value}
                    }),
                    200);
              }));
    }
    await expectLater(
        HostListingService.changeAvailability(
            HostListing.fromJson({'propertyId': 'D', 'status': 'draft'})),
        throwsStateError);
  });
  test(
      'distinguishes a valid empty list from missing, duplicate, or unauthorized data',
      () async {
    for (final response in [
      http.Response('{"properties":[]}', 200),
      http.Response('{}', 200),
      http.Response(
          '{"properties":[{"propertyId":"A","status":"listed"},{"propertyId":"A","status":"pending"}]}',
          200),
      http.Response('{}', 401),
    ]) {
      await http.runWithClient(() async {
        final result = HostListingService.load();
        if (response.body == '{"properties":[]}') {
          expect(await result, isEmpty);
        } else {
          await expectLater(result, throwsA(anything));
        }
      }, () => MockClient((_) async => response));
    }
  });
  test(
      'detail and partial edit target the selected property and preserve units',
      () async {
    final listing =
        HostListing.fromJson({'propertyId': 'B', 'status': 'listed'});
    final property = <String, dynamic>{
      'propertyId': 'B',
      'title': 'Original',
      'units': [
        {
          'unitId': 'U',
          'listingPurpose': 'stay',
          'photos': ['fixture']
        }
      ]
    };
    final calls = <String>[];
    await http.runWithClient(() async {
      expect((await HostListingService.details(listing))['title'], 'Original');
      final saved =
          await HostListingService.update(listing, {'title': 'Updated'});
      expect(saved['units'], property['units']);
      await expectLater(HostListingService.update(listing, {'units': []}),
          throwsArgumentError);
      await expectLater(HostListingService.update(listing, {'propertyId': 'C'}),
          throwsArgumentError);
    },
        () => MockClient((request) async {
              calls.add(request.method);
              expect(request.url.path, '/api/properties/B');
              expect(request.headers['Authorization'], 'Bearer fixture');
              if (request.method == 'PUT') {
                expect(jsonDecode(request.body), {'title': 'Updated'});
                property['title'] = 'Updated';
              }
              return http.Response(jsonEncode({'property': property}), 200);
            }));
    expect(calls, ['GET', 'PUT']);
  });

  test(
      'rejects invalid identity, mismatched detail, expired and absent sessions',
      () async {
    expect(() => HostListing.fromJson({'propertyId': '', 'status': 'listed'}),
        throwsFormatException);
    final listing =
        HostListing.fromJson({'propertyId': 'B', 'status': 'listed'});
    for (final response in [
      http.Response('{"property":{"propertyId":"C"}}', 200),
      http.Response('{}', 401)
    ]) {
      await http.runWithClient(
          () => expectLater(
              HostListingService.details(listing), throwsStateError),
          () => MockClient((_) async => response));
    }
    SharedPreferences.setMockInitialValues({});
    await expectLater(HostListingService.details(listing), throwsStateError);
  });
  testWidgets(
      'add unit opens a clean draft for the selected existing property and skips wizard entry',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final handler = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.exception.toString().contains('google_fonts')) {
        handler?.call(details);
      }
    };
    addTearDown(() => FlutterError.onError = handler);
    final listing =
        HostListing.fromJson({'propertyId': 'B', 'status': 'listed'});
    final methods = <String>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: HostListingDetails(
                      listing: listing, revision: 0, refresh: () async {})))));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add unit'));
      await tester.pumpAndSettle();
      final form = tester
          .widget<HostScreen16UnitType>(find.byType(HostScreen16UnitType));
      expect(form.draft.propertyId, 'B');
      expect(form.draft.units, isEmpty);
      expect(form.returnToHub && form.managingListing, isTrue);
      expect(methods, everyElement('GET'));
    },
        () => MockClient((request) async {
              methods.add(request.method);
              if (request.url.path.endsWith('/B')) {
                return http.Response(
                    '{"property":{"propertyId":"B","units":[{"unitId":"OLD","listingPurpose":"event"}]}}',
                    200);
              }
              return http.Response('{}', 200);
            }));
  });
  testWidgets(
      'editor prepopulates title and guards a pending update against duplicate taps',
      (tester) async {
    final listing =
        HostListing.fromJson({'propertyId': 'B', 'status': 'listed'});
    final property = {'propertyId': 'B', 'title': 'Original'};
    final response = Completer<http.Response>();
    var writes = 0;
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          home: HostListingEditor(listing: listing, property: property)));
      await tester.pumpAndSettle();
      expect(find.text('Original'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Updated');
      await tester.pump();
      final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save changes'));
      button.onPressed!();
      button.onPressed!();
      await tester.pump();
      expect(writes, 1);
      response.complete(http.Response('{}', 403));
      await tester.pumpAndSettle();
      expect(
          find.textContaining('Save could not be confirmed'), findsOneWidget);
      expect(find.text('Updated'), findsOneWidget);
    },
        () => MockClient((request) async {
              if (request.method == 'PUT') {
                writes++;
                return response.future;
              }
              return http.Response(jsonEncode({'property': property}), 200);
            }));
  });
}
