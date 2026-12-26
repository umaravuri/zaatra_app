import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/app_colors.dart';
import '../../services/passenger_location_tracker.dart';

enum LocationConsentAction { accept, decline, timedOut, cancelled }

class LocationConsentResult {
  final LocationConsentAction action;
  final Position? position;

  const LocationConsentResult({
    required this.action,
    this.position,
  });
}

/// Optional permission/GPS check override so widget tests can run without native channels.
typedef GpsCheckCallback = Future<({bool ready, String? message, bool openAppSettings})>
    Function(String driverName);

/// 20-second auto-dismiss live location consent popup shown to customers.
///
/// - Displays driver name, pickup stop/time, message, and a visual countdown bar.
/// - Auto-closes silently at 0s (returns [LocationConsentAction.timedOut], never Decline).
/// - Validates device GPS / location permissions when tapping **Agree & Share**.
class LocationConsentPopup extends StatefulWidget {
  final String driverName;
  final String pickupLocation;
  final String scheduledPickupTimeDisplay;
  final String title;
  final String message;
  final int displayDurationSeconds;
  final GpsCheckCallback? gpsCheckOverride;
  final Future<Position?> Function()? positionFetcherOverride;

  const LocationConsentPopup({
    super.key,
    required this.driverName,
    required this.pickupLocation,
    required this.scheduledPickupTimeDisplay,
    required this.title,
    required this.message,
    this.displayDurationSeconds = 20,
    this.gpsCheckOverride,
    this.positionFetcherOverride,
  });

  @override
  State<LocationConsentPopup> createState() => _LocationConsentPopupState();
}

class _LocationConsentPopupState extends State<LocationConsentPopup> {
  Timer? _countdownTimer;
  late int _totalSeconds;
  late int _remainingSeconds;
  bool _isCheckingGps = false;
  String? _gpsError;
  bool _shouldOpenAppSettings = false;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.displayDurationSeconds.clamp(1, 120);
    _remainingSeconds = _totalSeconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _closed) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _finish(const LocationConsentResult(action: LocationConsentAction.timedOut));
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _finish(LocationConsentResult result) {
    if (_closed || !mounted) return;
    _closed = true;
    _countdownTimer?.cancel();
    Navigator.of(context).pop(result);
  }

  Future<({bool ready, String? message, bool openAppSettings})> _ensureGpsReady() {
    if (widget.gpsCheckOverride != null) {
      return widget.gpsCheckOverride!(widget.driverName);
    }
    return PassengerLocationTracker.instance.ensureGpsReady(widget.driverName);
  }

  Future<void> _onAcceptPressed() async {
    if (_isCheckingGps) return;
    setState(() {
      _isCheckingGps = true;
      _gpsError = null;
    });

    final check = await _ensureGpsReady();
    if (!mounted || _closed) return;

    if (!check.ready) {
      setState(() {
        _isCheckingGps = false;
        _gpsError = check.message;
        _shouldOpenAppSettings = check.openAppSettings;
      });
      return;
    }

    Position? pos;
    try {
      if (widget.positionFetcherOverride != null) {
        pos = await widget.positionFetcherOverride!();
      } else {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 6),
          ),
        );
      }
    } catch (_) {
      try {
        pos = await Geolocator.getLastKnownPosition();
      } catch (_) {}
    }

    if (!mounted || _closed) return;
    _finish(LocationConsentResult(action: LocationConsentAction.accept, position: pos));
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalSeconds > 0 ? (_remainingSeconds / _totalSeconds).clamp(0.0, 1.0) : 0.0;
    final pickupMeta = [
      if (widget.pickupLocation.trim().isNotEmpty) widget.pickupLocation.trim(),
      if (widget.scheduledPickupTimeDisplay.trim().isNotEmpty)
        widget.scheduledPickupTimeDisplay.trim(),
    ].join(' · ');

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.primaryBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.my_location_rounded, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${_remainingSeconds}s',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFFE65100),
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: const Color(0xFFECE9F6),
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          if (pickupMeta.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F6FA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.place_outlined, size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      pickupMeta,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            widget.message,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          if (_gpsError != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFCC80)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _gpsError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF8D4004),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      if (_shouldOpenAppSettings) {
                        Geolocator.openAppSettings();
                      } else {
                        Geolocator.openLocationSettings();
                      }
                    },
                    icon: const Icon(Icons.settings_rounded, size: 15, color: Color(0xFFE65100)),
                    label: const Text(
                      'Open Settings',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE65100),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isCheckingGps
                    ? null
                    : () => _finish(
                          const LocationConsentResult(action: LocationConsentAction.decline),
                        ),
                child: const Text(
                  'Decline',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isCheckingGps ? null : _onAcceptPressed,
                child: _isCheckingGps
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Agree & Share',
                          maxLines: 1,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
