/// Backend-driven pricing status for a route segment.
enum PriceStatus {
  optimal,
  high,
  error;

  static PriceStatus fromString(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'high':
      case 'warning':
        return PriceStatus.high;
      case 'error':
      case 'invalid':
        return PriceStatus.error;
      case 'optimal':
      default:
        return PriceStatus.optimal;
    }
  }
}

/// Pure DTO for a single origin–destination pair returned by the pricing API.
/// All pricing math, clamping, and status evaluation happen outside this class.
class SegmentPriceDto {
  final String segmentId;
  final String fromStopId;
  final String toStopId;
  final String fromName;
  final String toName;
  final int fromOrder;
  final int toOrder;
  final bool isBaseLeg;
  final bool isFullRoute;
  final bool isCustom;
  final int price;
  final int recommendedPrice;
  final int minPrice;
  final int maxPrice;
  final bool canDecrement;
  final bool canIncrement;
  final PriceStatus priceStatus;
  final String? warningMessage;

  const SegmentPriceDto({
    required this.segmentId,
    required this.fromStopId,
    required this.toStopId,
    required this.fromName,
    required this.toName,
    required this.fromOrder,
    required this.toOrder,
    required this.isBaseLeg,
    required this.isFullRoute,
    required this.isCustom,
    required this.price,
    required this.recommendedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.canDecrement,
    required this.canIncrement,
    required this.priceStatus,
    this.warningMessage,
  });

  factory SegmentPriceDto.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v, [int fallback = 0]) {
      if (v is int) return v;
      if (v is num) return v.round();
      return int.tryParse(v?.toString() ?? '') ?? fallback;
    }

    return SegmentPriceDto(
      segmentId: (json['segmentId'] ?? '').toString(),
      fromStopId: (json['fromStopId'] ?? '').toString(),
      toStopId: (json['toStopId'] ?? '').toString(),
      fromName: (json['fromName'] ?? '').toString(),
      toName: (json['toName'] ?? '').toString(),
      fromOrder: parseInt(json['fromOrder']),
      toOrder: parseInt(json['toOrder']),
      isBaseLeg: json['isBaseLeg'] == true,
      isFullRoute: json['isFullRoute'] == true,
      isCustom: json['isCustom'] == true,
      price: parseInt(json['price']),
      recommendedPrice: parseInt(json['recommendedPrice']),
      minPrice: parseInt(json['minPrice']),
      maxPrice: parseInt(json['maxPrice']),
      canDecrement: json['canDecrement'] == true,
      canIncrement: json['canIncrement'] == true,
      priceStatus: PriceStatus.fromString(json['priceStatus']?.toString()),
      warningMessage: json['warningMessage']?.toString(),
    );
  }

  SegmentPriceDto copyWith({
    bool? isCustom,
    int? price,
    bool? canDecrement,
    bool? canIncrement,
    PriceStatus? priceStatus,
    String? warningMessage,
    bool clearWarning = false,
  }) {
    return SegmentPriceDto(
      segmentId: segmentId,
      fromStopId: fromStopId,
      toStopId: toStopId,
      fromName: fromName,
      toName: toName,
      fromOrder: fromOrder,
      toOrder: toOrder,
      isBaseLeg: isBaseLeg,
      isFullRoute: isFullRoute,
      isCustom: isCustom ?? this.isCustom,
      price: price ?? this.price,
      recommendedPrice: recommendedPrice,
      minPrice: minPrice,
      maxPrice: maxPrice,
      canDecrement: canDecrement ?? this.canDecrement,
      canIncrement: canIncrement ?? this.canIncrement,
      priceStatus: priceStatus ?? this.priceStatus,
      warningMessage: clearWarning ? null : (warningMessage ?? this.warningMessage),
    );
  }
}

/// Grouped segments sharing the same origin stop.
class OriginSegmentGroup {
  final int fromOrder;
  final String fromStopId;
  final String fromName;
  final List<SegmentPriceDto> segments;

  const OriginSegmentGroup({
    required this.fromOrder,
    required this.fromStopId,
    required this.fromName,
    required this.segments,
  });
}

/// Complete pricing screen state returned by the pricing API.
class MultiStopPricingState {
  final String draftId;
  final String currency;
  final int stepAmount;
  final int stopsCount;
  final int totalPairs;
  final List<SegmentPriceDto> segmentPrices;

  const MultiStopPricingState({
    required this.draftId,
    required this.currency,
    required this.stepAmount,
    required this.stopsCount,
    required this.totalPairs,
    required this.segmentPrices,
  });

  bool get hasCustomOverrides => segmentPrices.any((s) => s.isCustom);

  SegmentPriceDto? get fullRouteSegment {
    for (final s in segmentPrices) {
      if (s.isFullRoute) return s;
    }
    return segmentPrices.isNotEmpty ? segmentPrices.first : null;
  }

  /// Non-full-route pairs grouped by origin stop in route order.
  List<OriginSegmentGroup> get originGroups {
    final full = fullRouteSegment;
    final byOrigin = <String, List<SegmentPriceDto>>{};
    final meta = <String, ({int order, String stopId, String name})>{};

    final sorted = List<SegmentPriceDto>.from(segmentPrices)
      ..sort((a, b) {
        final c = a.fromOrder.compareTo(b.fromOrder);
        return c != 0 ? c : a.toOrder.compareTo(b.toOrder);
      });

    for (final seg in sorted) {
      if (full != null && seg.segmentId == full.segmentId) continue;
      final key = '${seg.fromOrder}_${seg.fromStopId}';
      byOrigin.putIfAbsent(key, () => []).add(seg);
      meta.putIfAbsent(
        key,
        () => (order: seg.fromOrder, stopId: seg.fromStopId, name: seg.fromName),
      );
    }

    final keys = byOrigin.keys.toList()
      ..sort((a, b) => meta[a]!.order.compareTo(meta[b]!.order));

    return keys
        .map(
          (k) => OriginSegmentGroup(
            fromOrder: meta[k]!.order,
            fromStopId: meta[k]!.stopId,
            fromName: meta[k]!.name,
            segments: byOrigin[k]!,
          ),
        )
        .toList();
  }

  factory MultiStopPricingState.fromJson(Map<String, dynamic> json) {
    final rawSegments = json['segmentPrices'];
    final list = rawSegments is List
        ? rawSegments
            .whereType<Map>()
            .map((e) => SegmentPriceDto.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <SegmentPriceDto>[];
    final stops = json['stopsCount'] is num
        ? (json['stopsCount'] as num).toInt()
        : int.tryParse(json['stopsCount']?.toString() ?? '') ?? 2;
    final total = json['totalPairs'] is num
        ? (json['totalPairs'] as num).toInt()
        : list.length;

    return MultiStopPricingState(
      draftId: (json['draftId'] ?? json['rideId'] ?? '').toString(),
      currency: (json['currency'] ?? 'INR').toString(),
      stepAmount: json['stepAmount'] is num
          ? (json['stepAmount'] as num).toInt()
          : 10,
      stopsCount: stops,
      totalPairs: total,
      segmentPrices: list,
    );
  }
}

/// Exception thrown when a pricing repository call fails validation or network.
class PricingApiException implements Exception {
  final String message;
  final int? statusCode;

  const PricingApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
