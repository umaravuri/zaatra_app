import '../models/multi_stop_pricing_model.dart';

/// Repository contract for the Driver Multi-Stop Pricing Screen.
///
/// The UI depends only on this interface so that the temporary in-memory
/// preview adapter can be swapped for a live API implementation once the
/// `/api/rides/route-draft/{draftId}/pricing` endpoints are deployed.
abstract class MultiStopPricingRepository {
  Future<MultiStopPricingState> getPricing(String draftId);

  Future<MultiStopPricingState> updateSegmentPrice({
    required String draftId,
    required String segmentId,
    required int price,
  });

  Future<MultiStopPricingState> resetSegment({
    required String draftId,
    required String segmentId,
  });

  Future<MultiStopPricingState> resetAll(String draftId);

  Future<bool> confirmPricing(String draftId);
}

// TODO: Replace with ApiMultiStopPricingRepository once the backend implements
// the 5 endpoints documented in backend_multi_stop_pricing_requirements.md.
/// Temporary in-memory preview adapter seeded from the draft's `rideDetails`.
/// Allows inspecting and testing the complete DriverPricingScreen UI before
/// backend pricing APIs are live.
class PreviewMultiStopPricingRepository implements MultiStopPricingRepository {
  static const int _step = 10;
  final String draftId;
  final Map<String, dynamic> rideDetails;

  MultiStopPricingState? _state;

  PreviewMultiStopPricingRepository({
    required this.draftId,
    required this.rideDetails,
  });

  static int _roundTo10(num value) {
    final rounded = (value / _step).round() * _step;
    return rounded < _step ? _step : rounded;
  }

  static String _shortName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(',').first.trim();
  }

  MultiStopPricingState _buildInitialState() {
    final originName = _shortName(
      (rideDetails['pickupLocation'] ?? rideDetails['from'] ?? 'Origin')
          .toString(),
    );
    final destName = _shortName(
      (rideDetails['destinationLocation'] ?? rideDetails['to'] ?? 'Destination')
          .toString(),
    );

    final rawPrice = rideDetails['price'] ?? rideDetails['pricePerSeat'] ?? 100;
    final parsedFullFare = rawPrice is num
        ? rawPrice
        : (double.tryParse(rawPrice.toString().replaceAll(RegExp(r'[^0-9.]'), '')) ??
            100);
    final fullFare = _roundTo10(parsedFullFare < 50 ? 50 : parsedFullFare);

    final stops = <({String id, String name, double fractionFromOrigin})>[
      (
        id: 'start',
        name: originName.isNotEmpty ? originName : 'Origin',
        fractionFromOrigin: 0.0,
      ),
    ];

    final rawIntermediates = rideDetails['intermediatePickups'];
    if (rawIntermediates is List) {
      final validStops = rawIntermediates.whereType<Map>().toList();
      for (var i = 0; i < validStops.length; i++) {
        final s = validStops[i];
        final name = _shortName(
          (s['name'] ?? s['location'] ?? s['address'] ?? 'Stop ${i + 1}')
              .toString(),
        );
        final id = (s['pickupId'] ?? 'stop_${i + 1}').toString();

        double? fraction;
        final priceFromOrigin = s['priceFromOrigin'];
        final priceToDest = s['priceToDestination'] ?? s['finalPrice'] ?? s['price'];
        if (priceFromOrigin is num && parsedFullFare > 0) {
          fraction = (priceFromOrigin / parsedFullFare).clamp(0.05, 0.95);
        } else if (priceToDest is num && parsedFullFare > 0) {
          fraction = (1.0 - (priceToDest / parsedFullFare)).clamp(0.05, 0.95);
        } else {
          fraction = (i + 1) / (validStops.length + 1);
        }

        stops.add((
          id: id,
          name: name.isNotEmpty ? name : 'Stop ${i + 1}',
          fractionFromOrigin: fraction,
        ));
      }
    }

    stops.add((
      id: 'destination',
      name: destName.isNotEmpty ? destName : 'Destination',
      fractionFromOrigin: 1.0,
    ));

    // Ensure monotonically increasing fractions for clean preview base legs.
    final n = stops.length;
    final cumulative = <int>[0];
    for (var i = 1; i < n - 1; i++) {
      final prev = cumulative.last;
      final remainingStops = n - 1 - i;
      final minVal = prev + _step;
      final maxVal = fullFare - remainingStops * _step;
      var target = _roundTo10(fullFare * stops[i].fractionFromOrigin);
      if (target < minVal) target = minVal;
      if (target > maxVal && maxVal >= minVal) target = maxVal;
      cumulative.add(target);
    }
    cumulative.add(fullFare);

    final baseRecs = <int>[];
    for (var i = 0; i < n - 1; i++) {
      final diff = cumulative[i + 1] - cumulative[i];
      baseRecs.add(diff < _step ? _step : diff);
    }

    final segments = <SegmentPriceDto>[];
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        var rec = 0;
        for (var k = i; k < j; k++) {
          rec += baseRecs[k];
        }
        final minP = _roundTo10((rec * 0.6).clamp(_step.toDouble(), rec.toDouble()));
        final maxP = _roundTo10((rec * 1.5).clamp(rec + _step.toDouble(), 100000));
        final seg = _withStatus(
          SegmentPriceDto(
            segmentId: 'seg_${i}_$j',
            fromStopId: stops[i].id,
            toStopId: stops[j].id,
            fromName: stops[i].name,
            toName: stops[j].name,
            fromOrder: i,
            toOrder: j,
            isBaseLeg: j == i + 1,
            isFullRoute: i == 0 && j == n - 1,
            isCustom: false,
            price: rec,
            recommendedPrice: rec,
            minPrice: minP,
            maxPrice: maxP,
            canDecrement: rec - _step >= minP,
            canIncrement: rec + _step <= maxP,
            priceStatus: PriceStatus.optimal,
          ),
        );
        segments.add(seg);
      }
    }

    return MultiStopPricingState(
      draftId: draftId,
      currency: 'INR',
      stepAmount: _step,
      stopsCount: n,
      totalPairs: segments.length,
      segmentPrices: segments,
    );
  }

  SegmentPriceDto _withStatus(SegmentPriceDto seg) {
    final canDec = seg.price - _step >= seg.minPrice;
    final canInc = seg.price + _step <= seg.maxPrice;
    PriceStatus status = PriceStatus.optimal;
    String? warning;

    if (seg.price < seg.minPrice || seg.price > seg.maxPrice) {
      status = PriceStatus.error;
      warning = 'Must be between ₹${seg.minPrice} and ₹${seg.maxPrice}';
    } else if (seg.recommendedPrice > 0 && seg.price > seg.recommendedPrice * 1.2) {
      status = PriceStatus.high;
      warning = 'Above recommended range';
    } else if (seg.recommendedPrice > 0 && seg.price < seg.recommendedPrice * 0.8) {
      status = PriceStatus.high;
      warning = 'Below recommended fare';
    }

    return seg.copyWith(
      canDecrement: canDec,
      canIncrement: canInc,
      priceStatus: status,
      warningMessage: warning,
      clearWarning: warning == null,
    );
  }

  MultiStopPricingState _recomputeAutoSync(List<SegmentPriceDto> segments) {
    final basePrices = <int, int>{};
    for (final s in segments) {
      if (s.isBaseLeg) {
        basePrices[s.fromOrder] = s.price;
      }
    }

    final updated = segments.map((s) {
      if (s.isBaseLeg || s.isCustom) return _withStatus(s);
      var sum = 0;
      for (var k = s.fromOrder; k < s.toOrder; k++) {
        sum += basePrices[k] ?? 0;
      }
      return _withStatus(s.copyWith(price: sum));
    }).toList();

    final current = _state!;
    return MultiStopPricingState(
      draftId: current.draftId,
      currency: current.currency,
      stepAmount: current.stepAmount,
      stopsCount: current.stopsCount,
      totalPairs: updated.length,
      segmentPrices: updated,
    );
  }

  @override
  Future<MultiStopPricingState> getPricing(String draftId) async {
    _state ??= _buildInitialState();
    return _state!;
  }

  @override
  Future<MultiStopPricingState> updateSegmentPrice({
    required String draftId,
    required String segmentId,
    required int price,
  }) async {
    final current = _state ?? _buildInitialState();
    _state = current;

    final idx = current.segmentPrices.indexWhere((s) => s.segmentId == segmentId);
    if (idx == -1) {
      throw const PricingApiException('Segment not found.', statusCode: 404);
    }

    final target = current.segmentPrices[idx];
    if (price < target.minPrice || price > target.maxPrice) {
      throw PricingApiException(
        'Price must be between ₹${target.minPrice} and ₹${target.maxPrice}.',
        statusCode: 400,
      );
    }

    final updatedList = List<SegmentPriceDto>.from(current.segmentPrices);
    updatedList[idx] = target.copyWith(
      price: price,
      isCustom: target.isBaseLeg ? false : true,
    );

    _state = _recomputeAutoSync(updatedList);
    return _state!;
  }

  @override
  Future<MultiStopPricingState> resetSegment({
    required String draftId,
    required String segmentId,
  }) async {
    final current = _state ?? _buildInitialState();
    _state = current;

    final idx = current.segmentPrices.indexWhere((s) => s.segmentId == segmentId);
    if (idx == -1) {
      throw const PricingApiException('Segment not found.', statusCode: 404);
    }

    final target = current.segmentPrices[idx];
    final updatedList = List<SegmentPriceDto>.from(current.segmentPrices);
    updatedList[idx] = target.copyWith(
      isCustom: false,
      price: target.isBaseLeg ? target.recommendedPrice : target.price,
    );

    _state = _recomputeAutoSync(updatedList);
    return _state!;
  }

  @override
  Future<MultiStopPricingState> resetAll(String draftId) async {
    _state = _buildInitialState();
    return _state!;
  }

  @override
  Future<bool> confirmPricing(String draftId) async {
    return true;
  }
}
