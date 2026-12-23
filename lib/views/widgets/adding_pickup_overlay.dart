import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Reusable loading overlay showing a smooth car-riding animation along a road
/// track while a pickup point is being validated and added on the backend.
class AddingPickupOverlay extends StatefulWidget {
  final String message;

  const AddingPickupOverlay({
    super.key,
    this.message = 'Adding pickup point...',
  });

  static void show(
    BuildContext context, {
    String message = 'Adding pickup point...',
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black45,
      useRootNavigator: true,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: AddingPickupOverlay(message: message),
        ),
      ),
    );
  }

  static void hide(BuildContext context) {
    final navigator = Navigator.of(context, rootNavigator: true);
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  State<AddingPickupOverlay> createState() => _AddingPickupOverlayState();
}

class _AddingPickupOverlayState extends State<AddingPickupOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 240,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 54,
              width: double.infinity,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = _controller.value;
                  // Subtle vertical bounce to mimic driving
                  final bounce = (t * 8 * 3.14159).abs() % 2 < 1 ? 0.0 : -1.5;
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      const carWidth = 34.0;
                      final maxX = constraints.maxWidth - carWidth;
                      final carX = (t * (maxX + carWidth * 1.4)) - carWidth * 0.2;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Road surface & dashed line
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 8,
                            child: CustomPaint(
                              size: Size(constraints.maxWidth, 6),
                              painter: _DashedRoadPainter(
                                offsetFraction: t,
                                color: AppColors.primary.withAlpha(110),
                              ),
                            ),
                          ),
                          // Driving car icon
                          Positioned(
                            left: carX.clamp(-10.0, maxX + 10.0),
                            bottom: 13 + bounce,
                            child: const Icon(
                              Icons.directions_car_rounded,
                              size: carWidth,
                              color: AppColors.primary,
                            ),
                          ),
                          // Destination pin
                          const Positioned(
                            right: 0,
                            bottom: 14,
                            child: Icon(
                              Icons.location_on_rounded,
                              size: 20,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRoadPainter extends CustomPainter {
  final double offsetFraction;
  final Color color;

  const _DashedRoadPainter({
    required this.offsetFraction,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final trackPaint = Paint()
      ..color = const Color(0xFFEAE5F7)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      trackPaint,
    );

    final dashPaint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dashWidth = 10.0;
    const dashGap = 8.0;
    const stride = dashWidth + dashGap;
    final shift = (offsetFraction * stride * 2) % stride;
    for (double x = -shift; x < size.width; x += stride) {
      final start = x.clamp(0.0, size.width);
      final end = (x + dashWidth).clamp(0.0, size.width);
      if (end > start) {
        canvas.drawLine(
          Offset(start, size.height / 2),
          Offset(end, size.height / 2),
          dashPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoadPainter oldDelegate) {
    return oldDelegate.offsetFraction != offsetFraction ||
        oldDelegate.color != color;
  }
}
