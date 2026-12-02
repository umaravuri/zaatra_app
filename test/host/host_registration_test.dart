import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaatra_app/models/host_updated_property_draft_model.dart';
import 'package:zaatra_app/services/host_registration_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const draft = HostUpdatedPropertyDraft(
      propertyId: 'P',
      hostPhone: '+910000000000',
      invoiceName: 'Test property',
      entityType: 'individual',
      isGstRegistered: false,
      owners: [
        {'firstName': 'Test', 'lastName': 'Owner', 'dob': '1990-01-01'}
      ],
      guestPaymentMethod: 'direct_cards',
      isLegitimateCertified: true,
      acceptedTerms: true);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HostRegistrationService.verifiedNewHostPhone = null;
  });
  for (final later in [true, false]) {
    test('new host saves individual details and completes openLater=$later',
        () async {
      HostRegistrationService.verifiedNewHostPhone = draft.hostPhone;
      final routes = <String>[];
      await http.runWithClient(() async {
        await HostRegistrationService.saveDetails(draft);
        final result = await HostRegistrationService.complete(
            draft, 'get_bookings_live', later);
        expect(result['property']['status'], 'pending');
        await HostRegistrationService.enterDashboard(draft);
      },
          () => MockClient((request) async {
                routes.add(request.url.path);
                final body = jsonDecode(request.body);
                if (request.url.path.endsWith('step3')) {
                  expect(
                      body['beneficialOwners'][0]['dateOfBirth'], '1990-01-01');
                  expect(body.containsKey('gstNumber'), false);
                  expect(body['hostPhone'], draft.hostPhone);
                  return http.Response('{"propertyId":"P","step3":{}}', 200);
                }
                if (request.url.path.endsWith('/complete')) {
                  expect(body['openLater'], later);
                  return http.Response(
                      jsonEncode({
                        'property': {
                          'propertyId': 'P',
                          'status': 'pending'
                        }
                      }),
                      200);
                }
                return http.Response(
                    '{"canLogin":true,"role":"host","token":"fixture","user":{"userId":"H"}}',
                    200);
              }));
      expect(routes, [
        '/api/hosts/properties/step3',
        '/api/hosts/properties/registration/complete',
        '/api/auth/mobile/select-role'
      ]);
      expect((await SharedPreferences.getInstance()).getString('authToken'),
          'fixture');
    });
  }
  test('business billing and GST are serialized only on the selected branch',
      () {
    final data = HostRegistrationService.details(draft.copyWith(
        entityType: 'business',
        invoiceAddressSame: false,
        billingAddress: {'street': 'Test street'},
        isGstRegistered: true,
        gstNumber: 'fixture',
        businessRep: {'legalName': 'Company', 'dob': '1990-01-02'}));
    expect(data['billingAddress']['street'], 'Test street');
    expect(data['businessDetails']['legalBusinessName'], 'Company');
    expect(data['businessRepresentative']['dateOfBirth'], '1990-01-02');
    expect(data.containsKey('beneficialOwners'), false);
    expect(data['gstNumber'], 'fixture');
  });
  test('old online payment drafts use the canonical payment mode', () {
    final data = HostRegistrationService.details(
        draft.copyWith(guestPaymentMethod: 'zaatra_payments'));
    expect(data['paymentMode'], 'online_zaatra');
    expect(HostRegistrationService.details(draft)['paymentMode'], 'direct_cards');
  });
  test('unverified phone and missing ID cannot authorize registration',
      () async {
    await expectLater(
        HostRegistrationService.saveDetails(draft), throwsStateError);
    await expectLater(
        HostRegistrationService.complete(
            draft.copyWith(propertyId: ''), 'manage_dashboard', false),
        throwsStateError);
  });
}
