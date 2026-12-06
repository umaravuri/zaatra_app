import 'stay_json.dart';

/// One coupon from `GET /api/promotions`.
class Promotion {
  final String? id;
  final String code;
  final String? title;
  final String? description;
  final String? type;
  final num? discount;
  final String? category; // PROPERTIES | ALL | ...
  final String? status;
  final String? currencySymbol;

  const Promotion({
    this.id,
    required this.code,
    this.title,
    this.description,
    this.type,
    this.discount,
    this.category,
    this.status,
    this.currencySymbol,
  });

  factory Promotion.fromJson(Map<String, dynamic> j) => Promotion(
        id: StayJson.str(j['_id']),
        code: StayJson.str(j['code']) ?? '',
        title: StayJson.str(j['title']),
        description: StayJson.str(j['description']),
        type: StayJson.str(j['type']),
        discount: StayJson.number(j['discount']),
        category: StayJson.str(j['category']),
        status: StayJson.str(j['status']),
        currencySymbol: StayJson.str(j['currencySymbol']),
      );

  bool get isForStays =>
      (status == null || status == 'active') && (category == 'PROPERTIES' || category == 'ALL');
}
