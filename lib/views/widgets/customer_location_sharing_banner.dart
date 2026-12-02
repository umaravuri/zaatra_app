import 'package:flutter/material.dart';
import '../../services/customer_location_tracking_service.dart';
import '../../services/google_maps_service.dart';

/// Top orange banner displayed when location access is disabled or 30 minutes before ride pickup.
/// Replicates the Uber-style reference bar with crosshair target icon, text, and chevron.
class CustomerLocationSharingBanner extends StatefulWidget {
  final bool showWhenPermissionMissing;
  final ValueChanged<bool>? onVisibilityChanged;

  const CustomerLocationSharingBanner({
    super.key,
    this.showWhenPermissionMissing = false,
    this.onVisibilityChanged,
  });

  @override
  State<CustomerLocationSharingBanner> createState() =>
      _CustomerLocationSharingBannerState();
}

class _CustomerLocationSharingBannerState
    extends State<CustomerLocationSharingBanner> with WidgetsBindingObserver {
  final CustomerLocationTrackingService _trackingService =
      CustomerLocationTrackingService.instance;

  bool _shouldShow = false;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _trackingService.addListener(_handleServiceUpdate);
    _evaluateVisibility();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _trackingService.removeListener(_handleServiceUpdate);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-evaluate whenever the user returns to the app (e.g. from System Settings)
      _evaluateVisibility();
    }
  }

  void _handleServiceUpdate() {
    if (mounted) {
      _evaluateVisibility();
    }
  }

  Future<void> _evaluateVisibility() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      final show = await _trackingService.shouldShowLocationBanner(
        includeGeneralPrompt: widget.showWhenPermissionMissing,
      );
      if (mounted && _shouldShow != show) {
        setState(() {
          _shouldShow = show;
        });
        widget.onVisibilityChanged?.call(show);
      }
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _onTapBanner() async {
    await GoogleMapsService.openSettingsIfNeeded();
    await _evaluateVisibility();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldShow) {
      return const SizedBox.shrink();
    }

    final isPrePickup = _trackingService.isWithinPrePickupWindow();
    final bannerText = isPrePickup
        ? 'Share location with driver. Tap here to enable'
        : 'Enable location access for nearby rides & stays. Tap here to allow';

    return Material(
      color: const Color(0xFFF57C00),
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: _onTapBanner,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Circular GPS target icon matching reference
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.4), width: 1.5),
                  ),
                  child: const Icon(
                    Icons.my_location_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                // Uber-style Banner text
                Expanded(
                  child: Text(
                    bannerText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Trailing chevron
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
