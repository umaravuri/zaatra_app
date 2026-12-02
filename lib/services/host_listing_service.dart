import '../models/host_property_inventory.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'host_service.dart';

class HostListing {
  final String id;
  final String title;
  final String status;
  final String? type;
  final String? city;
  final num? price;

  HostListing._(
      this.id, this.title, this.status, this.type, this.city, this.price);

  factory HostListing.fromJson(Json row) {
    final id = row['propertyId'];
    final status = row['status'];
    if (id is! String ||
        id.trim().isEmpty ||
        status is! String ||
        status.trim().isEmpty) {
      throw const FormatException('Invalid listing');
    }
    return HostListing._(id, row['title'] as String? ?? id, status,
        row['type'] as String?, row['city'] as String?, row['price'] as num?);
  }
}

class HostListingService {
  static const editableFields = {
    'title',
    'type',
    'address',
    'location',
    'servesBreakfast',
    'allowsChildren',
    'facilities',
    'facilityProvisioning',
    'languagesSpoken',
    'petPolicy',
    'images'
  };

  static Json _property(Json response, String id) {
    final property = response['property'];
    if (response['success'] != true ||
        property is! Json ||
        property['propertyId'] != id) {
      throw StateError('The selected property could not be confirmed.');
    }
    return property;
  }

  static Future<Json> details(HostListing listing) async {
    final response = await HostService.getPropertyById(
            Uri.encodeComponent(listing.id),
            token: await _token())
        .timeout(const Duration(seconds: 30));
    return _property(response, listing.id);
  }

  static Future<Json> update(HostListing listing, Json changes) async {
    if (changes.isEmpty || !editableFields.containsAll(changes.keys)) {
      throw ArgumentError('Unsupported property change.');
    }
    final response = await HostService.updateProperty(
            Uri.encodeComponent(listing.id), changes,
            token: await _token())
        .timeout(const Duration(seconds: 30));
    return _property(response, listing.id);
  }

  static Future<String> _token() async {
    final token = await AuthService.getToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sign in to manage listings.');
    }
    return token;
  }

  static Future<List<HostListing>> load() async {
    final response =
        await ApiService.get('/hosts/properties', token: await _token())
            .timeout(const Duration(seconds: 30));
    final rows = response['properties'];
    if (response['success'] != true || rows is! List) {
      throw StateError('Unable to load listings.');
    }
    final listings = rows.cast<Json>().map(HostListing.fromJson).toList();
    if (listings.map((item) => item.id).toSet().length != listings.length) {
      throw const FormatException('Duplicate listing identifiers');
    }
    return listings;
  }

  static Future<void> changeAvailability(HostListing listing) async {
    final target = switch (listing.status) {
      "listed" => "inactive",
      "inactive" => "listed",
      _ => throw StateError(
          "Only listed or inactive properties can change availability."),
    };
    final result = await ApiService.patch(
            "/properties/${Uri.encodeComponent(listing.id)}/status",
            {"status": target},
            token: await _token())
        .timeout(const Duration(seconds: 30));
    if (_property(result, listing.id)['status'] != target) {
      throw StateError("Availability change could not be confirmed.");
    }
  }

  static Future<void> publish(HostListing listing) async {
    throw StateError('Pending properties require admin verification.');
  }
}
