import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/multi_stop_pricing_model.dart';
import '../../../../services/multi_stop_pricing_repository.dart';
import '../../../widgets/multi_stop_pricing_widgets.dart';

/// Driver Multi-Stop Pricing Screen shown after Driver Preferences.
///
/// Pure presentation layer driven by [MultiStopPricingRepository].
/// Auto-sync toggle is intentionally excluded — prices automatically sync
/// from base legs by default, and drivers can override or reset combined pairs.
class DriverPricingScreen extends StatefulWidget {
  final String draftId;
  final Map<String, dynamic> rideDetails;
  final MultiStopPricingRepository? repository;
  final Future<bool> Function(BuildContext pricingContext) onConfirmAndPublish;

  const DriverPricingScreen({
    super.key,
    required this.draftId,
    required this.rideDetails,
    this.repository,
    required this.onConfirmAndPublish,
  });

  @override
  State<DriverPricingScreen> createState() => _DriverPricingScreenState();
}

class _DriverPricingScreenState extends State<DriverPricingScreen> {
  late final MultiStopPricingRepository _repository;
  final Map<String, Timer> _debounceTimers = {};

  MultiStopPricingState? _state;
  bool _isLoading = true;
  bool _isConfirming = false;
  bool _isResettingAll = false;
  String? _updatingSegmentId;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        PreviewMultiStopPricingRepository(
          draftId: widget.draftId,
          rideDetails: widget.rideDetails,
        );
    _loadPricing();
  }

  @override
  void dispose() {
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    _debounceTimers.clear();
    super.dispose();
  }

  Future<void> _loadPricing() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final loaded = await _repository.getPricing(widget.draftId);
      if (!mounted) return;
      setState(() {
        _state = loaded;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _isLoading = false;
      });
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _scheduleStepUpdate(SegmentPriceDto segment, int delta) {
    final nextPrice = segment.price + delta;
    _debounceTimers[segment.segmentId]?.cancel();
    _debounceTimers[segment.segmentId] = Timer(
      const Duration(milliseconds: 280),
      () => _applySegmentPrice(segment.segmentId, nextPrice),
    );
  }

  Future<String?> _applySegmentPrice(String segmentId, int newPrice) async {
    if (!mounted) return null;
    setState(() => _updatingSegmentId = segmentId);
    try {
      final updated = await _repository.updateSegmentPrice(
        draftId: widget.draftId,
        segmentId: segmentId,
        price: newPrice,
      );
      if (!mounted) return null;
      setState(() {
        _state = updated;
        _updatingSegmentId = null;
      });
      return null;
    } on PricingApiException catch (e) {
      if (!mounted) return e.message;
      setState(() => _updatingSegmentId = null);
      _showError(e.message);
      return e.message;
    } catch (e) {
      const msg = 'Failed to update price. Please try again.';
      if (!mounted) return msg;
      setState(() => _updatingSegmentId = null);
      _showError(msg);
      return msg;
    }
  }

  Future<void> _openDirectEdit(SegmentPriceDto segment) async {
    await DirectPriceEditSheet.show(
      context,
      segment: segment,
      onApply: (newPrice) async {
        _debounceTimers[segment.segmentId]?.cancel();
        if (!mounted) return null;
        setState(() => _updatingSegmentId = segment.segmentId);
        try {
          final updated = await _repository.updateSegmentPrice(
            draftId: widget.draftId,
            segmentId: segment.segmentId,
            price: newPrice,
          );
          if (!mounted) return null;
          setState(() {
            _state = updated;
            _updatingSegmentId = null;
          });
          return null;
        } on PricingApiException catch (e) {
          if (!mounted) return e.message;
          setState(() => _updatingSegmentId = null);
          return e.message;
        } catch (_) {
          if (!mounted) return 'Failed to update price. Please try again.';
          setState(() => _updatingSegmentId = null);
          return 'Failed to update price. Please try again.';
        }
      },
    );
  }

  Future<void> _resetSegment(SegmentPriceDto segment) async {
    _debounceTimers[segment.segmentId]?.cancel();
    setState(() => _updatingSegmentId = segment.segmentId);
    try {
      final updated = await _repository.resetSegment(
        draftId: widget.draftId,
        segmentId: segment.segmentId,
      );
      if (!mounted) return;
      setState(() {
        _state = updated;
        _updatingSegmentId = null;
      });
    } on PricingApiException catch (e) {
      if (!mounted) return;
      setState(() => _updatingSegmentId = null);
      _showError(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _updatingSegmentId = null);
      _showError('Failed to reset segment price.');
    }
  }

  Future<void> _resetAll() async {
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    _debounceTimers.clear();
    setState(() => _isResettingAll = true);
    try {
      final updated = await _repository.resetAll(widget.draftId);
      if (!mounted) return;
      setState(() {
        _state = updated;
        _isResettingAll = false;
      });
    } on PricingApiException catch (e) {
      if (!mounted) return;
      setState(() => _isResettingAll = false);
      _showError(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isResettingAll = false);
      _showError('Failed to reset prices.');
    }
  }

  Future<void> _confirmPrices() async {
    if (_isConfirming || _state == null) return;
    setState(() => _isConfirming = true);
    try {
      final confirmed = await _repository.confirmPricing(widget.draftId);
      if (!mounted) return;
      if (!confirmed) {
        setState(() => _isConfirming = false);
        _showError('Could not confirm prices. Please try again.');
        return;
      }
      final published = await widget.onConfirmAndPublish(context);
      if (!mounted) return;
      if (!published) {
        setState(() => _isConfirming = false);
      }
    } on PricingApiException catch (e) {
      if (!mounted) return;
      setState(() => _isConfirming = false);
      _showError(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isConfirming = false);
      _showError('Could not confirm prices. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final canResetAll =
        state != null && state.hasCustomOverrides && !_isResettingAll && !_isConfirming;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
          onPressed: _isConfirming ? null : () => Navigator.pop(context),
        ),
        actions: [
          if (state != null && state.totalPairs > 1)
            TextButton(
              onPressed: canResetAll ? _resetAll : null,
              child: Text(
                _isResettingAll ? 'Resetting...' : 'Reset all',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: canResetAll ? AppColors.primary : const Color(0xFFC2CBD6),
                ),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _loadError != null || state == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            size: 40, color: AppColors.error),
                        const SizedBox(height: 12),
                        Text(
                          _loadError ?? 'Unable to load pricing.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(140, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          onPressed: _loadPricing,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildBody(state),
      bottomNavigationBar: _isLoading || state == null
          ? null
          : StickyConfirmFooter(
              isConfirming: _isConfirming,
              onConfirm: _confirmPrices,
            ),
    );
  }

  Widget _buildBody(MultiStopPricingState state) {
    final fullRoute = state.fullRouteSegment;
    final groups = state.originGroups;
    final subtitle = state.totalPairs == 1
        ? 'Direct route fare'
        : 'All ${state.totalPairs} pickup–drop combinations shown';

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const Text(
                'Edit price per seat',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              if (fullRoute != null) ...[
                const SizedBox(height: 22),
                const Text(
                  'FULL ROUTE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SegmentPriceRow(
                    segment: fullRoute,
                    showRecommendedRange: true,
                    isUpdating: _updatingSegmentId == fullRoute.segmentId,
                    onDecrement: () =>
                        _scheduleStepUpdate(fullRoute, -state.stepAmount),
                    onIncrement: () =>
                        _scheduleStepUpdate(fullRoute, state.stepAmount),
                    onTapPrice: () => _openDirectEdit(fullRoute),
                    onReset: () => _resetSegment(fullRoute),
                  ),
                ),
              ],
              if (groups.isNotEmpty) ...[
                const SizedBox(height: 20),
                for (var i = 0; i < groups.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  OriginGroupSection(
                    group: groups[i],
                    initiallyExpanded: state.stopsCount <= 4,
                    updatingSegmentId: _updatingSegmentId,
                    onDecrement: (seg) =>
                        _scheduleStepUpdate(seg, -state.stepAmount),
                    buildOnIncrement: (seg) =>
                        () => _scheduleStepUpdate(seg, state.stepAmount),
                    onTapPrice: _openDirectEdit,
                    onReset: _resetSegment,
                  ),
                ],
              ],
            ]),
          ),
        ),
      ],
    );
  }
}
