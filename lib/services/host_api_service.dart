import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/host_static_data.dart';
import '../models/host_booking_model.dart';
import '../models/host_property_inventory.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'host_registration_service.dart';

/// Centralized service handling the host-side backend APIs.
///
/// While [useStaticData] is true every method returns sample data from
/// [HostStaticData] and never touches the network. Set it to false when the
/// real APIs are integrated (then delete lib/data/host_static_data.dart).
///
/// In live mode a failed call returns `{'success': false, 'message': ...}` so
/// callers can show a real error; it never pretends to have succeeded.
class HostApiService {
  HostApiService._();

  /// Set to false to hit live backend APIs via ApiService.
  static bool useStaticData = false;

  // Cached in-memory metadata
  static Map<String, dynamic>? _cachedMetadata;

  /// Clears cached reference metadata (call on logout or account switch).
  static void clearMetadataCache() => _cachedMetadata = null;

  /// Small delay so loading states are visible while running on static data.
  static Future<void> _staticDelay() =>
      Future<void>.delayed(const Duration(milliseconds: 250));

  static Map<String, dynamic> _failure(String api, Object? error) {
    debugPrint('HostApiService: $api failed: $error');
    return {'success': false, 'message': error?.toString() ?? 'Request failed'};
  }

  // ---------------------------------------------------------------------------
  // 1. Host Mobile Dashboard (Screen 1)
  // GET /api/hosts/dashboard?period=this_month
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> getDashboard({
    String period = 'this_month',
    String? hostId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.dashboard(period); // STATIC
    }

    try {
      final queryParams = <String, String>{
        'period': period,
        if (hostId != null && hostId.isNotEmpty) 'hostId': hostId,
      };
      final queryString = Uri(queryParameters: queryParams).query;

      final res = await ApiService.get('/hosts/dashboard?$queryString');
      if (res['success'] == true) {
        final dash = res['dashboard'] ??
            (res['data'] is Map ? (res['data']['dashboard'] ?? res['data']) : null);
        if (dash is Map) {
          return {...res, 'dashboard': Map<String, dynamic>.from(dash)};
        }
      }

      // Try alternate endpoint
      final altRes = await ApiService.get('/hosts/home?$queryString');
      if (altRes['success'] == true) {
        final dash = altRes['dashboard'] ??
            (altRes['data'] is Map ? (altRes['data']['dashboard'] ?? altRes['data']) : null);
        if (dash is Map) {
          return {...altRes, 'dashboard': Map<String, dynamic>.from(dash)};
        }
      }
      return _failure('getDashboard', res['message'] ?? altRes['message']);
    } catch (e) {
      return _failure('getDashboard', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 2. Reference Metadata for Listing Wizard
  // GET /api/hosts/properties/metadata
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> getPropertiesMetadata({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedMetadata != null) {
      return {'success': true, 'metadata': _cachedMetadata};
    }

    if (useStaticData) {
      await _staticDelay();
      _cachedMetadata = HostStaticData.propertiesMetadata(); // STATIC
      return {'success': true, 'metadata': _cachedMetadata};
    }

    try {
      final res = await ApiService.get('/hosts/properties/metadata');
      if (res['success'] == true && res['metadata'] != null) {
        _cachedMetadata = Map<String, dynamic>.from(res['metadata']);
        return res;
      }
      return _failure('getPropertiesMetadata', res['message']);
    } catch (e) {
      return _failure('getPropertiesMetadata', e);
    }
  }

  /// GET /api/hosts/property-types
  static Future<Map<String, dynamic>> getPropertyTypes() async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.propertyTypes();
    }
    try {
      final res = await ApiService.get('/hosts/property-types', omitAuth: true)
          .timeout(const Duration(seconds: 20));
      if (res['success'] == true && res['propertyTypes'] is List) {
        return res;
      }
      return _failure(
        'getPropertyTypes',
        res['message'] ?? 'Could not load property types.',
      );
    } catch (e) {
      return _failure('getPropertyTypes', e);
    }
  }

  static Future<HostReferenceMetadata> getReferenceMetadata({bool forceRefresh = false}) async {
    final response = await getPropertiesMetadata(forceRefresh: forceRefresh);
    if (response['success'] != true) throw StateError('Could not load listing choices.');
    return HostReferenceMetadata.fromJson(response['metadata']);
  }

  static Future<({String? token, String? hostPhone})> _resolveOnboardingAuth({String? hostPhone}) async {
    if (useStaticData) {
      throw StateError('Operation requires live data.');
    }
    final verified = HostRegistrationService.verifiedNewHostPhone?.trim();
    if (verified != null && verified.isNotEmpty) {
      if (hostPhone != null && hostPhone.trim().isNotEmpty && hostPhone.trim() != verified) {
        throw StateError('Verify your mobile number and select Host again.');
      }
      return (token: null, hostPhone: verified);
    }
    final token = await AuthService.getToken();
    if (token != null && token.isNotEmpty) {
      return (token: token, hostPhone: null);
    }
    throw StateError('Verify your mobile number and select Host again.');
  }

  static Future<Json> calculateStayPricing(Json inputs) async {
    final auth = await _resolveOnboardingAuth();
    final body = <String, dynamic>{
      ...inputs,
      if (auth.hostPhone != null) 'hostPhone': auth.hostPhone,
    };
    final result = await ApiService.post('/hosts/properties/units/calculate-pricing',
        body, token: auth.token, omitAuth: auth.token == null).timeout(const Duration(seconds: 20));
    final quote = result['calculation'];
    if (result['success'] != true || quote is! Json ||
        quote['commissionPercent'] is! num || quote['netEarnings'] is! num ||
        quote['nonRefundablePrice'] is! num || quote['ratePlanByOccupancy'] is! List ||
        !(quote['ratePlanByOccupancy'] as List).every((row) => row is Json && row['guests'] is num && row['price'] is num)) {
      final msg = result['message']?.toString().trim();
      throw StateError(msg != null && msg.isNotEmpty ? msg : 'Could not calculate stay pricing.');
    }
    return quote;
  }

  static Future<Json> calculateEventPricing(Json inputs) async {
    final auth = await _resolveOnboardingAuth();
    final body = <String, dynamic>{
      ...inputs,
      if (auth.hostPhone != null) 'hostPhone': auth.hostPhone,
    };
    final response = await ApiService.post(
      '/hosts/properties/units/calculate-event-pricing',
      body,
      token: auth.token,
      omitAuth: auth.token == null,
    ).timeout(const Duration(seconds: 20));
    final quote = response['calculation'];
    if (response['success'] != true || quote is! Json ||
        quote['commissionPercent'] is! num || quote['netEarnings'] is! num ||
        quote['standardRatePlans'] is! List ||
        !(quote['standardRatePlans'] as List).every((row) =>
            row is Json && row['eventCombo'] is String && row['guestPay'] is num)) {
      final msg = response['message']?.toString().trim();
      throw StateError(msg != null && msg.isNotEmpty ? msg : 'Could not calculate event pricing.');
    }
    return quote;
  }

  static Future<List<String>> uploadStayPhotos(List<dynamic> files) =>
      uploadUnitPhotos(files);

  static Future<List<String>> uploadUnitPhotos(List<dynamic> files) async {
    if (files.length > 15) throw StateError('Select at most 15 photos.');
    final auth = await _resolveOnboardingAuth();
    final result = await ApiService.uploadMultipart(
      '/hosts/properties/units/upload-photos',
      fieldName: 'photos',
      files: files,
      token: auth.token,
      omitAuth: auth.token == null,
      fields: auth.hostPhone != null ? {'hostPhone': auth.hostPhone!} : null,
    ).timeout(const Duration(seconds: 60));
    final paths = result['photos'];
    if (result['success'] != true || paths is! List || paths.length != files.length ||
        !paths.every((path) => path is String && path.isNotEmpty)) {
      throw StateError('Room photos could not be uploaded.');
    }
    return paths.cast<String>();
  }

  static Future<String> createStayUnit(Json payload) => _createUnit('/hosts/properties/units', payload);
  static Future<String> createEventUnit(Json payload) => _createUnit('/hosts/properties/units/event', payload);

  static Future<String> _createUnit(String route, Json payload) async {
    if (payload['propertyId'] is! String || (payload['propertyId'] as String).trim().isEmpty) {
      throw StateError('Save the property draft before adding rooms.');
    }
    final auth = await _resolveOnboardingAuth();
    final body = <String, dynamic>{
      ...payload,
      if (auth.hostPhone != null) 'hostPhone': auth.hostPhone,
    };
    final response = await ApiService.post(route, body, token: auth.token, omitAuth: auth.token == null)
        .timeout(const Duration(seconds: 30), onTimeout: () => <String, dynamic>{});
    final unit = response['unit'];
    if (response['success'] == true && unit is Json &&
        unit['unitId'] is String && (unit['unitId'] as String).isNotEmpty) {
      return unit['unitId'];
    }
    final status = response['statusCode'];
    if (status is int && status >= 400 && status < 500 && status != 408 && status != 409) {
      throw StateError('Unit was rejected. Review your details and Host session.');
    }
    if (payload['listingPurpose'] == 'event') throw const UnconfirmedEventCreation();
    throw const UnconfirmedStayCreation();
  }

  static Future<HostPropertyInventory> getPropertyInventory(String propertyId) async {
    if (propertyId.trim().isEmpty) throw ArgumentError('Property ID required.');
    final auth = await _resolveOnboardingAuth();
    final query = auth.hostPhone != null
        ? '?hostPhone=${Uri.encodeComponent(auth.hostPhone!)}'
        : '';
    final response = await ApiService.get(
      '/hosts/properties/${Uri.encodeComponent(propertyId)}/units$query',
      token: auth.token,
      omitAuth: auth.token == null,
    );
    if (response['success'] != true) throw StateError('Could not load property inventory.');
    return HostPropertyInventory.fromJson(response, propertyId);
  }

  // ---------------------------------------------------------------------------
  // 3. Wizard Step Save API
  // POST /api/hosts/properties/wizard/step
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> saveWizardStep({
    required int step,
    Map<String, dynamic>? stepData,
    Map<String, dynamic>? payload,
    String? propertyId,
    String? hostPhone,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.wizardStep(step: step, propertyId: propertyId); // STATIC
    }

    late final ({String? token, String? hostPhone}) auth;
    try {
      auth = await _resolveOnboardingAuth(hostPhone: hostPhone);
    } on StateError catch (e) {
      return _failure('saveWizardStep', e.message);
    }

    final effectiveData = stepData ?? payload ?? <String, dynamic>{};
    final cleanPropId = propertyId?.trim() ?? '';
    final isInitialCreate = cleanPropId.isEmpty;
    final body = <String, dynamic>{
      'step': step,
      if (!isInitialCreate) 'propertyId': cleanPropId,
      if (auth.hostPhone != null) 'hostPhone': auth.hostPhone,
      ...effectiveData,
    };

    try {
      final res = await ApiService.post(
        '/hosts/properties/wizard/step',
        body,
        token: auth.token,
        omitAuth: auth.token == null,
      ).timeout(const Duration(seconds: 25));

      if (res['success'] == true) {
        final returnedPropId = (res['propertyId'] ??
                (res['property'] is Map ? res['property']['propertyId'] : null))
            ?.toString()
            .trim() ??
            '';
        if (isInitialCreate && returnedPropId.isEmpty) {
          return _failure('saveWizardStep', 'Server did not return a valid propertyId.');
        }
        return {
          ...res,
          if (returnedPropId.isNotEmpty) 'propertyId': returnedPropId,
        };
      }

      // If network error/timeout without an HTTP status during initial creation, reconcile draft
      if (isInitialCreate && res['statusCode'] == null) {
        final reconciled = await _reconcileCreatedDraft(
          hostPhone: auth.hostPhone,
          category: effectiveData['category']?.toString(),
        );
        if (reconciled != null) return reconciled;
        return {
          ..._failure('saveWizardStep', res['message'] ?? 'Property creation could not be confirmed.'),
          'ambiguousCreation': true,
        };
      }

      return _failure('saveWizardStep', res['message']);
    } on TimeoutException {
      if (isInitialCreate) {
        final reconciled = await _reconcileCreatedDraft(
          hostPhone: auth.hostPhone,
          category: effectiveData['category']?.toString(),
        );
        if (reconciled != null) return reconciled;
        return {
          ..._failure('saveWizardStep', 'Request timed out. Please check your drafts before retrying.'),
          'ambiguousCreation': true,
        };
      }
      return _failure('saveWizardStep', 'Request timed out.');
    } catch (e) {
      return _failure('saveWizardStep', e);
    }
  }

  static Future<Map<String, dynamic>?> _reconcileCreatedDraft({
    String? hostPhone,
    String? category,
  }) async {
    try {
      final draftRes = await getActiveDraft(hostPhone: hostPhone);
      if (draftRes['success'] == true &&
          draftRes['hasDraft'] == true &&
          draftRes['draft'] is Map) {
        final d = Map<String, dynamic>.from(draftRes['draft'] as Map);
        final id = (d['propertyId'] ?? '').toString().trim();
        final draftCat = (d['type'] ?? d['propertyType'] ?? d['category'] ?? '').toString().trim();
        if (id.isNotEmpty &&
            (category == null ||
                category.isEmpty ||
                draftCat.isEmpty ||
                draftCat.toLowerCase() == category.toLowerCase())) {
          return {
            'success': true,
            'reconciled': true,
            'propertyId': id,
            'property': d,
          };
        }
      }
    } catch (_) {}
    return null;
  }

  // ---------------------------------------------------------------------------
  // 4. Create Custom Facility from Dialog Box (Screen 11 / 12)
  // POST /api/hosts/properties/metadata/facilities
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> createCustomFacility({
    required String name,
    required String provisionType,
    double extraCharge = 0.0,
    String? propertyId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.customFacility( // STATIC
        name: name,
        provisionType: provisionType,
        extraCharge: extraCharge,
      );
    }

    late final ({String? token, String? hostPhone}) auth;
    try {
      auth = await _resolveOnboardingAuth();
    } on StateError catch (e) {
      return _failure('createCustomFacility', e.message);
    }

    final body = {
      'name': name,
      'provisionType': provisionType,
      'extraCharge': extraCharge,
      if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
      if (auth.hostPhone != null) 'hostPhone': auth.hostPhone,
    };

    try {
      final res = await ApiService.post('/hosts/properties/metadata/facilities', body, token: auth.token, omitAuth: auth.token == null);
      if (res['success'] == true) return res;
      return _failure('createCustomFacility', res['message']);
    } catch (e) {
      return _failure('createCustomFacility', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 5. Add Additional Spoken Language (Screen 13)
  // POST /api/hosts/properties/metadata/languages
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> addCustomLanguage({
    required String language,
    String? propertyId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.customLanguage(language); // STATIC
    }

    late final ({String? token, String? hostPhone}) auth;
    try {
      auth = await _resolveOnboardingAuth();
    } on StateError catch (e) {
      return _failure('addCustomLanguage', e.message);
    }

    final body = {
      'language': language,
      if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
      if (auth.hostPhone != null) 'hostPhone': auth.hostPhone,
    };

    try {
      final res = await ApiService.post('/hosts/properties/metadata/languages', body, token: auth.token, omitAuth: auth.token == null);
      if (res['success'] == true) return res;
      return _failure('addCustomLanguage', res['message']);
    } catch (e) {
      return _failure('addCustomLanguage', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 6. Upload Property Photos (Screen 18)
  // POST /api/hosts/properties/upload-photos
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> uploadPropertyPhotos({
    List<dynamic>? files,
    String? propertyId,
    String? hostPhone,
  }) async {
    final effectiveFiles = files ?? <dynamic>[];
    if (effectiveFiles.isEmpty) {
      return _failure('uploadPropertyPhotos', 'Please select at least one photo.');
    }
    if (effectiveFiles.length > 15) {
      return _failure('uploadPropertyPhotos', 'Select at most 15 photos.');
    }

    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.uploadedPhotos(effectiveFiles.length); // STATIC
    }

    late final ({String? token, String? hostPhone}) auth;
    try {
      auth = await _resolveOnboardingAuth(hostPhone: hostPhone);
    } on StateError catch (e) {
      return _failure('uploadPropertyPhotos', e.message);
    }

    try {
      final fields = <String, String>{
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (auth.hostPhone != null) 'hostPhone': auth.hostPhone!,
      };

      final res = await ApiService.uploadMultipart(
        '/hosts/properties/upload-photos',
        fieldName: 'photos',
        files: effectiveFiles,
        fields: fields.isNotEmpty ? fields : null,
        token: auth.token,
        omitAuth: auth.token == null,
      ).timeout(const Duration(seconds: 60));

      final photos = res['photos'];
      if (res['success'] == true &&
          photos is List &&
          photos.length == effectiveFiles.length &&
          photos.every((p) => p is String && p.isNotEmpty)) {
        return {
          'success': true,
          'count': photos.length,
          'photos': List<String>.from(photos),
        };
      }
      return _failure('uploadPropertyPhotos', res['message'] ?? 'Property photos could not be uploaded.');
    } catch (e) {
      return _failure('uploadPropertyPhotos', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 7. Resume / Fetch Active Property Draft
  // GET /api/hosts/properties/wizard/draft
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> getActiveDraft({
    String? propertyId,
    String? hostPhone,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.activeDraft(); // STATIC
    }

    late final ({String? token, String? hostPhone}) auth;
    try {
      auth = await _resolveOnboardingAuth(hostPhone: hostPhone);
    } on StateError catch (e) {
      return _failure('getActiveDraft', e.message);
    }

    try {
      final queryParams = <String, String>{
        if (propertyId != null && propertyId.trim().isNotEmpty) 'propertyId': propertyId.trim(),
        if (auth.hostPhone != null) 'phone': auth.hostPhone!,
        if (auth.hostPhone != null) 'hostPhone': auth.hostPhone!,
      };
      final query = queryParams.isEmpty ? '' : '?${Uri(queryParameters: queryParams).query}';
      final res = await ApiService.get(
        '/hosts/properties/wizard/draft$query',
        token: auth.token,
        omitAuth: auth.token == null,
      );
      if (res['success'] == true) {
        bool hasDraft = res['hasDraft'] == true ||
            (res['hasDraft'] == null && res['hasActiveDraft'] == true);
        // Guard against backend returning another user's draft during pre-JWT onboarding
        if (hasDraft && auth.hostPhone != null && res['draft'] is Map) {
          final d = res['draft'] as Map;
          final draftPhone = (d['hostPhone'] ?? d['phone'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
          final reqPhone = auth.hostPhone!.replaceAll(RegExp(r'[^0-9]'), '');
          final draftTen = draftPhone.length >= 10 ? draftPhone.substring(draftPhone.length - 10) : draftPhone;
          final reqTen = reqPhone.length >= 10 ? reqPhone.substring(reqPhone.length - 10) : reqPhone;
          if (draftTen.isNotEmpty && reqTen.isNotEmpty && draftTen != reqTen) {
            hasDraft = false;
          }
        }
        return {
          ...res,
          'hasDraft': hasDraft,
        };
      }
      return _failure('getActiveDraft', res['message']);
    } catch (e) {
      return _failure('getActiveDraft', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 8. Final Listing Publication (Screen 24 / Completion)
  // POST /api/hosts/properties/publish
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> publishProperty({
    required String propertyId,
    required double price,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.published(propertyId: propertyId, price: price); // STATIC
    }

    final body = {
      'propertyId': propertyId,
      'price': price,
    };

    try {
      final res = await ApiService.post('/hosts/properties/publish', body);
      if (res['success'] == true) return res;
      return _failure('publishProperty', res['message']);
    } catch (e) {
      return _failure('publishProperty', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 9. Get Host's Properties List ("Property" Tab)
  // GET /api/hosts/properties
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> getHostProperties() async {
    if (useStaticData) {
      await _staticDelay();
      final list = HostStaticData.properties(); // STATIC
      return {'success': true, 'count': list.length, 'properties': list};
    }

    try {
      final res = await ApiService.get('/hosts/properties');
      if (res['success'] == true && res['properties'] != null) return res;
      return _failure('getHostProperties', res['message']);
    } catch (e) {
      return _failure('getHostProperties', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 10. Bookings (list, detail, payments, OTP, review, cancel, offline booking)
  // ---------------------------------------------------------------------------

  /// GET /api/hosts/bookings?status=active|upcoming|completed|cancelled
  static Future<Map<String, dynamic>> getBookings(String status) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.bookings(status); // STATIC
    }
    try {
      final res = await ApiService.get('/hosts/bookings?status=$status');
      if (res['success'] == true && res['bookings'] != null) return res;
      return _failure('getBookings', res['message']);
    } catch (e) {
      return _failure('getBookings', e);
    }
  }

  /// GET /api/hosts/bookings/:id
  static Future<Map<String, dynamic>> getBooking(String id) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.booking(id); // STATIC
    }
    try {
      final res = await ApiService.get('/hosts/bookings/$id');
      if (res['success'] == true && res['booking'] != null) return res;
      return _failure('getBooking', res['message']);
    } catch (e) {
      return _failure('getBooking', e);
    }
  }

  /// POST /api/hosts/bookings/:id/payments   kind: 'advance' | 'balance'
  static Future<Map<String, dynamic>> collectPayment({
    required String bookingId,
    required String kind,
    required String method,
    required double amount,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.collectPayment( // STATIC
        id: bookingId,
        kind: kind,
        method: method,
        amount: amount,
      );
    }
    try {
      final res = await ApiService.post('/hosts/bookings/$bookingId/payments', {
        'kind': kind,
        'method': method,
        'amount': amount,
      });
      if (res['success'] == true) return res;
      return _failure('collectPayment', res['message']);
    } catch (e) {
      return _failure('collectPayment', e);
    }
  }

  /// GET /api/hosts/payments/history?status=&bookingId=
  static Future<Map<String, dynamic>> getPaymentHistory({
    String? status,
    String? bookingId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return {'success': true, 'payments': const <Map<String, dynamic>>[]};
    }
    try {
      final params = <String, String>{};
      if (status != null && status.isNotEmpty && status != 'all') {
        params['status'] = status;
      }
      if (bookingId != null && bookingId.isNotEmpty) {
        params['bookingId'] = bookingId;
      }
      final q = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
      final res = await ApiService.get('/hosts/payments/history$q');
      if (res['success'] == true &&
          (res['payments'] is List || res['paymentHistory'] is List)) {
        final raw = (res['payments'] ?? res['paymentHistory']) as List;
        return {
          ...res,
          'payments': raw
              .whereType<Map>()
              .map((e) => HostPaymentRecord.fromMap(Map<String, dynamic>.from(e)))
              .toList(),
        };
      }
      return _failure('getPaymentHistory', res['message']);
    } catch (e) {
      return _failure('getPaymentHistory', e);
    }
  }

  /// POST /api/hosts/bookings/:id/trigger-otp   otpNumber: 1 or 2
  /// Triggers OTP 1 or OTP 2 so the customer receives the 4-digit code via
  /// Socket.IO (`booking:otp_triggered`) and push (`OTP_TRIGGERED`).
  /// Never returns the OTP code to the host.
  static Future<Map<String, dynamic>> triggerBookingOtp({
    required String bookingId,
    required int otpNumber,
  }) async {
    try {
      final res = await ApiService.post('/hosts/bookings/$bookingId/trigger-otp', {
        'otpNumber': otpNumber,
      });
      if (res['success'] == true) return res;
      return _failure('triggerBookingOtp', res['message']);
    } catch (e) {
      return _failure('triggerBookingOtp', e);
    }
  }

  /// POST /api/hosts/bookings/:id/otp   otpNumber: 1 (check-in) or 2 (completion)
  static Future<Map<String, dynamic>> verifyBookingOtp({
    required String bookingId,
    required int otpNumber,
    required String otp,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.verifyOtp(id: bookingId, otpNumber: otpNumber, otp: otp); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/bookings/$bookingId/otp', {
        'otpNumber': otpNumber,
        'otp': otp,
      });
      if (res['success'] == true) return res;
      return _failure('verifyBookingOtp', res['message']);
    } catch (e) {
      return _failure('verifyBookingOtp', e);
    }
  }

  /// POST /api/hosts/bookings/:id/review
  static Future<Map<String, dynamic>> submitCustomerReview({
    required String bookingId,
    required Map<String, int> ratings,
    String comment = '',
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.submitReview(id: bookingId, ratings: ratings, comment: comment); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/bookings/$bookingId/review', {
        'ratings': ratings,
        'comment': comment,
      });
      if (res['success'] == true) return res;
      return _failure('submitCustomerReview', res['message']);
    } catch (e) {
      return _failure('submitCustomerReview', e);
    }
  }

  /// POST /api/hosts/bookings/:id/cancel
  static Future<Map<String, dynamic>> cancelBooking({
    required String bookingId,
    required String reason,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.cancelBooking(id: bookingId, reason: reason); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/bookings/$bookingId/cancel', {'reason': reason});
      if (res['success'] == true) return res;
      return _failure('cancelBooking', res['message']);
    } catch (e) {
      return _failure('cancelBooking', e);
    }
  }

  /// POST /api/hosts/bookings/offline
  static Future<Map<String, dynamic>> createOfflineBooking(Map<String, dynamic> data) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.createOfflineBooking(data); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/bookings/offline', data);
      if (res['success'] == true) return res;
      return _failure('createOfflineBooking', res['message']);
    } catch (e) {
      return _failure('createOfflineBooking', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 11. Availability calendar, block dates, slot timings, venue rates
  // ---------------------------------------------------------------------------

  static String _normSlotState(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'zaatra_booked':
      case 'zaatra':
        return 'zaatra';
      case 'direct_booked':
      case 'offline':
        return 'offline';
      case 'blocked':
        return 'blocked';
      default:
        return 'available';
    }
  }

  /// GET /api/hosts/availability?hall=&year=&month=
  static Future<Map<String, dynamic>> getAvailability({
    required String hall,
    required int year,
    required int month,
    String? propertyId,
    String? unitId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.availability(hall: hall, year: year, month: month); // STATIC
    }
    try {
      final qp = <String, String>{
        'year': '$year',
        'month': '$month',
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (unitId != null && unitId.isNotEmpty) 'unitId': unitId else 'hall': hall,
      };
      final q = Uri(queryParameters: qp).query;
      final res = await ApiService.get('/hosts/availability?$q');
      if (res['success'] == true) {
        if (res['summary'] is Map) {
          final s = Map<String, dynamic>.from(res['summary'] as Map);
          s['zaatra'] ??= s['zaatraBooked'];
          s['offline'] ??= s['offlineBooked'];
          res['summary'] = s;
        }
        final days = res['days'] ?? res['calendar'];
        if (days is List) {
          final map = <String, dynamic>{};
          for (final item in days) {
            if (item is! Map) continue;
            final key = (item['date'] ?? item['day'] ?? '').toString();
            if (key.isEmpty) continue;
            final norm = Map<String, dynamic>.from(item);
            if (item['slots'] is List) {
              for (final sl in item['slots'] as List) {
                if (sl is! Map) continue;
                final idx = sl['slotIndex'] ?? sl['slot'];
                final sKey = idx == 2 ? 'slot2' : 'slot1';
                norm[sKey] = {
                  ...sl,
                  'state': _normSlotState((sl['status'] ?? sl['state'])?.toString()),
                };
              }
            }
            map[key] = norm;
            if (key.length >= 10) map[key.substring(5, 10)] = norm;
          }
          res['days'] = map;
          return res;
        }
        if (days != null) {
          res['days'] = days;
          return res;
        }
      }
      return _failure('getAvailability', res['message'] ?? res['error']);
    } catch (e) {
      return _failure('getAvailability', e);
    }
  }

  /// POST /api/hosts/availability/block   dates: 'YYYY-MM-DD', slots: 1 and/or 2
  static Future<Map<String, dynamic>> blockDates({
    required String hall,
    required List<String> dates,
    required List<int> slots,
    required String reason,
    String? propertyId,
    String? unitId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.blockDates(hall: hall, dates: dates, slots: slots, reason: reason); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/availability/block', {
        'hall': hall,
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (unitId != null && unitId.isNotEmpty) 'unitId': unitId,
        'dates': dates,
        'slots': slots,
        'reason': reason,
      });
      if (res['success'] == true) return res;
      return _failure('blockDates', res['message'] ?? res['error']);
    } catch (e) {
      return _failure('blockDates', e);
    }
  }

  /// POST /api/hosts/availability/unblock
  static Future<Map<String, dynamic>> unblockDates({
    required String hall,
    required List<String> dates,
    required List<int> slots,
    String? propertyId,
    String? unitId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.unblockDates(hall: hall, dates: dates, slots: slots); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/availability/unblock', {
        'hall': hall,
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (unitId != null && unitId.isNotEmpty) 'unitId': unitId,
        'dates': dates,
        'slots': slots,
      });
      if (res['success'] == true) return res;
      return _failure('unblockDates', res['message'] ?? res['error']);
    } catch (e) {
      return _failure('unblockDates', e);
    }
  }

  /// PUT /api/hosts/availability/timings
  static Future<Map<String, dynamic>> setSlotTimings({
    required String slot1,
    required String slot2,
    String? propertyId,
    String? unitId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.setSlotTimings(slot1: slot1, slot2: slot2); // STATIC
    }
    try {
      final res = await ApiService.put('/hosts/availability/timings', {
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (unitId != null && unitId.isNotEmpty) 'unitId': unitId,
        'slot1': slot1,
        'slot2': slot2,
      });
      if (res['success'] == true) return res;
      return _failure('setSlotTimings', res['message'] ?? res['error']);
    } catch (e) {
      return _failure('setSlotTimings', e);
    }
  }

  /// GET /api/hosts/rates?hall=&year=&month=
  static Future<Map<String, dynamic>> getRates({
    required String hall,
    required int year,
    required int month,
    String? propertyId,
    String? unitId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.rates(hall: hall, year: year, month: month); // STATIC
    }
    try {
      final qp = <String, String>{
        'year': '$year',
        'month': '$month',
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (unitId != null && unitId.isNotEmpty) 'unitId': unitId else 'hall': hall,
      };
      final q = Uri(queryParameters: qp).query;
      final res = await ApiService.get('/hosts/rates?$q');
      if (res['success'] == true) {
        final days = res['days'] ?? res['dailyRates'];
        if (days is List) {
          final map = <String, dynamic>{};
          for (final item in days) {
            if (item is! Map) continue;
            final key = (item['date'] ?? item['day'] ?? '').toString();
            if (key.isEmpty) continue;
            final norm = Map<String, dynamic>.from(item);
            norm['slot1'] ??= norm['slot1Price'];
            norm['slot2'] ??= norm['slot2Price'];
            norm['stayRate'] ??= norm['stayPrice'];
            map[key] = norm;
            if (key.length >= 10) map[key.substring(5, 10)] = norm;
          }
          res['days'] = map;
          return res;
        }
        if (days != null) {
          res['days'] = days;
          return res;
        }
      }
      return _failure('getRates', res['message'] ?? res['error']);
    } catch (e) {
      return _failure('getRates', e);
    }
  }

  /// PUT /api/hosts/rates   from/to: 'YYYY-MM-DD' inclusive
  static Future<Map<String, dynamic>> updateRates({
    required String hall,
    required String from,
    required String to,
    required int slot1,
    required int slot2,
    int? stayRate,
    String? propertyId,
    String? unitId,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.updateRates( // STATIC
        hall: hall,
        from: from,
        to: to,
        slot1: slot1,
        slot2: slot2,
        stayRate: stayRate,
      );
    }
    try {
      final res = await ApiService.put('/hosts/rates', {
        'hall': hall,
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (unitId != null && unitId.isNotEmpty) 'unitId': unitId,
        'from': from,
        'to': to,
        'slot1': slot1,
        'slot2': slot2,
        if (stayRate != null) 'stayRate': stayRate,
      });
      if (res['success'] == true) return res;
      return _failure('updateRates', res['message'] ?? res['error']);
    } catch (e) {
      return _failure('updateRates', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 12. Messages and booking requests
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> _normalizeConversationSummary(Map<String, dynamic> raw) {
    final c = Map<String, dynamic>.from(raw);
    final name = (c['name'] ?? c['customerName'] ?? '').toString();
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.isEmpty
        ? 'G'
        : parts.take(2).map((p) => p[0].toUpperCase()).join();
    c['id'] = (c['id'] ?? c['conversationId'] ?? c['_id'] ?? '').toString();
    c['name'] = name;
    c['initials'] ??= initials;
    c['unread'] ??= c['unreadCount'] ?? 0;
    c['time'] ??= c['lastMessageTime'] ?? '';
    return c;
  }

  static Map<String, dynamic> _normalizeConversationThread(Map<String, dynamic> res) {
    final conv = res['conversation'] is Map
        ? Map<String, dynamic>.from(res['conversation'] as Map)
        : <String, dynamic>{};
    conv['id'] ??= conv['conversationId'] ?? conv['_id'] ?? '';
    conv['name'] ??= conv['customerName'] ?? '';

    final rawMessages = conv['messages'] ?? res['messages'];
    if (rawMessages is List) {
      conv['messages'] = rawMessages.whereType<Map>().map((item) {
        final m = Map<String, dynamic>.from(item);
        m['from'] ??= m['sender'] ?? 'customer';
        m['time'] ??= m['timestamp'] ?? '';
        return m;
      }).toList();
    }

    final rawReq = conv['request'] ?? res['request'];
    if (rawReq is Map) {
      final req = Map<String, dynamic>.from(rawReq);
      req['status'] ??= req['offerStatus'] ?? conv['activeOfferStatus'] ?? 'pending';
      req['kind'] ??= req['moduleType'] ?? conv['moduleType'] ?? 'stay';
      if (req['expiresInSeconds'] == null) {
        final exp = (req['expiresAt'] ?? conv['expiresAt'])?.toString();
        final dt = exp != null ? DateTime.tryParse(exp) : null;
        req['expiresInSeconds'] =
            dt != null ? dt.difference(DateTime.now()).inSeconds.clamp(0, 86400) : 0;
      }
      conv['request'] = req;
    }
    return conv;
  }

  /// GET /api/hosts/messages?filter=all|requests|messages
  static Future<Map<String, dynamic>> getConversations(String filter) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.conversations(filter); // STATIC
    }
    try {
      final res = await ApiService.get('/hosts/messages?filter=$filter');
      if (res['success'] == true && res['conversations'] is List) {
        res['conversations'] = (res['conversations'] as List)
            .whereType<Map>()
            .map((e) => _normalizeConversationSummary(Map<String, dynamic>.from(e)))
            .toList();
        return res;
      }
      return _failure('getConversations', res['message']);
    } catch (e) {
      return _failure('getConversations', e);
    }
  }

  /// GET /api/hosts/messages/:id
  static Future<Map<String, dynamic>> getConversation(String id) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.conversation(id); // STATIC
    }
    try {
      final res = await ApiService.get('/hosts/messages/$id');
      if (res['success'] == true && res['conversation'] != null) {
        res['conversation'] = _normalizeConversationThread(res);
        return res;
      }
      return _failure('getConversation', res['message']);
    } catch (e) {
      return _failure('getConversation', e);
    }
  }

  /// POST /api/hosts/messages/:id
  static Future<Map<String, dynamic>> sendMessage({
    required String conversationId,
    required String text,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.sendMessage(id: conversationId, text: text); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/messages/$conversationId', {'text': text});
      if (res['success'] == true) {
        if (res['conversation'] != null) {
          res['conversation'] = _normalizeConversationThread(res);
        }
        return res;
      }
      return _failure('sendMessage', res['message']);
    } catch (e) {
      return _failure('sendMessage', e);
    }
  }

  /// POST /api/hosts/messages/:id/respond   action: 'accept' | 'decline'
  static Future<Map<String, dynamic>> respondToRequest({
    required String conversationId,
    required String action,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.respondToRequest(id: conversationId, action: action); // STATIC
    }
    try {
      final res = await ApiService.post('/hosts/messages/$conversationId/respond', {'action': action});
      if (res['success'] == true) {
        if (res['conversation'] != null) {
          res['conversation'] = _normalizeConversationThread(res);
        }
        return res;
      }
      return _failure('respondToRequest', res['message']);
    } catch (e) {
      return _failure('respondToRequest', e);
    }
  }

  /// POST /api/hosts/messages/:id/counter-offer
  static Future<Map<String, dynamic>> sendCounterOffer({
    required String conversationId,
    required Map<String, dynamic> details,
    required num price,
    required num taxes,
    String? moduleType,
    String? note,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.sendCounterOffer( // STATIC
        id: conversationId,
        details: details,
        price: price,
        taxes: taxes,
      );
    }
    try {
      final res = await ApiService.post('/hosts/messages/$conversationId/counter-offer', {
        'moduleType': moduleType ?? details['moduleType'] ?? 'event',
        'details': details,
        'price': price,
        'taxes': taxes,
        if (note != null && note.isNotEmpty) 'note': note,
      });
      if (res['success'] == true) {
        if (res['conversation'] != null) {
          res['conversation'] = _normalizeConversationThread(res);
        }
        return res;
      }
      return _failure('sendCounterOffer', res['message']);
    } catch (e) {
      return _failure('sendCounterOffer', e);
    }
  }

  /// GET /api/customer/messages/:id
  static Future<Map<String, dynamic>> getCustomerConversation(String id) async {
    try {
      final res = await ApiService.get('/customer/messages/$id');
      if (res['success'] == true && res['conversation'] != null) {
        res['conversation'] = _normalizeConversationThread(res);
        return res;
      }
      return _failure('getCustomerConversation', res['message']);
    } catch (e) {
      return _failure('getCustomerConversation', e);
    }
  }

  /// POST /api/customer/messages/:id
  static Future<Map<String, dynamic>> sendCustomerMessage({
    required String conversationId,
    required String text,
  }) async {
    try {
      final res = await ApiService.post('/customer/messages/$conversationId', {'text': text});
      if (res['success'] == true) return res;
      return _failure('sendCustomerMessage', res['message']);
    } catch (e) {
      return _failure('sendCustomerMessage', e);
    }
  }

  /// POST /api/customer/messages/:id/request-change
  static Future<Map<String, dynamic>> requestCustomerChange({
    required String conversationId,
    required String moduleType,
    required Map<String, dynamic> details,
    required num price,
    required num taxes,
    String? note,
  }) async {
    try {
      final res = await ApiService.post('/customer/messages/$conversationId/request-change', {
        'moduleType': moduleType,
        'details': details,
        'price': price,
        'taxes': taxes,
        if (note != null && note.isNotEmpty) 'note': note,
      });
      if (res['success'] == true) return res;
      return _failure('requestCustomerChange', res['message']);
    } catch (e) {
      return _failure('requestCustomerChange', e);
    }
  }

  /// POST /api/customer/messages/:id/restart
  static Future<Map<String, dynamic>> restartCustomerOffer(String conversationId) async {
    try {
      final res = await ApiService.post('/customer/messages/$conversationId/restart', {});
      if (res['success'] == true) return res;
      return _failure('restartCustomerOffer', res['message']);
    } catch (e) {
      return _failure('restartCustomerOffer', e);
    }
  }

  /// POST /api/customer/messages/:id/accept
  static Future<Map<String, dynamic>> acceptCustomerOffer(String conversationId) async {
    try {
      final res = await ApiService.post('/customer/messages/$conversationId/accept', {});
      if (res['success'] == true) return res;
      return _failure('acceptCustomerOffer', res['message']);
    } catch (e) {
      return _failure('acceptCustomerOffer', e);
    }
  }

  // ---------------------------------------------------------------------------
  // 13. Host profile and notification preferences
  // ---------------------------------------------------------------------------

  /// GET /api/hosts/profile
  static Future<Map<String, dynamic>> getHostProfile() async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.profile(); // STATIC
    }
    try {
      final res = await ApiService.get('/hosts/profile');
      if (res['success'] == true && res['profile'] != null) return res;
      return _failure('getHostProfile', res['message']);
    } catch (e) {
      return _failure('getHostProfile', e);
    }
  }

  /// PUT /api/hosts/profile
  static Future<Map<String, dynamic>> updateHostProfile({
    required String name,
    required String email,
    String? phone,
  }) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.updateProfile(name: name, email: email); // STATIC
    }
    try {
      final body = <String, dynamic>{'name': name, 'email': email};
      if (phone != null && phone.isNotEmpty) body['phone'] = phone;
      final res = await ApiService.put('/hosts/profile', body);
      if (res['success'] == true) return res;
      return _failure('updateHostProfile', res['message']);
    } catch (e) {
      return _failure('updateHostProfile', e);
    }
  }

  /// POST /api/hosts/profile/avatar
  static Future<Map<String, dynamic>> uploadHostAvatar(String filePath) async {
    try {
      final res = await ApiService.uploadMultipart(
        '/hosts/profile/avatar',
        files: [filePath],
        fieldName: 'avatar',
      );
      if (res['success'] == true) return res;
      return _failure('uploadHostAvatar', res['message']);
    } catch (e) {
      return _failure('uploadHostAvatar', e);
    }
  }

  /// GET /api/hosts/bank-accounts
  static Future<Map<String, dynamic>> getBankAccounts() async {
    try {
      final res = await ApiService.get('/hosts/bank-accounts');
      if (res['success'] == true) return res;
      return _failure('getBankAccounts', res['message']);
    } catch (e) {
      return _failure('getBankAccounts', e);
    }
  }

  /// POST /api/hosts/bank-accounts
  static Future<Map<String, dynamic>> addBankAccount({
    required String ifsc,
    required String name,
    required String accountNumber,
    required String branch,
  }) async {
    try {
      final res = await ApiService.post('/hosts/bank-accounts', {
        'ifsc': ifsc,
        'name': name,
        'accountNumber': accountNumber,
        'branch': branch,
      });
      if (res['success'] == true) return res;
      return _failure('addBankAccount', res['message']);
    } catch (e) {
      return _failure('addBankAccount', e);
    }
  }

  /// PUT /api/hosts/bank-accounts/:id
  static Future<Map<String, dynamic>> updateBankAccount(
    String id, {
    required String ifsc,
    required String name,
    required String accountNumber,
    required String branch,
  }) async {
    try {
      final res = await ApiService.put('/hosts/bank-accounts/$id', {
        'ifsc': ifsc,
        'name': name,
        'accountNumber': accountNumber,
        'branch': branch,
      });
      if (res['success'] == true) return res;
      return _failure('updateBankAccount', res['message']);
    } catch (e) {
      return _failure('updateBankAccount', e);
    }
  }

  /// DELETE /api/hosts/bank-accounts/:id
  static Future<Map<String, dynamic>> deleteBankAccount(String id) async {
    try {
      final res = await ApiService.delete('/hosts/bank-accounts/$id');
      if (res['success'] == true) return res;
      return _failure('deleteBankAccount', res['message']);
    } catch (e) {
      return _failure('deleteBankAccount', e);
    }
  }

  /// GET /api/hosts/notification-preferences
  static Future<Map<String, dynamic>> getNotificationPreferences() async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.notificationPrefs(); // STATIC
    }
    try {
      final res = await ApiService.get('/hosts/notification-preferences');
      if (res['success'] == true && res['preferences'] != null) return res;
      return _failure('getNotificationPreferences', res['message']);
    } catch (e) {
      return _failure('getNotificationPreferences', e);
    }
  }

  /// PUT /api/hosts/notification-preferences
  static Future<Map<String, dynamic>> setNotificationPreferences(Map<String, bool> prefs) async {
    if (useStaticData) {
      await _staticDelay();
      return HostStaticData.setNotificationPrefs(prefs); // STATIC
    }
    try {
      final res = await ApiService.put('/hosts/notification-preferences', {'preferences': prefs});
      if (res['success'] == true) return res;
      return _failure('setNotificationPreferences', res['message']);
    } catch (e) {
      return _failure('setNotificationPreferences', e);
    }
  }
  static Future<Map<String, dynamic>> updateProperty(
    String propertyId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final res = await ApiService.put('/hosts/properties/$propertyId', payload);
      if (res['success'] == true) return res;
      return _failure('updateProperty', res['message']);
    } catch (e) {
      return _failure('updateProperty', e);
    }
  }

  static Future<Map<String, dynamic>> getPropertyFacilities({
    String listingPurpose = 'all',
    String? propertyId,
  }) async {
    try {
      final qp = <String, String>{
        'listingPurpose': listingPurpose,
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
      };
      final q = Uri(queryParameters: qp).query;
      final res = await ApiService.get('/hosts/properties/facilities?$q');
      if (res['success'] == true) return res;
      return _failure('getPropertyFacilities', res['message']);
    } catch (e) {
      return _failure('getPropertyFacilities', e);
    }
  }

  static Future<Map<String, dynamic>> getHostNotifications({String filter = 'all'}) async {
    try {
      final res = await ApiService.get('/hosts/notifications?filter=$filter');
      if (res['success'] == true) return res;
      return _failure('getHostNotifications', res['message']);
    } catch (e) {
      return _failure('getHostNotifications', e);
    }
  }

  static Future<Map<String, dynamic>> markHostNotificationRead(String id) async {
    try {
      final res = await ApiService.patch('/hosts/notifications/$id/read', {});
      if (res['success'] == true) return res;
      return _failure('markHostNotificationRead', res['message']);
    } catch (e) {
      return _failure('markHostNotificationRead', e);
    }
  }

  static Future<Map<String, dynamic>> markAllHostNotificationsRead() async {
    try {
      final res = await ApiService.patch('/hosts/notifications/read-all', {});
      if (res['success'] == true) return res;
      return _failure('markAllHostNotificationsRead', res['message']);
    } catch (e) {
      return _failure('markAllHostNotificationsRead', e);
    }
  }

  static Future<Map<String, dynamic>> deleteProperty(String propertyId) async {
    try {
      final res = await ApiService.delete('/hosts/properties/$propertyId');
      if (res['success'] == true) return res;
      return _failure('deleteProperty', res['message']);
    } catch (e) {
      return _failure('deleteProperty', e);
    }
  }
}
class UnconfirmedStayCreation implements Exception {
  const UnconfirmedStayCreation();
}

class UnconfirmedEventCreation implements Exception {
  const UnconfirmedEventCreation();
}
