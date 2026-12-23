import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// One stop in a route timeline (time | marker | station).
///
/// Every tile uses the same fixed geometry so the car, the line, the dots, the
/// times and the station names line up across all stops (Figma frame 88):
/// a 72px time column, a 20px marker column and the station name filling the rest.
class RouteTimelineTile extends StatelessWidget {
  static const String carAsset = 'assets/images/glyphs-poly_car-wash.png';
  static const double _slot = 18; // height of the car / dot slot, matches the text line
  static const Color _grey = Color(0xFFE0E0E0);

  final String time;
  final String station;
  final bool isStart;
  final bool isLast;
  final int boardingCount;

  const RouteTimelineTile({
    super.key,
    required this.time,
    required this.station,
    required this.isStart,
    required this.isLast,
    this.boardingCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            // Align first: the row stretches its children, which would otherwise
            // override the fixed slot height and push the time off the marker line.
            child: Align(
              alignment: Alignment.topRight,
              child: SizedBox(
                height: _slot,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    time,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 20,
            child: Column(
              children: [
                SizedBox(
                  height: _slot,
                  child: Center(
                    child: isStart
                        ? Image.asset(
                            carAsset,
                            width: 20,
                            height: 17,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.directions_car_rounded, color: Colors.redAccent, size: 18),
                          )
                        : Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(color: _grey, shape: BoxShape.circle),
                          ),
                  ),
                ),
                if (!isLast)
                  SizedBox(
                    height: 28,
                    child: Image.asset(
                      'assets/images/Line 50.png',
                      width: 1.5,
                      height: double.infinity,
                      fit: BoxFit.fill,
                      errorBuilder: (_, __, ___) =>
                          Container(width: 1.5, color: _grey),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _slot),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        station,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.normal,
                          color: AppColors.textPrimary,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (boardingCount > 0) ...[
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          boardingCount,
                          (i) => Padding(
                            padding: EdgeInsets.only(left: i == 0 ? 0 : 3),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/user.png',
                                width: 18,
                                height: 18,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.person_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}