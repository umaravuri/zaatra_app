import '../models/host_updated_property_draft_model.dart';
import 'api_service.dart';
import 'auth_service.dart';

class HostRegistrationService {
  // Only set for the current OTP-verified role selection. Never restored from preferences.
  static String? verifiedNewHostPhone;

  static bool _samePhone(String a, String b) {
    final digitsA = a.replaceAll(RegExp(r'[^0-9]'), '');
    final digitsB = b.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsA.isEmpty || digitsB.isEmpty) return false;
    final normA =
        digitsA.length >= 10 ? digitsA.substring(digitsA.length - 10) : digitsA;
    final normB =
        digitsB.length >= 10 ? digitsB.substring(digitsB.length - 10) : digitsB;
    return normA == normB;
  }

  static Map<String, dynamic>? _asStringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static Future<Map<String, dynamic>> _post(String route,
      HostUpdatedPropertyDraft draft, Map<String, dynamic> body) async {
    if (draft.propertyId.trim().isEmpty) {
      throw StateError('Save your property details before continuing.');
    }
    final newHost = verifiedNewHostPhone != null &&
        _samePhone(verifiedNewHostPhone!, draft.hostPhone);
    final token = await AuthService.getToken();
    if (!newHost && (token == null || token.isEmpty)) {
      throw StateError('Verify your mobile number and select Host again.');
    }
    return ApiService.post(
            route,
            {
              'propertyId': draft.propertyId,
              if (newHost) 'hostPhone': draft.hostPhone,
              ...body
            },
            token: token)
        .timeout(const Duration(seconds: 30));
  }

  static Map<String, dynamic> details(HostUpdatedPropertyDraft d) {
    final rep = d.businessRep;
    return {
      'legalName': d.invoiceName,
      'sameAddressAsProperty': d.invoiceAddressSame,
      if (!d.invoiceAddressSame) 'billingAddress': d.billingAddress,
      'entityType': d.entityType,
      if (d.entityType == 'business') ...{
        'businessRepresentative': {
          'firstName': rep['firstName'],
          'dateOfBirth': rep['dob'],
          'designation': rep['designation'],
          'mobileNumber': rep['mobile'],
          'email': rep['email']
        },
        'businessDetails': {
          'legalBusinessName': rep['legalName'],
          'businessType': rep['businessType']
        },
      } else
        'beneficialOwners': [
          for (final owner in d.owners)
            {
              'firstName': owner['firstName'],
              'lastName': owner['lastName'],
              'dateOfBirth': owner['dob']
            }
        ],
      'isGstRegistered': d.isGstRegistered,
      if (d.isGstRegistered) 'gstNumber': d.gstNumber,
      'panNumber': d.panNumber,
      'paymentMode': d.guestPaymentMethod == 'zaatra_payments'
          ? 'online_zaatra'
          : d.guestPaymentMethod,
    };
  }

  static Future<void> saveDetails(HostUpdatedPropertyDraft d) async {
    final res = await _post('/hosts/properties/step3', d, details(d));
    if (res['success'] != true ||
        res['propertyId'] != d.propertyId ||
        res['step3'] is! Map) {
      throw StateError('Could not confirm your final setup details.');
    }
  }

  static Future<Map<String, dynamic>> complete(
      HostUpdatedPropertyDraft d, String mode, bool later) async {
    final res = await _post('/hosts/properties/registration/complete', d, {
      'launchMode': mode,
      'certifiedLegitimateBusiness': d.isLegitimateCertified,
      'agreedToTerms': d.acceptedTerms,
      'openLater': later
    });
    final prop = res['property'];
    if (res['success'] != true ||
        prop is! Map ||
        prop['propertyId'] != d.propertyId ||
        !['listed', 'pending'].contains(prop['status'])) {
      throw StateError(
          'Registration was not confirmed. Check the property status before trying again.');
    }
    return res;
  }

  static Future<void> enterDashboard(
    HostUpdatedPropertyDraft d, {
    Map<String, dynamic>? completionResponse,
  }) async {
    final completionToken = completionResponse?['token']?.toString();
    if (completionToken != null && completionToken.isNotEmpty) {
      final user = _asStringMap(completionResponse?['user']);
      final userId =
          (user?['userId'] ?? user?['id'] ?? user?['_id'])?.toString();
      await AuthService.createSession(
        token: completionToken,
        role: 'host',
        phone: d.hostPhone,
        userId: userId,
        hostId: userId,
        userProfile: user,
        preserveExistingLoginTime: false,
      );
      verifiedNewHostPhone = null;
      return;
    }

    if (verifiedNewHostPhone != null &&
        _samePhone(verifiedNewHostPhone!, d.hostPhone)) {
      final res =
          await AuthService.selectRoleMobile(phone: d.hostPhone, role: 'host');
      final token = res['token']?.toString();
      if (res['success'] != true ||
          res['canLogin'] != true ||
          res['role'] != 'host' ||
          token == null ||
          token.isEmpty) {
        throw StateError(
            'Could not start the Host session. Try Go Home again.');
      }
      final user = _asStringMap(res['user']);
      final userId =
          (user?['userId'] ?? user?['id'] ?? user?['_id'])?.toString();
      await AuthService.createSession(
          token: token,
          role: 'host',
          phone: d.hostPhone,
          userId: userId,
          hostId: userId,
          userProfile: user,
          preserveExistingLoginTime: false);
      verifiedNewHostPhone = null;
    } else if ((await AuthService.getToken())?.isNotEmpty != true) {
      throw StateError('Sign in as a Host to open the dashboard.');
    }
  }
}
