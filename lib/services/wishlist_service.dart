import 'package:flutter/foundation.dart';
import 'api_service.dart';

class WishlistService extends ChangeNotifier {
  WishlistService._();
  static final WishlistService instance = WishlistService._();

  final List<Map<String, dynamic>> _items = [];
  bool _loading = false;

  List<Map<String, dynamic>> get items => List.unmodifiable(_items);
  bool get loading => _loading;

  bool isWishlisted(String propertyId) {
    if (propertyId.isEmpty) return false;
    return _items.any((e) => '${e['propertyId'] ?? e['id'] ?? e['_id']}' == propertyId);
  }

  Future<void> loadWishlist() async {
    _loading = true;
    notifyListeners();
    try {
      final res = await ApiService.get('/customer/wishlist');
      if (res['success'] == true && res['wishlist'] is List) {
        _items
          ..clear()
          ..addAll((res['wishlist'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e)));
      }
    } catch (_) {}
    _loading = false;
    notifyListeners();
  }

  Future<bool> toggleWishlist(Map<String, dynamic> property) async {
    final id = '${property['propertyId'] ?? property['id'] ?? property['_id'] ?? ''}';
    if (id.isEmpty) return false;

    final existingIdx = _items.indexWhere(
      (e) => '${e['propertyId'] ?? e['id'] ?? e['_id']}' == id,
    );
    final wasWishlisted = existingIdx != -1;

    if (wasWishlisted) {
      final removed = _items.removeAt(existingIdx);
      notifyListeners();
      try {
        final res = await ApiService.delete('/customer/wishlist/$id');
        if (res['success'] == true) return false;
        _items.insert(existingIdx, removed);
        notifyListeners();
      } catch (_) {}
      return false;
    } else {
      final entry = Map<String, dynamic>.from(property)..['propertyId'] = id;
      _items.insert(0, entry);
      notifyListeners();
      try {
        await ApiService.post('/customer/wishlist', {
          'propertyId': id,
          'moduleType': property['moduleType'] ?? (property['isEvent'] == true ? 'event' : 'stay'),
        });
      } catch (_) {}
      return true;
    }
  }
}
