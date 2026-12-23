import 'package:flutter/material.dart';
import '../views/widgets/trip_share_card.dart';
import 'native_share_service.dart';

/// Builds and shares the purple "Trip Shared" card as an image. Used by every
/// screen that has a share button for a trip, so they all share the same card.
class TripCardShare {
  TripCardShare._();

  /// Placeholder ride id used by screens when none was passed; never a real ride.
  static const String _placeholderRideId = 'RIDE-20124568';

  /// Tracking link for a ride, or '' when there is no real ride id.
  static String urlFor(String? rideId) {
    final id = (rideId ?? '').trim();
    if (id.isEmpty || id == '--' || id == _placeholderRideId) return '';
    return 'https://zaatra.app/track/$id';
  }

  static String _shortPlace(dynamic v) => (v ?? '').toString().split(',').first.trim();

  static String formatSharedTimestamp([DateTime? now]) {
    final dt = now ?? DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour12 = (dt.hour % 12 == 0 ? 12 : dt.hour % 12).toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    return 'Shared on $hour12:$min $period, $day $month ${dt.year}';
  }

  /// Maps the loose timeline / seat maps the driver screens hold into card data.
  /// Anything unknown stays empty so the card leaves it out.
  static TripShareCardData buildData({
    required String driverName,
    String vehicleLine = '',
    String vehicleNumber = '',
    String rating = '',
    bool isVerified = false,
    String rideId = '',
    String rideDate = '',
    String rideLength = '',
    String coveredLength = '',
    String liveLocation = '',
    String nextPickupLocation = '',
    String distanceLabel = '',
    String durationLabel = '',
    String tripNumber = '',
    String coTravelersCount = '',
    String fuelContribution = '',
    String fuelSaved = '',
    List<Map<String, dynamic>> timeline = const [],
    List<Map<String, dynamic>> seats = const [],
    bool showSeats = true,
    String estimatedArrival = '',
    required String statusLabel,
    required Color statusColor,
    String sloganPrimary = '',
    String sloganSecondary = '',
  }) {
    final stops = <TripShareStop>[];
    for (final item in timeline) {
      final name = _shortPlace(item['location'] ?? item['station']);
      if (name.isEmpty) continue;
      final statusStr = (item['status'] ?? '').toString().toLowerCase();
      final done = item['isCompleted'] == true ||
          item['completed'] == true ||
          item['visited'] == true ||
          statusStr == 'completed' ||
          statusStr == 'reached' ||
          statusStr == 'departed';
      stops.add(TripShareStop(
        time: (item['time'] ?? '').toString(),
        name: name,
        isCompleted: done,
      ));
    }

    var eta = estimatedArrival.trim();
    if (eta.isEmpty && timeline.isNotEmpty) {
      eta = (timeline.last['timeRaw'] ?? timeline.last['time'] ?? '').toString().trim();
    }

    final seatList = <TripShareSeat>[];
    if (showSeats) {
      for (var i = 0; i < seats.length; i++) {
        final seat = seats[i];
        final n = int.tryParse((seat['seatNumber'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '')) ?? (i + 1);
        seatList.add(TripShareSeat(number: n, isBooked: seat['isBooked'] == true));
      }
    }

    return TripShareCardData(
      driverName: driverName == 'Driver' ? '' : driverName,
      vehicleLine: vehicleLine,
      vehicleNumber: vehicleNumber,
      rating: rating,
      isVerified: isVerified,
      rideId: rideId,
      rideDate: rideDate,
      rideLength: rideLength,
      coveredLength: coveredLength,
      liveLocation: liveLocation,
      nextPickupLocation: nextPickupLocation,
      distanceLabel: distanceLabel,
      durationLabel: durationLabel,
      tripNumber: tripNumber,
      coTravelersCount: coTravelersCount,
      fuelContribution: fuelContribution,
      fuelSaved: fuelSaved,
      stops: stops,
      estimatedArrival: eta,
      statusLabel: statusLabel,
      statusColor: statusColor,
      sharedAt: formatSharedTimestamp(),
      seats: seatList,
      showSeats: showSeats,
      sloganPrimary: sloganPrimary,
      sloganSecondary: sloganSecondary,
    );
  }

  /// Status text/colour shown on the card for a trip stage.
  static ({String label, Color color}) statusForStage(String stage) {
    switch (stage) {
      case 'during_ride':
        return (label: 'On The Way', color: const Color(0xFF1B7F2A));
      case 'summary':
        return (label: 'Completed', color: const Color(0xFF475569));
      default:
        return (label: 'Seats Open', color: const Color(0xFF1B7F2A));
    }
  }

  static String buildText(TripShareCardData d, String url) {
    final first = d.stops.isNotEmpty ? d.stops.first.name : '';
    final last = d.stops.length > 1 ? d.stops.last.name : '';
    final route = (first.isNotEmpty && last.isNotEmpty) ? ' from $first to $last' : '';
    final by = d.driverName.isNotEmpty ? ' with ${d.driverName}' : '';
    final parts = <String>[
      if (d.rideId.isNotEmpty) 'Ride ID: ${d.rideId}.',
      if (d.rideDate.isNotEmpty) 'Date: ${d.rideDate}.',
      if (d.tripNumber.isNotEmpty) 'Trip No: ${d.tripNumber}.',
      if (d.distanceLabel.isNotEmpty) 'Distance: ${d.distanceLabel}.',
      if (d.durationLabel.isNotEmpty) 'Time: ${d.durationLabel}.',
      if (d.coveredLength.isNotEmpty) 'Covered: ${d.coveredLength}.',
      if (d.coveredLength.isEmpty && d.distanceLabel.isEmpty && d.rideLength.isNotEmpty) 'Length: ${d.rideLength}.',
      if (d.liveLocation.isNotEmpty) 'Live now: ${d.liveLocation}.',
      if (d.nextPickupLocation.isNotEmpty) 'Next pickup: ${d.nextPickupLocation}.',
      if (d.coTravelersCount.isNotEmpty) 'Co Travellers: ${d.coTravelersCount}.',
      if (d.fuelSaved.isNotEmpty) 'Fuel saved: ${d.fuelSaved}.',
      if (d.fuelSaved.isEmpty && d.fuelContribution.isNotEmpty) 'Fuel Contribution: ${d.fuelContribution}.',
      if (d.vehicleNumber.isNotEmpty) 'Vehicle: ${d.vehicleNumber}.',
      'Status: ${d.statusLabel}.',
      if (d.sloganPrimary.isNotEmpty || d.sloganSecondary.isNotEmpty)
        [d.sloganPrimary, d.sloganSecondary].where((s) => s.isNotEmpty).join(' — '),
      if (url.isNotEmpty) 'Link: $url',
    ];
    return 'ZAATRA RIDE$route$by. ${parts.join(' ')}';
  }

  /// Renders [data] as the trip card off-screen and hands the PNG to the share
  /// sheet. Returns the same result map as [NativeShareService.captureAndShareWidget]
  /// (`success`, optional `isWeb`, `message`).
  static Future<Map<String, dynamic>> captureAndShare(
    BuildContext context, {
    required TripShareCardData data,
    required String text,
    String fallbackUrl = '',
  }) async {
    // Everything that needs the context happens before the first await.
    final overlay = Overlay.of(context);
    final precache = precacheImage(const AssetImage(TripShareCard.logoAsset), context);
    final key = GlobalKey();
    OverlayEntry? entry;
    try {
      try {
        await precache;
      } catch (_) {}

      entry = OverlayEntry(
        builder: (_) => Positioned(
          left: -5000,
          top: 0,
          child: RepaintBoundary(key: key, child: TripShareCard(data: data)),
        ),
      );
      overlay.insert(entry);
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 150));
      return await NativeShareService.captureAndShareWidget(
        key: key,
        text: text,
        fallbackShareUrl: fallbackUrl,
      );
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    } finally {
      entry?.remove();
    }
  }
}