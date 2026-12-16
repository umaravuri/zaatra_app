import '../models/customer_dashboard_models.dart';
import 'api_service.dart';

class CustomerDashboardService {
  static Future<CustomerDashboardResponse> getDashboard({
    double? lat,
    double? lng,
    int limit = 6,
  }) async {
    final params = <String, String>{'limit': limit.toString()};
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();
    final query = Uri(queryParameters: params).query;
    final res = await ApiService.get('/customer/dashboard?$query');
    return CustomerDashboardResponse.fromJson(res);
  }

  static Future<Map<String, dynamic>> getSection(
    String section, {
    int page = 1,
    int limit = 20,
    double? lat,
    double? lng,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();
    final query = Uri(queryParameters: params).query;
    return await ApiService.get('/customer/dashboard/section/$section?$query');
  }

  static Future<void> recordRecentSearch(Map<String, dynamic> body) async {
    try {
      await ApiService.post('/customer/recent-searches', body);
    } catch (_) {}
  }
}
