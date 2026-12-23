import 'package:flutter/material.dart';

/// One stop on the shared trip card.
class TripShareStop {
  final String time;
  final String name;
  final bool isCompleted;
  const TripShareStop({
    required this.time,
    required this.name,
    this.isCompleted = false,
  });
}

/// One seat tile on the shared trip card.
class TripShareSeat {
  final int number; // 1-based
  final bool isBooked;
  const TripShareSeat({required this.number, required this.isBooked});
}

/// Everything the shared "Trip Shared" card shows. Empty strings / empty lists
/// mean "unknown" and the matching line is simply left out (never invented).
class TripShareCardData {
  final String driverName;
  final String vehicleLine; // e.g. "White Swift Dzire · TS 09 AB 1234"
  final String vehicleNumber; // e.g. "TS 09 AB 1234"
  final String rating; // e.g. "4.8"
  final bool isVerified;
  final String rideId; // e.g. "RD-2076"
  final String rideDate; // e.g. "24 Dec 2026"
  final String rideLength; // e.g. "14.3 km · 39 mins"
  final String coveredLength; // e.g. "8.4 km covered" (during ride)
  final String liveLocation; // e.g. "Kukatpally" (during ride)
  final String nextPickupLocation; // e.g. "Ameerpet Metro" (during ride)
  final String distanceLabel; // e.g. "212KM" (completed)
  final String durationLabel; // e.g. "4hr01min" (completed)
  final String tripNumber; // e.g. "#12" (completed)
  final String coTravelersCount; // e.g. "3" (completed)
  final String fuelContribution; // e.g. "₹22"
  final String fuelSaved; // e.g. "Rs 1320/-" (completed)
  final List<TripShareStop> stops;
  final String estimatedArrival;
  final String statusLabel; // "Seats Open", "On The Way", "Completed", ...
  final Color statusColor;
  final List<TripShareSeat> seats;
  final bool showSeats;
  final String sharedAt;
  final String sloganPrimary; // e.g. "Seats open"
  final String sloganSecondary; // e.g. "Book a seat on Zaatra"

  const TripShareCardData({
    required this.driverName,
    this.vehicleLine = '',
    this.vehicleNumber = '',
    this.rating = '',
    this.isVerified = false,
    this.rideId = '',
    this.rideDate = '',
    this.rideLength = '',
    this.coveredLength = '',
    this.liveLocation = '',
    this.nextPickupLocation = '',
    this.distanceLabel = '',
    this.durationLabel = '',
    this.tripNumber = '',
    this.coTravelersCount = '',
    this.fuelContribution = '',
    this.fuelSaved = '',
    this.stops = const [],
    this.estimatedArrival = '',
    required this.statusLabel,
    this.statusColor = const Color(0xFF1B7F2A),
    this.seats = const [],
    this.showSeats = true,
    this.sharedAt = '',
    this.sloganPrimary = '',
    this.sloganSecondary = '',
  });
}

/// The purple "ticket" trip card (Figma node 31:19313) that is exported as a PNG
/// when the driver shares a trip. Fixed logical width so the image looks the same
/// on every device.
class TripShareCard extends StatelessWidget {
  static const double cardWidth = 340;
  static const String logoAsset = 'assets/images/zaatra_logo_badge.png';

  static const Color _purpleTop = Color(0xFF6103BC);
  static const Color _purpleBottom = Color(0xFF5A03B4);
  static const Color _lavender = Color(0xFFE9E2FE);
  static const Color _seatAvailable = Color(0xFFE6DEFD);
  static const Color _seatBooked = Color(0xFFBACAB8);
  static const Color _ink = Color(0xFF1E1B1E);
  static const Color _muted = Color(0xFF6B7280);
  static const double _notch = 9;
  static const Color _edge = Color(0xFFE4DDF4);

  final TripShareCardData data;

  const TripShareCard({super.key, required this.data});

  int get _availableSeats => data.seats.where((s) => !s.isBooked).length;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: _ink, decoration: TextDecoration.none),
        child: Container(
          width: cardWidth,
          color: Colors.white,
          padding: const EdgeInsets.all(14),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3B0A8C).withValues(alpha: 0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _topSection(),
                _bottomSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---- purple top ---------------------------------------------------------

  Widget _topSection() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_purpleTop, _purpleBottom],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(),
              if (data.stops.isNotEmpty) ...[
                const SizedBox(height: 16),
                _timeline(),
              ],
              if (data.sharedAt.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  data.sharedAt,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        // Ticket notches: half circles biting into both sides at the join.
        Positioned(left: 0, bottom: -_notch, child: _notchHalf(isLeft: true)),
        Positioned(right: 0, bottom: -_notch, child: _notchHalf(isLeft: false)),
      ],
    );
  }

  Widget _notchHalf({required bool isLeft}) {
    return SizedBox(
      width: _notch,
      height: _notch * 2,
      child: ClipRect(
        child: Align(
          alignment: isLeft ? Alignment.centerRight : Alignment.centerLeft,
          widthFactor: 0.5,
          child: Container(
            width: _notch * 2,
            height: _notch * 2,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _edge, width: 1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 78,
          height: 66,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Image.asset(
            logoAsset,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.directions_car_rounded, color: _purpleTop, size: 32),
          ),
        ),
        const SizedBox(width: 10),
        Container(width: 1.2, height: 60, color: Colors.white.withValues(alpha: 0.55)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Flexible(
                    child: Text(
                      'ZAATRA RIDE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (data.rideId.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        data.rideId,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (data.vehicleLine.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  data.vehicleLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: Colors.white.withValues(alpha: 0.9)),
                ),
              ],
              if (data.driverName.isNotEmpty) ...[
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: RichText(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: const TextStyle(fontSize: 12, color: Colors.white, decoration: TextDecoration.none),
                          children: [
                            const TextSpan(text: 'Driver : '),
                            TextSpan(text: data.driverName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                    if (data.isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded, color: Color(0xFF4ADE80), size: 14),
                    ],
                  ],
                ),
              ],
              if (data.rating.isNotEmpty || data.vehicleNumber.isNotEmpty) ...[
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (data.rating.isNotEmpty) ...[
                      const Icon(Icons.star_rounded, color: Color(0xFFFFC107), size: 14),
                      const SizedBox(width: 2),
                      Text(
                        data.rating,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                    if (data.rating.isNotEmpty && data.vehicleNumber.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text('·', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontWeight: FontWeight.bold)),
                      ),
                    if (data.vehicleNumber.isNotEmpty)
                      Flexible(
                        child: Text(
                          data.vehicleNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _timeline() {
    final stops = data.stops;
    return Column(
      children: [
        for (var i = 0; i < stops.length; i++)
          _stopRow(stops[i], isFirst: i == 0, isLast: i == stops.length - 1),
      ],
    );
  }

  Widget _stopRow(TripShareStop stop, {required bool isFirst, required bool isLast}) {
    final emphasised = isFirst || isLast;
    const double slot = 22; // height of the marker slot, matches the text line
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            // Align first: the row stretches its children, which would otherwise
            // override the fixed slot height and push the time off the marker line.
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                height: slot,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    stop.time,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: emphasised ? FontWeight.bold : FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 24,
            child: Stack(
              children: [
                if (!(isFirst && isLast))
                  Positioned(
                    left: 11.2,
                    width: 1.6,
                    top: isFirst ? slot / 2 : 0,
                    bottom: isLast ? null : 0,
                    height: isLast ? slot / 2 : null,
                    child: Container(color: Colors.white.withValues(alpha: 0.8)),
                  ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: slot,
                  child: Center(child: _marker(isLast: isLast, isCompleted: stop.isCompleted)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: slot),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    stop.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: emphasised ? 15 : 13.5,
                      fontWeight: emphasised ? FontWeight.bold : FontWeight.w500,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _marker({required bool isLast, bool isCompleted = false}) {
    if (isCompleted) {
      return Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 13),
      );
    }
    if (isLast) {
      return Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: const Icon(Icons.location_on_rounded, color: Color(0xFF2E9E3E), size: 15),
      );
    }
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD9C8FF), width: 3),
      ),
    );
  }

  // ---- white bottom -------------------------------------------------------

  Widget _bottomSection() {
    final hasEta = data.estimatedArrival.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        border: Border(
          left: BorderSide(color: _edge),
          right: BorderSide(color: _edge),
          bottom: BorderSide(color: _edge),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _lavender,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD9CFFA)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (hasEta) ...[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Estimated arrival', style: TextStyle(fontSize: 11, color: _muted)),
                        const SizedBox(height: 3),
                        Text(
                          data.estimatedArrival,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _ink),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 38, color: const Color(0xFFBDB2E8)),
                  const SizedBox(width: 14),
                ],
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Trip Status', style: TextStyle(fontSize: 11, color: _muted)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color.alphaBlend(data.statusColor.withValues(alpha: 0.2), Colors.white),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        data.statusLabel,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: data.statusColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (data.rideDate.isNotEmpty ||
              data.rideLength.isNotEmpty ||
              data.coveredLength.isNotEmpty ||
              data.liveLocation.isNotEmpty ||
              data.nextPickupLocation.isNotEmpty ||
              data.distanceLabel.isNotEmpty ||
              data.durationLabel.isNotEmpty ||
              data.tripNumber.isNotEmpty ||
              data.coTravelersCount.isNotEmpty ||
              data.fuelContribution.isNotEmpty ||
              data.fuelSaved.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F6FD),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _edge),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final row in <({IconData icon, String label, String value})>[
                    if (data.rideDate.isNotEmpty)
                      (icon: Icons.calendar_today_rounded, label: 'Date of Ride', value: data.rideDate),
                    if (data.tripNumber.isNotEmpty)
                      (icon: Icons.tag_rounded, label: 'Trip No', value: data.tripNumber),
                    if (data.distanceLabel.isNotEmpty)
                      (icon: Icons.route_rounded, label: 'Distance', value: data.distanceLabel),
                    if (data.durationLabel.isNotEmpty)
                      (icon: Icons.schedule_rounded, label: 'Time', value: data.durationLabel),
                    if (data.coveredLength.isNotEmpty)
                      (icon: Icons.route_rounded, label: 'Covered Length', value: data.coveredLength),
                    if (data.coveredLength.isEmpty && data.distanceLabel.isEmpty && data.rideLength.isNotEmpty)
                      (icon: Icons.route_rounded, label: 'Length of Ride', value: data.rideLength),
                    if (data.liveLocation.isNotEmpty)
                      (icon: Icons.my_location_rounded, label: 'Live Now', value: data.liveLocation),
                    if (data.nextPickupLocation.isNotEmpty)
                      (icon: Icons.location_on_rounded, label: 'Next Pickup', value: data.nextPickupLocation),
                    if (data.coTravelersCount.isNotEmpty)
                      (icon: Icons.people_rounded, label: 'Co Travellers', value: data.coTravelersCount),
                    if (data.fuelSaved.isNotEmpty)
                      (icon: Icons.local_gas_station_rounded, label: 'Fuel saved', value: data.fuelSaved),
                    if (data.fuelSaved.isEmpty && data.fuelContribution.isNotEmpty)
                      (icon: Icons.local_gas_station_rounded, label: 'Fuel Contribution', value: data.fuelContribution),
                  ].asMap().entries) ...[
                    if (row.key > 0) const SizedBox(height: 6),
                    _metaRow(row.value.icon, row.value.label, row.value.value),
                  ],
                ],
              ),
            ),
          ],
          if (data.showSeats && data.seats.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Seats Available', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _ink)),
            const SizedBox(height: 12),
            if (data.seats.length <= 4)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (final s in data.seats) _seatTile(s)],
              )
            else
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runAlignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 10,
                children: [for (final s in data.seats) _seatTile(s)],
              ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                '$_availableSeats ${_availableSeats == 1 ? 'seat' : 'seats'} available out of ${data.seats.length}',
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ),
          ],
          if (data.sloganPrimary.isNotEmpty || data.sloganSecondary.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _lavender,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD9CFFA)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (data.sloganPrimary.isNotEmpty)
                    Text(
                      data.sloganPrimary,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _purpleTop,
                      ),
                    ),
                  if (data.sloganSecondary.isNotEmpty) ...[
                    if (data.sloganPrimary.isNotEmpty) const SizedBox(height: 2),
                    Text(
                      data.sloganSecondary,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metaRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: _purpleTop),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 11, color: _muted, fontWeight: FontWeight.w500),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: _ink),
          ),
        ),
      ],
    );
  }

  Widget _seatTile(TripShareSeat seat) {
    return SizedBox(
      width: 62,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: seat.isBooked ? _seatBooked : _seatAvailable,
              borderRadius: BorderRadius.circular(8),
            ),
            child: seat.isBooked
                ? null
                : const Icon(Icons.account_circle_outlined, color: Color(0xFF5B21B6), size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            seat.isBooked ? 'Booked' : 'S-${seat.number} Available',
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: _ink),
          ),
        ],
      ),
    );
  }
}